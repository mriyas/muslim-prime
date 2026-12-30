import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_language.dart';

// Fold the reports in a single pass on the loader isolate. Display strings
// are never normalized. Preserve vowel signs in the Indic scripts.
final _letters = () {
  final map = Uint16List(65536);
  for (var i = 0; i < map.length; i++) {
    map[i] = i;
  }
  void replace(String characters, String value) {
    for (final c in characters.codeUnits) {
      map[c] = value.isEmpty ? 0 : value.codeUnitAt(0);
    }
  }

  for (final start in '٠۰०௦౦൦'.codeUnits) {
    for (var i = 0; i < 10; i++) {
      map[start + i] = 48 + i;
    }
  }
  replace("’‘'ʿʾـ\u0670\u200c\u200d\u093c", '');
  map.fillRange(0x610, 0x61b, 0);
  map.fillRange(0x64b, 0x660, 0);
  map.fillRange(0x6d6, 0x6ee, 0);
  replace('أإآٱ', 'ا');
  replace('ىی', 'ي');
  replace('ک', 'ك');
  replace('ā', 'a');
  replace('ī', 'i');
  replace('ū', 'u');
  replace('ḥ', 'h');
  replace('ṣ', 's');
  replace('ṭ', 't');
  replace('-(),،·\n\r\t', ' ');
  return map;
}();

String _fold(String text) {
  final input = text.toLowerCase();
  final result = Uint16List(input.length);
  var length = 0;
  for (var i = 0; i < input.length; i++) {
    final c = _letters[input.codeUnitAt(i)];
    if (c != 0) result[length++] = c;
  }
  return String.fromCharCodes(result, 0, length).trim();
}

const _aliases = {
  1: 'quran koran',
  3: 'faith aqeedah iman',
  74: 'names of Allah asma ul husna',
  133: 'taharah tahara',
  134: 'salah salat salaah namaz namazah നമസ്കാരം നമസ്ക്കാരം ప్రార్థన',
  135: 'janazah janaza',
  136: 'zakat zakaat',
  137: 'sawm ramadan ramzan നോമ്പ് ഉപവാസം उपवास روزے நோன்பு ఉపవాసం',
  138: 'haj umra',
  191: 'nikah wedding',
  273: 'parents mother father',
  282: 'good character manners',
  283: 'bad character manners',
  301: 'adhkar azkar',
  313: 'dua duaa duas',
  321: 'tawbah tauba',
  406: 'shamail shama’il',
  437: 'wudu wudhu wudoo wuzu وضو وضوء',
  464: 'how to pray',
  473: 'nafl sunnah prayers',
};

class HadithTopic {
  HadithTopic(this.id, Map data, AppLanguage language)
    : parent = data['parent'],
      slug = data['slug'],
      title = data['titles'][language.code],
      ids = List<int>.from(data['ids']),
      keywords = _fold(
        [
          ...data['titles'].values,
          data['slug'] ?? '',
          _aliases[id] ?? '',
        ].join(' '),
      );

  final int id, parent;
  final String title, keywords;
  final String? slug;
  final List<int> ids;
  final children = <HadithTopic>[];
}

class HadithText {
  HadithText(this.language, this.date, Map data)
    : title = data['title'],
      text = data['hadeeth'],
      explanation = data['explanation'] ?? '',
      grade = data['grade'],
      attribution = data['attribution'],
      version = data['version'],
      arabic = data['arabic'],
      reference = data['reference'] ?? '',
      lessons = List<String>.from(data['hints'] ?? const []),
      words = [
        for (final word in data['words'] ?? const [])
          if ((word['meaning'] as String?)?.trim().isNotEmpty ?? false)
            (word['word'] as String, word['meaning'] as String),
      ];

  final AppLanguage language;
  final String date, title, text, explanation, grade, attribution, reference;
  final int version;
  final String? arabic;
  final List<String> lessons;
  final List<(String, String)> words;

  bool get rtl =>
      language == AppLanguage.arabic || language == AppLanguage.urdu;
}

class HadithReport {
  HadithReport(this.id, this.original, HadithText? local, HadithText? english)
    : reading = local ?? english ?? original,
      commentary = [local, english, original]
          .whereType<HadithText>()
          .firstWhere((t) => t.explanation.trim().isNotEmpty) {
    final texts = {original, reading};
    keywords = _fold(
      [
        for (final t in texts) ...[t.title, t.text, t.grade, t.attribution],
        commentary.explanation,
      ].join(' '),
    );
  }

  final int id;
  final HadithText original, reading, commentary;
  late final String keywords;
  String get arabic => reading.arabic ?? original.text;
  Uri get source => Uri.https(
    'hadeethenc.com',
    '/${reading.language.code}/browse/hadith/$id',
  );
}

// Only match hadith numbers in parentheses on lines naming the collection.
// Page and volume numbers such as (1/ 23) are not report numbers.
final _collection = RegExp(
  r'^(?:(?:sahih|صحيح) )?(?:al )?(bukhari|muslim|البخاري|مسلم) #?(\d+)$',
);
final _number = RegExp(
  r'^(?:(?:hadeethenc|hadith|hadis|hadees|حديث) *)?#?(\d+)$',
);

