import 'dart:io';

import 'package:clock/clock.dart' show Clock, clock, withClock;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/challenge_questions.dart';
import 'package:muslim_prime/challenge_round.dart';
import 'package:muslim_prime/challenge_verses.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/recitation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const english = AppLanguage.english;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Shared UTC day, distinct topics, matched sources and choices in every language', () {
    final day = challengeDay(DateTime.parse('2026-12-31T03:00:00+05:30'));
    expect(day, challengeDay(DateTime.utc(2026, 12, 30)));
    expect(challengeDay(DateTime.utc(2026, 12, 31)), day + 1);
    final samples = <String>{};
    for (var i = 0; i < 120; i++) {
      final items = challengeQuestions(day + i, english);
      samples.add(items.first.sample!);
      for (final language in AppLanguage.values) {
        final questions = challengeQuestions(day + i, language);
        expect(questions, hasLength(10));
        expect(questions.map((q) => q.topic).toSet(), hasLength(10));
        expect(questions.map((q) => q.prompt).toSet(), hasLength(10));
        for (final (j, q) in questions.indexed) {
          expect(q.source, items[j].source, reason: language.code);
          expect(q.voice, items[j].voice);
          expect(q.choices, hasLength(q.voice == null ? 4 : 2));
          expect(
            q.choices.toSet(),
            hasLength(q.choices.length),
            reason: q.prompt,
          );
          expect(q.choices, everyElement(isNotEmpty));
        }
      }
      final offline = challengeQuestions(day + i, english, textOnly: true);
      for (var n = 0; n < 9; n++) {
        expect(offline[n].choices, items[n].choices);
      }
      expect(offline.last.voice, isNull);
      expect(offline.last.choices.toSet(), hasLength(4));
      expect(
        items.last.choices.first,
        reciters.keys.elementAt(items.last.voice!),
      );
    }
    expect(samples, hasLength(challengeVerses.length));
  });

  test(
    'Every ayah, verse pair and hadith resolves to the bundled source',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('challenge-test');
      final file = File('${dir.path}/study.db');
      await file.writeAsBytes(
        gzip.decode(
          Uint8List.sublistView(await rootBundle.load('assets/study.gz')),
        ),
      );
      final db = await databaseFactoryFfi.openDatabase(
        file.path,
        options: OpenDatabaseOptions(readOnly: true),
      );
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });
      final rows = await db.rawQuery('SELECT s,a,ar FROM docs');
      final texts = {
        for (final row in rows)
          (row['s'] as int, row['a'] as int): row['ar'] as String,
      };
      final counts = <String, int>{};
      for (final text in texts.values) {
        counts[text] = (counts[text] ?? 0) + 1;
      }
      for (final (id, a, b) in challengeVerses) {
        expect(texts[(surah(id), ayah(id))], a);
        expect(texts[(surah(id), ayah(id) + 1)], b);
        expect(counts[a], 1);
        expect(counts[b], 1);
      }
      for (var day = 0; day < 120; day++) {
        final questions = challengeQuestions(day, english);
        for (final q in [
          ...questions,
          challengeQuestions(day, english, textOnly: true).last,
        ]) {
          final (s, v) = q.source;
          for (var a = v; a <= (q.end ?? v); a++) {
            expect(texts[(s, a)], isNotEmpty, reason: q.citation);
          }
        }
        final sequence = questions[4];
        final (s, a) = sequence.source;
        final pair = [sequence.sample!, sequence.choices.first];
        expect(day.isEven ? pair : pair.reversed, [
          texts[(s, a)],
          texts[(s, a + 1)],
        ]);
        expect(sequence.choices, everyElement(isIn(counts.keys)));
      }
    },
  );

  test(
    'Hint, locked answers, resume, first score and consecutive-day streaks',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final first = ChallengeRound(20000, english, prefs);
      first.useHint(0);
      expect(first.order(0), hasLength(2));
      expect(first.order(0), contains(0));
      first.answer(0, first.order(0).firstWhere((n) => n != 0));
      first.answer(0, 0);
      expect(first.score, 0);
      final resumed = ChallengeRound(20000, AppLanguage.arabic, prefs);
      expect(resumed.answered, 1);
      expect(resumed.order(0), first.order(0));
      resumed.useHint(1);
      expect(resumed.order(1), hasLength(4));
      for (var i = 1; i < 9; i++) {
        resumed.answer(i, 0);
      }
      resumed.useTextQuestion(9);
      final last = ChallengeRound(20000, english, prefs);
      expect(last.question(9).voice, isNull);
      last.answer(9, 0);
      expect(last.score, 9);
      expect(last.streak, 1);

      ChallengeRound finish(int day, SharedPreferences? store) {
        final round = ChallengeRound(day, english, store);
        for (var i = 0; i < 10; i++) {
          round.answer(i, 0);
        }
        return round;
      }

      expect(finish(20000, null).score, 10);
      expect(finish(20000, prefs).score, 9);
      expect(finish(20001, prefs).streak, 2);
      expect(finish(20003, prefs).streak, 1);
    },
  );

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text, findRichText: true);
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        160,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(target.last);
    await tester.pumpAndSettle();
    await tester.tap(target.last);
    await tester.pumpAndSettle();
  }

  for (final language in AppLanguage.values) {
    testWidgets(
      '${language.code} · Today to results, offline alternative, review and replay',
      (tester) async {
        tester.view.physicalSize = const Size(340, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'app.locale': language.code,
          'ramadan.mode': 2,
        });
        final s = language.strings;
        final day = challengeDay(clock.now());
        final list = challengeQuestions(day, language, textOnly: true);
        await tester.pumpWidget(const Prime(download: false));
        await tester.pumpAndSettle();
        await tap(tester, s.dailyChallenge);
        await tap(tester, '50/50');
        for (final (i, q) in list.indexed) {
          if (i == 9) await tap(tester, s.challengeText);
          expect(find.text(q.prompt), findsOneWidget);
          await tap(tester, q.choices[i == 1 ? 1 : 0]);
          expect(find.text(q.citation), findsOneWidget);
          if (i == 1) {
            expect(find.text(s.challengeAnswer), findsOneWidget);
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(find.text(s.challengeResume('2')), findsOneWidget);
            await tap(tester, s.dailyChallenge);
            expect(find.text('50/50'), findsNothing);
          } else {
            await tap(tester, i == 9 ? s.learningSeeResults : s.coachNext);
          }
        }
        expect(find.text('9 / 10'), findsOneWidget);
        expect(find.text(s.challengeReview), findsOneWidget);
        await tap(tester, s.challengePractice);
        expect(find.text(s.challengePracticeNote), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(s.challengeScore('9')), findsOneWidget);
        await tap(tester, s.dailyChallenge);
        expect(find.text('9 / 10'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Unavailable audio keeps a text alternative and a shareable score',
    (tester) async {
      final day = challengeDay(clock.now());
      SharedPreferences.setMockInitialValues({
        'challenge.$day': List<String>.filled(9, '0'),
      });
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      await tap(tester, 'Daily Challenge');
      // No path provider or audio player is registered in the test environment.
      await tap(tester, english.strings.coachListen);
      expect(
        find.text(
          english.strings.learningAudioUnavailableDownloadThisSurahInQuran,
        ),
        findsOneWidget,
      );
      await tap(tester, english.strings.challengeText);
      final last = challengeQuestions(day, english, textOnly: true).last;
      await tap(tester, last.choices.first);
      await tap(tester, 'See results');
      await tap(tester, 'Copy score');
      expect(copied, contains('10/10'));
      expect(copied, contains('🟩🟩🟩🟩🟩\n🟩🟩🟩🟩🟩'));
      expect(copied, isNot(contains(last.choices.first)));
    },
  );

  testWidgets('A challenge left open across UTC midnight starts a new set', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 31, 23, 59, 58);
    await withClock(Clock(() => now), () async {
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      await tap(tester, 'Daily Challenge');
      await tap(
        tester,
        challengeQuestions(challengeDay(now), english).first.choices.first,
      );
      await tap(tester, 'Next');
      expect(find.text('Question 2 of 10'), findsOneWidget);
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 10'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(ChallengeRound.savedAnswers(prefs, challengeDay(now)), isEmpty);
      expect(ChallengeRound.savedAnswers(prefs, challengeDay(now) - 1), [0]);
    });
  });
}
