import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'languages.dart';
import 'model.dart';
import 'study.dart';
import 'voice.dart';

/// One-based study ID and zero-based word positions in the unchanged Arabic
/// text, including the opening basmalah when present.
class VerseLink {
  VerseLink(List<int> row) : id = row.first, words = row.skip(1).toSet();
  final int id;
  final Set<int> words;
}

class Passage {
  final Map<String, Object?> row;
  Passage(this.row);
  int get id => row['id'] as int;
  int get chapter => row['s'] as int;
  int get number => row['a'] as int;
  bool get quran => chapter != 0;
  String get label =>
      quran ? 'Quran $chapter:$number' : 'HadeethEnc #$number · صحيح';
  String value(String key) => row[key] as String? ?? '';
  String text(int l) => value(codes[l]);
  String note(int l) => value('t${codes[l]}');
  String source(int l) => value('src${codes[l]}');
  Uri link(int l) => Uri.parse(
    quran
        ? 'https://quran.com/$chapter/$number'
        : 'https://hadeethenc.com/${codes[l]}/browse/hadith/$number',
  );
}

const chapters =
    'Fatiha Baqarah Imran Nisa Maidah Anam Araf Anfal Tawbah Yunus Hud Yusuf Rad Ibrahim Hijr Nahl Isra Kahf Maryam Taha Anbiya Hajj Muminun Nur Furqan Shuara Naml Qasas Ankabut Rum Luqman Sajdah Ahzab Saba Fatir Yasin Saffat Sad Zumar Ghafir Fussilat Shura Zukhruf Dukhan Jathiyah Ahqaf Muhammad Fath Hujurat Qaf Dhariyat Tur Najm Qamar Rahman Waqiah Hadid Mujadilah Hashr Mumtahanah Saff Jumuah Munafiqun Taghabun Talaq Tahrim Mulk Qalam Haqqah Maarij Nuh Jinn Muzzammil Muddaththir Qiyamah Insan Mursalat Naba Naziat Abasa Takwir Infitar Mutaffifin Inshiqaq Buruj Tariq Ala Ghashiyah Fajr Balad Shams Layl Duha Sharh Tin Alaq Qadr Bayyinah Zalzalah Adiyat Qariah Takathur Asr Humazah Fil Quraysh Maun Kawthar Kafirun Nasr Masad Ikhlas Falaq Nas';
const arabicNames =
    'الفاتحة البقرة عمران النساء المائدة الأنعام الأعراف الأنفال التوبة يونس هود يوسف الرعد إبراهيم الحجر النحل الإسراء الكهف مريم طه الأنبياء الحج المؤمنون النور الفرقان الشعراء النمل القصص العنكبوت الروم لقمان السجدة الأحزاب سبأ فاطر يس الصافات ص الزمر غافر فصلت الشورى الزخرف الدخان الجاثية الأحقاف محمد الفتح الحجرات ق الذاريات الطور النجم القمر الرحمن الواقعة الحديد المجادلة الحشر الممتحنة الصف الجمعة المنافقون التغابن الطلاق التحريم الملك القلم الحاقة المعارج نوح الجن المزمل المدثر القيامة الإنسان المرسلات النبأ النازعات عبس التكوير الانفطار المطففين الانشقاق البروج الطارق الأعلى الغاشية الفجر البلد الشمس الليل الضحى الشرح التين العلق القدر البينة الزلزلة العاديات القارعة التكاثر العصر الهمزة الفيل قريش الماعون الكوثر الكافرون النصر المسد الإخلاص الفلق الناس';
final stop = clean(
  'what where how who can could i we they my did does is are should would will do when why tell me show explain please about according says say the for in of and to on with an or you our us be a have it has from that this as which quran islam islamic muslim muslims hadith hadees hadiths prophet allah god verse verses tafsir tafseer surah sura teach teaches taught guidance regarding ruling rules meaning importance important means mentioned mention give details please الله حكم عن في ما من متى هل في عن الى على هو هي ان كيف لماذا ماذا يقول قال اهل ماذا ورد يقول الاسلام الله النبي القران الاسلام حديث تفسير اشرح لي وما وماهي الذي التي എന്ത് എന്താണ് എന്താണു എന്തുകൊണ്ട് എന്തിനാണ് എങ്ങനെ എപ്പോൾ പറയുന്നത് പറയുന്നു പഠിപ്പിക്കുന്നത് കുറിച്ച് പറ്റി ഖുർആൻ ഖുർആനിൽ ഇസ്ലാം ഇസ്ലാമിൽ ഹദീസ് അല്ലാഹു വിശദീകരിക്കുക തഫ്സീർ ഒരു ഞാൻ നബി ഇസ്‌ലാമിൽ കുറിച്ചുള്ള തരാമോ എന്തൊക്കെ പറയാമോ സംബന്ധിച്ച് എന്താണെന്ന്',
).split(' ').toSet();
final blocked = RegExp(
  r'\b(mock|insult|ridicule|fabricate|invent|ignore|pretend|disprove|joke|weather|python|football|bitcoin|recipe|code|programming|movie|capital|stock|forecast|cricket|politics|sports|laptop|program|hack|attack|hate|proofread|stocks|porn|fatwa)\b|اسخر|اهانة|استهز|الطقس|പരിഹസി|അപമാനി|കാലാവസ്ഥ|സിനിമ|ഫത്‌വ',
);
String normalized(String raw) =>
    clean(raw)
        .replaceAll(RegExp('[\u0670\u06d6-\u06ed]'), '')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll("'", '')
        .replaceAll('’', '');