class HadithCatalog {
  HadithCatalog._(this.language, Map index, this.reports) {
    for (final entry in (index['topics'] as Map).entries) {
      final topic = HadithTopic(int.parse(entry.key), entry.value, language);
      topics[topic.id] = topic;
    }
    for (final topic in topics.values) {
      (topics[topic.parent]?.children ?? roots).add(topic);
    }
    for (final id in index['popular']) {
      popular.add(topics[id]!);
    }

    // Promote reports with a full local reading. Keep each grade verbatim.
    int rank(HadithReport r) {
      if (r.reading.language != language) {
        return r.reading == r.original ? 3 : 2;
      }
      return r.commentary == r.reading ? 0 : 1;
    }

    final groups = List.generate(8, (_) => <HadithReport>[]);
    for (final report in reports.values) {
      final offset = report.original.grade == 'صحيح' ? 0 : 1;
      groups[2 * rank(report) + offset].add(report);
    }
    ordered.addAll(groups.expand((group) => group));
    daily = groups.first;
  }

  final AppLanguage language;
  final Map<int, HadithReport> reports;
  final topics = <int, HadithTopic>{};
  final roots = <HadithTopic>[], popular = <HadithTopic>[];
  final ordered = <HadithReport>[];
  late final List<HadithReport> daily;

  HadithReport forDay(DateTime date) =>
      daily[DateTime.utc(
            date.year,
            date.month,
            date.day,
          ).difference(DateTime.utc(2026)).inDays %
          daily.length];

  List<HadithTopic> searchTopics(String query) {
    final key = _fold(query);
    final terms = key.split(RegExp(r'\s+'));
    final exact = <HadithTopic>[], matches = <HadithTopic>[];
    for (final topic in topics.values) {
      if (!terms.every(topic.keywords.contains)) continue;
      if (_fold(topic.title) == key || topic.slug == key) {
        exact.add(topic);
      } else {
        matches.add(topic);
      }
    }
    return [...exact, ...matches];
  }

  List<HadithReport> search(String query, [HadithTopic? topic]) {
    final ids = topic?.ids.toSet();
    final key = _fold(query);
    final number = _number.firstMatch(key);
    if (number != null) {
      final report = reports[int.tryParse(number[1]!)];
      return [
        if (report != null && (ids == null || ids.contains(report.id))) report,
      ];
    }
    final match = _collection.firstMatch(key);
    final book = ['bukhari', 'البخاري'].contains(match?[1])
        ? 'البخاري'
        : 'مسلم';
    final reference = match == null
        ? null
        : RegExp('^صحيح $book [^\\n]*\\(${match[2]}\\)', multiLine: true);
    final tokens = key.split(RegExp(r'\s+'));
    return [
      for (final r in ordered)
        if ((ids == null || ids.contains(r.id)) &&
            (key.isEmpty ||
                (reference?.hasMatch(r.original.reference) ??
                    tokens.every(r.keywords.contains))))
          r,
    ];
  }

  Uri assabile({HadithTopic? topic, String query = ''}) {
    final host = language == AppLanguage.arabic ? 'ar' : 'www';
    final slug = topic?.slug;
    return Uri.https(
      '$host.assabile.com',
      query.isNotEmpty
          ? '/hadith/search'
          : slug == null
          ? '/hadith'
          : '/hadith/topics/$slug',
      query.isNotEmpty ? {'q': query} : null,
    );
  }

  static Future<HadithCatalog> load(AppLanguage language) async {
    final files = <String, Uint8List>{};
    for (final name in {
      'catalog.json',
      'ar.gz',
      if (language != AppLanguage.arabic) 'en.gz',
      '${language.code}.gz',
    }) {
      final bytes = await rootBundle.load('assets/hadith/$name');
      files[name] = Uint8List.sublistView(bytes);
    }
    return compute(_decode, (language, files));
  }

  static HadithCatalog _decode((AppLanguage, Map<String, Uint8List>) input) {
    final (language, files) = input;
    final index = jsonDecode(utf8.decode(files['catalog.json']!));
    Map<int, HadithText> edition(AppLanguage lang) {
      final data = jsonDecode(
        utf8.decode(gzip.decode(files['${lang.code}.gz']!)),
      );
      return {
        for (final entry in (data['reports'] as Map).entries)
          int.parse(entry.key): HadithText(lang, data['date'], entry.value),
      };
    }

    final arabic = edition(AppLanguage.arabic);
    final english = language == AppLanguage.arabic
        ? const <int, HadithText>{}
        : edition(AppLanguage.english);
    final local = switch (language) {
      AppLanguage.arabic => arabic,
      AppLanguage.english => english,
      _ => edition(language),
    };
    return HadithCatalog._(language, index, {
      for (final entry in arabic.entries)
        entry.key: HadithReport(
          entry.key,
          entry.value,
          local[entry.key],
          english[entry.key],
        ),
    });
  }
}
