import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'corpus.dart';

bool countQuestion(String raw) => RegExp(
  r'\b(how many times|how often|how many mentions|how many verses|number of times)\b|كم مر|عدد مر|എത്ര ?തവണ|എത്ര പ്രാവശ്യം',
).hasMatch(normalized(raw));

Map<String, List<String>> _parse(Uint8List bytes) {
  final index = <String, List<String>>{};
  for (final line in const LineSplitter().convert(
    utf8.decode(gzip.decode(bytes)),
  )) {
    if (!line.contains('\tPN\t') || !line.contains('LEM:')) continue;
    final fields = line.substring(1).split(':');
    final lemma = line.split('LEM:')[1].split('|').first;
    (index[lemma] ??= []).add('${fields[0]}:${fields[1]}');
  }
  return index;
}

// The corpus uses Buckwalter transliteration. Convert its vowel marks,
// silent letters and doubled consonants to common Latin spellings.
// Ambiguous generated keys are excluded instead of picking a name.
Map<String, String> latinNames(Iterable<String> lemmas) {
  const letters = {
    'A': 'a',
    'Y': 'a',
    'E': '',
    '>': '',
    '<': '',
    "'": '',
    '}': '',
    '&': '',
    'H': 'h',
    'S': 's',
    'T': 't',
    'D': 'd',
    'Z': 'z',
    'z': 'z',
    'v': 'th',
    '*': 'dh',
    'x': 'kh',
    r'$': 'sh',
    'g': 'gh',
    'p': 'h',
    'o': '',
    '^': '',
    '_': '',
    '#': '',
    '{': 'a',
    '`': '',
  };
  final candidates = <String, Set<String>>{};
  for (final lemma in lemmas) {
    final word = lemma
        .replaceAll(RegExp('[0-9]'), '')
        .replaceAllMapped(RegExp(r'(.)~'), (m) => '${m[1]}${m[1]}')
        .replaceAll('iy', 'ii')
        .replaceAll('uw', 'uu');
    final latin = word.split('').map((c) => letters[c] ?? c).join();
    final short = latin.replaceAllMapped(RegExp(r'([aiu])\1+'), (m) => m[1]!);
    final forms = {
      latin,
      short,
      short.replaceAll('ya', 'ia'),
      latin.replaceAll('ii', 'ee').replaceAll('uu', 'oo'),
    };
    for (final key in forms) {
      if (key.length < 3 || !RegExp(r'^[a-z]+$').hasMatch(key)) {
        continue;
      }
      (candidates[key] ??= {}).add(lemma);
    }
  }
  return {
    for (final e in candidates.entries)
      if (e.value.length == 1) e.key: e.value.single,
  };
}

class MentionIndex {
  final Map<String, String> aliases;
  final Map<String, List<String>> positions;
  MentionIndex(this.aliases, this.positions);
  late final _latin = latinNames(positions.keys);
  static Future<MentionIndex> load() async {
    final file = await rootBundle.load('assets/morphology.gz');
    final words = jsonDecode(
      await rootBundle.loadString('assets/aliases.json'),
    );
    return MentionIndex(
      Map<String, String>.from(words as Map),
      await compute(_parse, Uint8List.sublistView(file)),
    );
  }

  MentionResult? count(String raw) {
    final q = normalized(raw)
        .replaceAll('ā', 'a')
        .replaceAll('ī', 'i')
        .replaceAll('ū', 'u')
        .replaceAll('ḥ', 'h')
        .replaceAll('ʿ', '');
    if (!countQuestion(q) ||
        blocked.hasMatch(q) ||
        q.length > 180 ||
        RegExp(
          r'\b(hadith|hadees|tafsir|and|chapter|surah|sura|before|after|only|children|sons|daughter|died|created|ate)\b|حديث|سورة|سوره|ഹദീസ്|സൂറ|[0-9]',
        ).hasMatch(q)) {
      return null;
    }
    if (!RegExp(
      r'\b(quran|koran|qur an|quraan|mentioned|mentions|appears)\b|قران|ذكر|ഖുർ|ഖുര്|പരാമർശ|പറഞ്ഞ',
    ).hasMatch(q)) {
      return null;
    }
    final names = <String, String>{};
    for (final m in RegExp('[a-z]+|[ء-ي]+|[ഀ-ൿ]+').allMatches(q)) {
      final word = m[0]!;
      if ({
        'quran',
        'quraan',
        'koran',
        'islam',
        'muslim',
        'القران',
        'الاسلام',
      }.contains(word)) {
        continue;
      }
      final key = word.replaceFirst(RegExp(r'ം$'), 'മ');
      final lemma = aliases[key] ?? aliases[word] ?? _latin[word];
      if (lemma != null) names[lemma] = word;
    }
    if (names.length != 1) return null;
    final entry = names.entries.single;
    final rows = positions[entry.key];
    if (rows == null || rows.isEmpty) return null;
    return MentionResult(entry.value, rows.length, rows.toSet().toList());
  }
}

class MentionResult {
  final String name;
  final int total;
  final List<String> refs;
  MentionResult(this.name, this.total, this.refs);
  String answer(int lang) => [
    '“$name” occurs $total times in the Arabic Quran across ${refs.length} verses.',
    'ഖുർആനിലെ ${refs.length} ആയത്തുകളിൽ “$name” എന്ന പേര് $total തവണ കാണുന്നു.',
    'ورد اسم «$name» في القرآن الكريم $total مرة في ${refs.length} آية.',
  ][lang];
  Future<List<Passage>> passages(Corpus corpus, {int offset = 0}) async {
    final keys = refs.skip(offset).take(25).toList();
    if (keys.isEmpty) return [];
    final where = List.filled(keys.length, '(s=? AND a=?)').join(' OR ');
    final args = keys.expand((key) => key.split(':').map(int.parse)).toList();
    return (await corpus.db.query(
      'docs',
      where: where,
      whereArgs: args,
      orderBy: 'id',
    )).map(Passage.new).toList();
  }
}