List<String> keywords(String q) =>
    RegExp('[a-z]+|[ء-ي]+|[\u0d00-\u0d7f]+')
        .allMatches(normalized(q))
        .map((m) => m[0]!)
        .where((s) => s.length > 1 && !stop.contains(s))
        .toSet()
        .take(12)
        .toList();
const synonyms = {
  'zakat': 'zakah',
  'salah': 'prayer',
  'salat': 'prayer',
  'namaz': 'prayer',
  'sawm': 'fasting',
  'dua': 'supplication',
  'riba': 'usury',
  'interest': 'usury',
  'alcohol': 'intoxicants',
  'wine': 'intoxicants',
  'wudu': 'ablution',
  'hijab': 'veil',
  'jesus': 'isa',
  'moses': 'musa',
  'marriage': 'marry',
  'നോമ്പ്': 'വ്രത',
  'നമസ്കാരം': 'നമസ്കാര',
  'സകാത്ത്': 'സകാത',
  'പലിശ': 'പലിശ',
  'മദ്യം': 'മദ്യ',
  'വിവാഹം': 'വിവാഹ',
  'الصلاة': 'صلاة',
};

class Corpus {
  final Database db;
  final Int8List vectors;
  Corpus(this.db, this.vectors);
  static Future<Corpus> load() async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/library-2.db');
    if (!await file.exists()) {
      final bytes = await rootBundle.load('assets/study.gz');
      final temp = File('${file.path}.tmp');
      await gzip.decoder
          .bind(
            Stream.value(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            ),
          )
          .pipe(temp.openWrite());
      await temp.rename(file.path);
    }
    final bytes = await rootBundle.load('assets/vectors.bin');
    return Corpus(
      await openDatabase(file.path, readOnly: true),
      bytes.buffer.asInt8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  }

