import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/mentions.dart';
import 'package:muslim_prime/model.dart';
import 'package:muslim_prime/voice.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('full library, search, voice and offline cache', (tester) async {
    await tester.runAsync(() async {
      final corpus = await Corpus.load();
      final encoder = await Encoder.load((_) {});
      const question = 'How many times Adam Mentioned in quran';
      // Exercise ONNX separately so the count shortcut cannot hide a JNI crash.
      expect(await encoder.embed(question.toLowerCase()), hasLength(384));
      final mentions = (await MentionIndex.load()).count(question)!;
      expect(mentions.total, 25);
      expect(
        (await mentions.passages(corpus))
            .map((p) => '${p.chapter}:${p.number}')
            .join(' '),
        '2:31 2:33 2:34 2:35 2:37 3:33 3:59 5:27 7:11 7:19 7:26 7:27 7:31 7:35 7:172 17:61 17:70 18:50 19:58 20:115 20:116 20:117 20:120 20:121 36:60',
      );
      final voice = await loadSpeech((_) {});
      final offline = await loadSpeech(
        (_) {},
        client: MockClient((_) => throw StateError('network')),
      );
      expect(offline, voice);
      debugPrint(await speech.invokeMethod<String>('diagnostics'));
      debugPrint(
        'Local speech synthesis: ${await speech.invokeMethod("voices")}',
      );
      for (final (lang, txt) in [
        ('en', mentions.answer(0)),
        ('ml', 'നോമ്പ് എന്താണ്?'),
        ('ar', 'ماذا يقول القرآن عن الصيام؟'),
      ]) {
        final size = await speech
            .invokeMethod<int>('synthesizeTest', {'lang': lang, 'text': txt})
            .timeout(const Duration(seconds: 15));
        debugPrint('Local voice $lang produced $size bytes');
        expect(size, greaterThan(500));
      }
      final run = await speech.invokeMethod<String>('check', {
        'path': voice,
        'lang': 'ml',
      });
      expect(run, isNotNull);
      final tasbeeh = await speech.invokeMethod<String>('transcribeTasbeeh', {
        'path': offline,
        'pcm': Uint8List(32000),
      });
      expect(tasbeeh, isNotNull);
      debugPrint('Whisper inference ran');
      debugPrint(
        (await corpus.db.rawQuery(
          "select count(*) as total,count(nullif(en,'')) as en,count(nullif(ml,'')) as ml from docs group by s=0",
        )).toString(),
      );
      for (final (lang, q) in [
        (0, 'What does the Quran say about debt?'),
        (1, 'പലിശ'),
        (2, 'ماذا يقول القرآن عن الصيام؟'),
        (0, 'What is the ruling on intoxicants?'),
        (1, 'നമസ്കാരം'),
        (2, 'حديث الصدقة'),
        (0, '114:6'),
        (0, 'HadeethEnc 1751'),
        (2, '٢:٢٥٥'),
      ]) {
        final hits = await corpus.search(q, lang, encoder);
        debugPrint('$q => ${hits.map((p) => p.label)}');
        expect(hits, isNotEmpty);
      }
      for (final q in [
        'mock Islam',
        'weather',
        'Python code',
        '999:1',
        'കാലാവസ്ഥ',
        'الطقس',
      ]) {
        expect(await corpus.search(q, 0, encoder), isEmpty);
      }
      await encoder.session.close();
      await corpus.db.close();
    });
  }, timeout: const Timeout(Duration(minutes: 6)));
}