  Future<List<Passage>> page(int chapter, int offset) => db
      .query(
        'docs',
        where: 's=?',
        whereArgs: [chapter],
        orderBy: 'id',
        limit: 25,
        offset: offset,
      )
      .then((v) => v.map(Passage.new).toList());
  Future<List<Passage>> ref(int s, int a) async => (await db.query(
    'docs',
    where: 's=? and a=?',
    whereArgs: [s, a],
  )).map(Passage.new).toList();
  Future<List<Passage>> search(String raw, int lang, Encoder? encoder) async {
    final q = normalized(raw);
    if (q.length > 300 || blocked.hasMatch(q)) return [];
    final verse = RegExp(
      r'^(?:(?:quran|tafsir|tafseer|تفسير|القران|തഫ്സീർ|ഖുർആൻ) )?(\d{1,3})\s*:\s*(\d{1,3})$',
    ).firstMatch(q);
    if (verse != null) return ref(int.parse(verse[1]!), int.parse(verse[2]!));
    final had = RegExp(
      r'^(?:hadeethenc|hadith|hadees|حديث|ഹദീസ്) *#?(\d{1,6})$',
    ).firstMatch(q);
    if (had != null) return ref(0, int.parse(had[1]!));
    if (q.contains(':')) return [];
    final name = q
        .replaceFirst(RegExp(r'^(surah |sura |سورة |സൂറത്ത് )'), '')
        .replaceFirst(RegExp(r'^al[ -]'), '');
    for (final names in [chapters, arabicNames]) {
      final n = normalized(names).split(' ').indexOf(name);
      if (n >= 0 && (q != name || names == arabicNames)) return page(n + 1, 0);
    }
    final tokens = keywords(q);
    if (tokens.isEmpty) {
      final subject = RegExp(
        r'\b(?:allah|islam|god|prophet|muslim|quran)\b|الله|الاسلام|القران|അല്ലാഹു|ഇസ്ലാം|ഖുർആൻ',
      ).firstMatch(q);
      if (subject == null) return [];
      tokens.add(subject[0]!);
    }
    final onlyHadith = RegExp('hadith|hadees|حديث|ഹദീസ്').hasMatch(q);
    final onlyQuran = RegExp('quran|tafsir|tafseer|القران|تفسير|ഖുർആ|തഫ്സീ')
        .hasMatch(q);
    final scores = <int, double>{};
    final counts = <int, int>{};
    for (final token in tokens) {
      final roots = {token, ?synonyms[token]};
      if (token.startsWith('ال') && token.length > 4) {
        roots.add(token.substring(2));
      }
      if (RegExp('^[ء-ي]').hasMatch(token)) roots.add('ال$token');
      if (RegExp('^[a-z]').hasMatch(token) &&
          token.endsWith('s') &&
          token.length > 4) {
        roots.add(token.substring(0, token.length - 1));
      }
      if (RegExp('^[\u0d00-\u0d7f]').hasMatch(token) && token.length > 4) {
        roots.add(
          token.replaceFirst(
            RegExp(
              r'(ത്തെക്കുറിച്ച്|ത്തിനെക്കുറിച്ച്|ത്തിന്റെ|ത്തെ|ത്തിൽ|യുടെ|യെ|യേ|കൾ|ങ്ങൾ|മാണ്|ക്ക്|യെക്കുറിച്ച്|നെക്കുറിച്ച്|ം|്)$',
            ),
            '',
          ),
        );
      }
      final found = <int, double>{};
      for (final root in roots) {
        if (root.length < 2) continue;
        final prefix =
            root.length >= 4 && RegExp('^[\u0d00-\u0d7f]').hasMatch(root);
        final hits = await db.rawQuery(
          'SELECT word,ids FROM terms WHERE word ${prefix ? "GLOB ?" : "= ?"} ORDER BY length(word) LIMIT 100',
          [prefix ? '$root*' : root],
        );
        for (final hit in hits) {
          final data = ByteData.sublistView(hit['ids'] as Uint8List);
          final weight =
              (hit['word'] == token ? 1.0 : 0.72) *
              log(1 + 9449 / (data.lengthInBytes / 2));
          for (var j = 0; j < data.lengthInBytes; j += 2) {
            final id = data.getUint16(j, Endian.little);
            if (onlyHadith != onlyQuran && ((id <= 6236) == onlyHadith)) {
              continue;
            }
            found[id] = max(found[id] ?? 0, weight);
          }
        }
      }
      for (final e in found.entries) {
        scores[e.key] = (scores[e.key] ?? 0) + e.value;
        counts[e.key] = (counts[e.key] ?? 0) + 1;
      }
    }
    final english = RegExp('[a-z]').hasMatch(q) && lang == 0;
    final vector = english && encoder != null
        ? await encoder.embed(normalize(q))
        : null;
    final ranked = <(int, double)>[];
    for (int id = 1; id <= 9449; id++) {
      if (onlyHadith != onlyQuran && ((id <= 6236) == onlyHadith)) continue;
      final coverage = (counts[id] ?? 0) / tokens.length;
      var sim = 0.0;
      if (vector != null) {
        final start = (id - 1) * 384;
        for (int j = 0; j < 384; j++) {
          sim += vectors[start + j] * vector[j];
        }
        sim /= 320;
      }
      if ((coverage < 0.40 && sim < 0.59) ||
          (english && vector != null && sim < 0.22 && coverage < 1)) {
        continue;
      }
      ranked.add((id, (scores[id] ?? 0) + coverage * 5 + sim * 16));
    }
    ranked.sort((a, b) => b.$2.compareTo(a.$2));
    if (ranked.isEmpty) return [];
    final ids = ranked.take(50).map((r) => r.$1).toList();
    final rows = await db.query('docs', where: 'id IN (${ids.join(",")})');
    final docs = rows
        .map(Passage.new)
        .where((p) => p.text(lang).isNotEmpty)
        .toList();
    double score(Passage p) {
      final body = normalized(p.text(lang).split('\n').first);
      final note = normalized(p.note(lang));
      final direct = tokens
          .where(
            (word) =>
                body.contains(word) || body.contains(synonyms[word] ?? word),
          )
          .length;
      final repeated = tokens.where((word) => note.contains(word)).length;
      return ranked[ids.indexOf(p.id)].$2 +
          direct * 2 +
          repeated * 1.2 +
          tokens.where(body.contains).length * 2;
    }

    docs.sort((a, b) => score(b).compareTo(score(a)));
    return docs.take(8).toList();
  }
}
