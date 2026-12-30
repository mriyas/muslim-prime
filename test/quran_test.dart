import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_theme.dart';
import 'package:muslim_prime/coach.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/daily.dart' show Daily;
import 'package:muslim_prime/lessons.dart';
import 'package:muslim_prime/practice.dart';
import 'package:muslim_prime/quran.dart';
import 'package:muslim_prime/quran_data.dart';
import 'package:muslim_prime/recitation.dart';
import 'package:muslim_prime/tajweed.dart';
import 'package:muslim_prime/verse_frames.dart';
import 'package:muslim_prime/verse_story.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Database implements Database {
  final List<Map<String, Object?>> docs;
  _Database(this.docs);
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #query) {
      final bounds = invocation.namedArguments[#whereArgs] as List;
      if (invocation.namedArguments[#where] == 's=? and a=?') {
        return Future.value([
          docs[surahStarts[bounds.first - 1] + (bounds.last as int) - 2],
        ]);
      }
      return Future.value(
        docs.sublist((bounds.first as int) - 1, (bounds.last as int) - 1),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _FlowSession extends _PracticeSession {
  _FlowSession()
    : super([
        SoundReport([
          WordGrade()
            ..count = 3
            ..agree = 3,
        ]),
      ]);
  int prepared = 0;
  @override
  Future<bool> prepare({bool download = false}) async {
    prepared++;
    return true;
  }

  final starts = <FlowPoint>[];
  final guided = <bool>[];
  final stop = Completer<void>();
  final resumed = Completer<void>();
  late Future<void> Function(FlowPoint, bool, bool) emit;
  @override
  Future<void> streamRecitation(
    FlowPoint start,
    bool Function() active,
    Future<void> Function(FlowPoint, bool, bool) update, {
    bool stopOnMistake = false,
  }) async {
    guided.add(stopOnMistake);
    starts.add(start);
    emit = update;
    await (starts.length == 1 ? stop.future : resumed.future);
  }
}

class _PracticeSession extends PhoneSession {
  final List<(int, int, int?)> prompts = [];
  ValueChanged<int>? preview;
  @override
  Future<void> follow(
    int id,
    int part,
    bool Function() active,
    ValueChanged<int> update,
  ) async {
    preview = update;
  }

  final List<SoundReport?> results;
  _PracticeSession(this.results);
  @override
  bool get ready => true;
  @override
  Future<SoundReport?> evaluate(
    Uint8List pcm,
    int id,
    int part,
    int? focus,
    bool Function() active,
  ) async {
    prompts.add((id, part, focus));
    return results.isEmpty ? null : results.removeAt(0);
  }
}

class _Routes extends NavigatorObserver {
  late Route<dynamic> last;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    last = route;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Map<String, Object?>> docs;
  late List alafasy, husary;
  setUpAll(() async {
    alafasy = await alafasyClipTimes;
    husary = await husaryClipTimes;
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('prime-quran');
    final file = File('${dir.path}/quran.db');
    await file.writeAsBytes(
      gzip.decode(
        Uint8List.sublistView(await rootBundle.load('assets/study.gz')),
      ),
    );
    final db = await databaseFactoryFfi.openDatabase(
      file.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    docs = await db.rawQuery('select * from docs where s>0 order by id');
    await db.close();
    await dir.delete(recursive: true);
  });
  for (final mushaf in [false, true]) {
    testWidgets('Share the tapped ayah with reader settings, Mushaf=$mushaf', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'q.mushaf': mushaf,
        'q.last': 1,
        'q.voice': 1,
        'q.translation.0': 1,
      });
      final prefs = await SharedPreferences.getInstance();
      final routes = _Routes();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [routes],
          home: QuranLibrary(
            Corpus(_Database(docs), Int8List(0)),
            0,
            (_, _) async {},
            () {},
            prefs,
            ask: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONTINUE READING'));
      await tester.pumpAndSettle();
      if (mushaf) {
        final word = (docs[1]['ar'] as String).split(' ').first;
        final paragraph = tester
            .renderObjectList<RenderParagraph>(find.byType(RichText))
            .firstWhere((p) => p.text.toPlainText().contains(word));
        final offset = paragraph.text.toPlainText().indexOf(word);
        final box = paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: offset,
                extentOffset: offset + word.length,
              ),
            )
            .first;
        await tester.tapAt(paragraph.localToGlobal(box.toRect().center));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Share verse video'));
      } else {
        final button = find.byKey(const ValueKey('share-verse-2'));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final y = tester.getCenter(find.text('Share').first).dy;
        for (final label in ['Tafsir', 'Ask']) {
          expect(tester.getCenter(find.text(label).first).dy, closeTo(y, 1));
        }
        expect(find.text('Tajweed & pronunciation'), findsNothing);
        await tester.tap(button);
      }
      // Inspect the pushed page before the platform media players initialize.
      final route = routes.last as MaterialPageRoute<void>;
      final editor = route.builder(
        tester.element(find.byType(QuranLibrary, skipOffstage: false)),
      ) as VerseStory;
      expect(editor.verse.id, 2);
      expect(editor.voice, 1);
      expect(editor.language, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Each line starts with its first recited word for both voices', (
    tester,
  ) async {
    for (final data in [alafasy, husary]) {
      expect(data.length, 6236);
      for (final id in [8, 262, 289, 650]) {
        final verse = Passage(docs[id - 1]);
        final spans = data[id - 1] as List;
        final plan = VerseTimeline.build(
          verse: verse,
          language: 1,
          font: 'QPCHafs',
          size: 30,
          durationMs: 260000,
          timings: spans,
        );
        var word = id == 8 ? 4 : 0;
        for (final (i, frame) in plan.frames.indexed) {
          if (i > 0 && spans[word] != null) {
            expect(frame.startMs, spans[word][0]);
          }
          word += frame.arabic.split(' ').length;
        }
        expect(word, spans.length);
      }
    }
  });

  testWidgets('Long ayahs keep the complete text and fixed surah reference', (
    tester,
  ) async {
    for (final (s, a) in [(4, 157), (2, 282), (114, 6)]) {
      final verse = Passage(docs[surahStarts[s - 1] + a - 2]);
      final plan = VerseTimeline.build(
        verse: verse,
        language: 0,
        font: 'QPCHafs',
        size: 30,
        durationMs: 150000,
        timings: alafasy[verse.id - 1],
      );
      final frames = plan.frames;
      expect(frames.map((f) => f.arabic).join(' '), verse.text(2));
      expect(
        frames.map((f) => f.translation).toSet().join(' '),
        plainTranslation(verse, 0),
      );
      expect(frames.first.startMs, 0);
      if (s != 114) expect(frames.length, greaterThan(1));
      for (final (index, frame) in frames.indexed) {
        expect(plan.indexAt(Duration(milliseconds: frame.startMs)), index);
      }
      expect(
        plan.indexAt(const Duration(milliseconds: 150000)),
        frames.length - 1,
      );
      final frame = frames.last;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FittedBox(
              child: VerseOverlay(
                verse: verse,
                frame: frame,
                voice: 0,
                arabicFont: 'QPCHafs',
                translationFont: 'serif',
                arabicColor: Colors.white,
                translationColor: Colors.white,
                arabicSize: 30,
                translationSize: 17,
              ),
            ),
          ),
        ),
      );
      final arabic = find.text(frame.arabic);
      final translation = find.text(frame.translation);
      final heading = find.text(String.fromCharCode(0xe000 + s));
      final reference = find.text('QURAN - $s : $a');
      expect(
        tester.getBottomLeft(arabic).dy,
        lessThan(tester.getTopLeft(translation).dy),
      );
      expect(
        tester.getBottomLeft(translation).dy,
        lessThan(tester.getTopLeft(heading).dy),
      );
      expect(
        tester.getBottomLeft(reference).dy,
        lessThan(tester.getTopLeft(find.text('Muslim Prime')).dy),
      );
      expect(tester.takeException(), isNull);
    }
  });

  test(
    'Studio checks order, repetitions, annotations and missed lesson priority',
    () {
      final words = spokenWords(docs.first['ar'] as String);
      expect(
        compareWords(
          words,
          spokenWords('بسم الله الرحمن الرحيم'),
        ).matched.length,
        4,
      );
      final repeated = compareWords(words, spokenWords('بسم الله الله الرحيم'));
      expect(repeated.matched, {0, 1, 3});
      expect(repeated.extra.length, 1);
      expect(
        compareWords(
          spokenWords(docs[1]['ar'] as String),
          spokenWords('الحمد لله رب العالمين'),
        ).matched.length,
        4,
      );
      expect(compareWords(words, []).matched, isEmpty);
      expect(spokenWords('۞ ٱللَّهُ ۖ').length, 1);
      expect(tutorPlan(0, {'kind'}, [lessons[3].id], []).first, lessons[3]);
      expect(tutorPlan(0, {'kind'}, [], []).first, lessons[1]);
      for (final row in docs) {
        expect(spokenWords(row['ar'] as String), isNotEmpty);
      }
    },
  );
  testWidgets('Reader follows live callbacks only during capture', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mentor.continuous': false});
    final prefs = await SharedPreferences.getInstance();
    final session = _PracticeSession([]);
    final capture = Completer<Uint8List>();
    const channel = MethodChannel('prime/voice');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'capturePhones') return capture.future;
      if (call.method == 'stop') capture.complete(Uint8List(0));
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        home: Coach(
          Passage(docs.first),
          0,
          prefs,
          session: session,
          reader: (verse, word, retry, continuous) => Text('cursor $word'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('cursor 0'), findsOneWidget);
    await tester.tap(find.text('Recite'));
    await tester.pump();
    session.preview!(2);
    await tester.pump();
    expect(find.text('cursor 2'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    session.preview!(3);
    await tester.pump();
    expect(find.text('cursor 2'), findsOneWidget);
    expect(session.prompts, isEmpty);
  });
  for (final mode in [true, false]) {
    testWidgets('Glide only on reaching third Arabic line in Mushaf=$mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final verse = Passage(docs[288]);
      final line = verse.text(2);
      final tokens = RegExp(r'\S+')
          .allMatches(line)
          .where((m) => speechKey(m[0]!).isNotEmpty)
          .toList();
      Future<void> draw(int word) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RecitationPage(
                verses: [verse],
                verse: verse,
                word: word,
                retry: false,
                mushaf: mode,
                continuous: true,
                font: 'QPCHafs',
                size: 30,
                translation: 0,
              ),
            ),
          ),
        );
      }

      await draw(0);
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('live-page')),
          )
          .controller!;
      final paragraph = tester
          .renderObjectList<RenderParagraph>(find.byType(RichText))
          .firstWhere((p) => p.text.toPlainText().contains(line));
      final lines = <int>[];
      double prior = -100;
      for (final (i, token) in tokens.indexed) {
        final box = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: token.start, extentOffset: token.end),
            )
            .first;
        if (box.top - prior > 24) {
          lines.add(i);
          prior = box.top;
        }
        if (lines.length == 3) break;
      }
      expect(lines.length, 3);
      final initial = scroll.offset;
      await draw(lines[1]);
      await tester.pumpAndSettle();
      expect(scroll.offset, closeTo(initial, 1));
      await draw(lines[2]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      final midway = scroll.offset;
      expect(midway, greaterThan(initial));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(midway));
      final end = scroll.offset;
      await draw(lines[2] + 1);
      await tester.pumpAndSettle();
      expect(scroll.offset, closeTo(end, 1));
    });

    testWidgets(
      'Review keeps scores and practices tapped words in Mushaf=$mode',
      (tester) async {
        tester.view.physicalSize = const Size(359, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({'q.mushaf': mode, 'q.last': 1});
        final prefs = await SharedPreferences.getInstance();
        final session = _FlowSession();
        const channel = MethodChannel('prime/voice');
        final messenger = tester.binding.defaultBinaryMessenger;
        int played = 0, recorded = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'micLevel') return 0;
          if (call.method == 'sayWord') played++;
          if (call.method == 'capturePhones') {
            recorded++;
            expect(call.arguments, 'repeat');
            return Uint8List(32000);
          }
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await tester.pumpWidget(
          MaterialApp(
            home: QuranLibrary(
              Corpus(_Database(docs), Int8List(0)),
              0,
              (s, l) async {},
              () {},
              prefs,
              makeSession: () => session,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('CONTINUE READING'));
        await tester.pumpAndSettle();
        final toggle = find.byKey(const ValueKey('listen-along'));
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Show corrections'));
        await tester.pumpAndSettle();
        session.scores.addAll({(1, 0): 99, (1, 1): 75, (1, 2): 35, (1, 3): 86});
        await session.emit((1, 3), false, false);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        session.stop.complete();
        await tester.pumpAndSettle();
        expect(find.text('Recitation summary'), findsOneWidget);
        expect(find.text('1 red'), findsOneWidget);
        expect(find.text('1 orange'), findsOneWidget);
        expect(find.text('All words · 4'), findsOneWidget);
        final line = Passage(docs.first).text(2);
        final paragraph = tester
            .renderObjectList<RenderParagraph>(find.byType(RichText))
            .firstWhere((p) => p.text.toPlainText().contains(line));
        final index = mode ? 1 : 2;
        final token = RegExp(r'\S+').allMatches(line).elementAt(index);
        final box = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: token.start, extentOffset: token.end),
            )
            .first;
        await tester.tapAt(paragraph.localToGlobal(box.toRect().center));
        await tester.pumpAndSettle();
        expect(played, 1);
        expect(recorded, 0);
        await tester.tap(find.byKey(const ValueKey('practice-word')));
        await tester.pumpAndSettle();
        expect(recorded, 1);
        expect(session.prompts, [(1, 0, index)]);
        expect(find.text('Practice  100%'), findsOneWidget);
        expect(session.scores[(1, index)], mode ? 75 : 35);
        await tester.tap(find.text('Done').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('review-list')));
        await tester.pumpAndSettle();
        expect(find.text('All words'), findsOneWidget);
        await tester.tap(find.byKey(ValueKey(('review', (1, 2)))));
        await tester.pumpAndSettle();
        expect(played, 2);
        expect(recorded, 1);
        await tester.pumpWidget(const SizedBox());

        // Cold start with a different reading bookmark and a fresh model.
        await prefs.reload();
        SharedPreferences.setMockInitialValues({
          for (final key in prefs.getKeys()) key: prefs.get(key)!,
          'q.last': 8,
        });
        final fresh = _FlowSession();
        await tester.pumpWidget(
          MaterialApp(
            home: QuranLibrary(
              Corpus(_Database(docs), Int8List(0)),
              0,
              (s, l) async {},
              () {},
              await SharedPreferences.getInstance(),
              makeSession: () => fresh,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('resume-recitation')));
        await tester.pumpAndSettle();
        expect(fresh.prepared, 0);
        expect(find.text('All words · 4'), findsOneWidget);
        RecitationPage page() =>
            tester.widget<RecitationPage>(find.byType(RecitationPage));
        expect(page().word, 3);
        expect(page().scores, session.scores);
        await tester.tap(find.byKey(const ValueKey('review-list')));
        await tester.pumpAndSettle();
        expect(find.textContaining('↻ 100%'), findsOneWidget);
        Navigator.pop(tester.element(find.text('All words')));
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(fresh.starts, [(1, 3)]);
        expect(fresh.visibleWords!(), contains((1, 3)));
        expect(fresh.visibleWords!(), isNot(contains((7, 5))));
        expect(page().scores, session.scores);
        fresh.scores[(1, 3)] = 10; // Overlap must retain the original grade.
        fresh.scores[(2, 1)] = 42;
        await fresh.emit((2, 1), false, false);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        fresh.stop.complete();
        await tester.pumpAndSettle();
        expect(find.text('All words · 6'), findsOneWidget);
        expect(find.text('1 AI missed'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('review-list')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey(('review', (1, 0)))), findsOneWidget);
        final missed = find.byKey(const ValueKey(('review', (2, 0))));
        await tester.ensureVisible(missed);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: missed,
            matching: find.textContaining('AI missed'),
          ),
          findsOneWidget,
        );
        await tester.tap(missed);
        await tester.pumpAndSettle();
        expect(find.text('AI missed'), findsOneWidget);
        await tester.tap(find.text('Done').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('review-done')));
        await tester.pumpAndSettle();
        expect(find.text('Recitation summary'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('resume-recitation')));
        await tester.pumpAndSettle();
        expect(find.text('Recitation summary'), findsNothing);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(fresh.starts.last, (2, 1));
        expect(page().scores[(1, 2)], 35);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(find.text('Recitation summary'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Recitation summary'));
        await tester.pumpAndSettle();
        expect(find.text('1 AI missed'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('CONTINUE READING'));
        await tester.pumpAndSettle();
        expect(find.text('Recitation summary'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        fresh.resumed.complete();
      },
    );
  }
  for (final mushaf in [true, false]) {
    testWidgets('Live recitation keeps a long ayah visible in Mushaf=$mushaf', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(340, 430);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final verses = docs.sublist(286, 291).map(Passage.new).toList();
      final verse = verses[2];
      final words = spokenWords(verse.text(2));
      Future<double> show(int index, bool retry) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RecitationPage(
                verses: verses,
                verse: verse,
                word: index,
                retry: retry,
                mushaf: mushaf,
                font: 'QPCHafs',
                size: 34,
                translation: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final page = tester.widget<SingleChildScrollView>(
          find.byKey(const ValueKey('live-page')),
        );
        final paragraph = tester
            .renderObjectList<RenderParagraph>(find.byType(RichText))
            .firstWhere((p) => p.text.toPlainText().contains(words[25]));
        final span = (paragraph.text as TextSpan).children!.single as TextSpan;
        final highlighted = span.children!
            .where((s) => s.style?.backgroundColor != null)
            .toList();
        expect(highlighted[1].toPlainText(), words[index]);
        final start = span.children!
            .takeWhile((s) => s != highlighted[1])
            .fold<int>(
              0,
              (n, s) => n + s.toPlainText(includeSemanticsLabels: false).length,
            );
        final rect = paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + words[index].length,
              ),
            )
            .first
            .toRect();
        expect(
          paragraph.localToGlobal(rect.center).dy,
          inInclusiveRange(0, 430),
        );
        return page.controller!.offset;
      }

      final initial = await show(0, false);
      final moved = await show(40, false);
      expect(moved, greaterThan(initial));
      expect(await show(40, true), closeTo(moved, 1));
    });
  }
  for (final pause in [false, true]) {
    testWidgets(
      'Auto recitation repeats a missed word and respects pause=$pause',
      (tester) async {
        SharedPreferences.setMockInitialValues({'mentor.continuous': false});
        final prefs = await SharedPreferences.getInstance();
        const channel = MethodChannel('prime/voice');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'capturePhones') return Uint8List(32000);
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final missed = SoundReport(
          List.generate(
            4,
            (i) => WordGrade()
              ..count = 4
              ..agree = i == 1 ? 3 : 4,
          ),
        );
        final corrected = SoundReport([
          WordGrade()
            ..count = 4
            ..agree = 4,
        ]);
        final session = _PracticeSession([missed, corrected]);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Coach(
              Passage(docs.first),
              0,
              prefs,
              session: session,
              corpus: Corpus(_Database(docs), Int8List(0)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Recite'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Repeat the gold word on its own'), findsOneWidget);
        expect(session.prompts, [(1, 0, null)]);
        if (pause) await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        await tester.pump();
        if (pause) {
          expect(session.prompts, [(1, 0, null)]);
          expect(prefs.getInt('mentor.retry'), 1);
        } else {
          expect(session.prompts, [(1, 0, null), (1, 0, 1), (2, 0, null)]);
          expect(prefs.getInt('mentor.retry'), isNull);
          expect(find.textContaining('Hafs   ·   1:2'), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      },
    );
  }
  testWidgets(
    'Continuous practice crosses phrases and ayahs, stops for correction and resumes',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'mentor.guidedCorrections': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final session = _FlowSession();
      const channel = MethodChannel('prime/voice');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'capturePhones') return Uint8List(32000);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MaterialApp(
          home: Coach(
            Passage(docs[288]),
            0,
            prefs,
            corpus: Corpus(_Database(docs), Int8List(0)),
            session: session,
            reader: (verse, word, retry, continuous) =>
                Text('${verse.id} $word $retry'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recite'));
      await tester.pump();
      expect(session.guided, [true]);
      await session.emit((289, 8), false, false);
      await tester.pump(const Duration(seconds: 31));
      expect(find.text('289 8 false'), findsOneWidget);
      await session.emit((290, 0), false, false);
      await tester.pump();
      expect(find.text('290 0 false'), findsOneWidget);
      expect(session.starts, [(289, 0)]);
      await session.emit((290, 1), true, false);
      session.stop.complete();
      await tester.pump();
      expect(find.text('290 1 true'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(session.prompts, [(290, 0, 1)]);
      expect(session.starts, [(289, 0), (290, 2)]);
      await tester.tap(find.text('Pause'));
      session.resumed.complete();
      await tester.pumpAndSettle();
    },
  );
  for (final mode in [true, false]) {
    testWidgets(
      'Toolbar listening continues through red and changes chapters in Mushaf=$mode',
      (tester) async {
        tester.view.physicalSize = const Size(350, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({'q.mushaf': mode, 'q.last': 1});
        final prefs = await SharedPreferences.getInstance();
        final session = _FlowSession();
        const channel = MethodChannel('prime/voice');
        final messenger = tester.binding.defaultBinaryMessenger;
        int volume = 0;
        final calls = <String>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'micLevel') return volume;
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final corpus = Corpus(_Database(docs), Int8List(0));
        int? destination;
        await tester.pumpWidget(
          MaterialApp(
            home: QuranLibrary(
              corpus,
              0,
              (s, l) async {},
              () {},
              prefs,
              makeSession: () => session,
              onRecite: (id, _) async {
                destination = id;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('CONTINUE READING'));
        await tester.pumpAndSettle();
        expect(session.prepared, 0);
        final toggle = find.byKey(const ValueKey('listen-along'));
        expect(
          find.descendant(of: find.byType(AppBar), matching: toggle),
          findsOneWidget,
        );
        expect(find.byTooltip('Listen as I recite'), findsOneWidget);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(session.guided, [false]);
        expect(session.prepared, 1);
        expect(find.byTooltip('Stop listening'), findsOneWidget);
        expect(
          tester.widget<RecitationPage>(find.byType(RecitationPage)).mushaf,
          mode,
        );
        expect(find.text('Next chapter'), findsOneWidget);
        final corrections = find.text('Show corrections');
        expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
        expect(find.text(MatchBand.values.first.label), findsNothing);
        await tester.tap(corrections);
        await tester.pumpAndSettle();
        for (final band in MatchBand.values) {
          expect(find.text(band.label), findsOneWidget);
        }
        calls.clear();
        volume = 4500;
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('Mic on · Hearing you'), findsOneWidget);
        volume = 0;
        expect(session.starts, [(1, 0)]);
        session.scores.addAll({(1, 0): 96, (1, 1): 95, (1, 2): 30});
        await session.emit((1, 2), false, false);
        await tester.pumpAndSettle();
        session.scores[(1, 3)] = 7;
        await session.emit((1, 3), false, false);
        await tester.pumpAndSettle();
        await session.emit((2, 0), false, false);
        await tester.pumpAndSettle();
        final page = tester.widget<RecitationPage>(find.byType(RecitationPage));
        expect(page.verse.id, 2);
        expect(page.scores[(1, 3)], 7);
        await tester.tap(corrections);
        await tester.pumpAndSettle();
        expect(
          tester.widget<RecitationPage>(find.byType(RecitationPage)).scores,
          isEmpty,
        );
        expect(find.text(MatchBand.values.first.label), findsNothing);
        expect(session.starts, [(1, 0)]);
        expect(calls, isNot(contains('stop')));
        expect(calls, isNot(contains('sayWord')));
        expect(find.byTooltip('Stop listening'), findsOneWidget);
        final stale = session.emit;
        await tester.tap(find.byKey(const ValueKey('next-chapter')));
        await tester.pumpAndSettle();
        expect(session.starts, [(1, 0), (8, 0)]);
        expect(session.guided, [false, false]);
        await stale((1, 0), false, false);
        session.stop.complete();
        await tester.pumpAndSettle();
        expect(
          tester.widget<RecitationPage>(find.byType(RecitationPage)).verse.id,
          8,
        );
        expect(find.byTooltip('Stop listening'), findsOneWidget);
        expect(find.text('Previous chapter'), findsOneWidget);
        if (mode) {
          session.resumed.completeError(
            PlatformException(code: 'capturePhones'),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('Listening stopped'), findsOneWidget);
        } else {
          await tester.tap(toggle);
          session.resumed.complete();
          await tester.pumpAndSettle();
        }
        expect(find.byTooltip('Listen as I recite'), findsOneWidget);
        expect(find.text('All words · 5'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        if (!mode) {
          await tester.tap(find.byIcon(Icons.more_horiz).first);
          await tester.pumpAndSettle();
          final link = find.text('Tajweed & pronunciation').first;
          await tester.ensureVisible(link);
          await tester.pumpAndSettle();
          await tester.tap(link);
          await tester.pumpAndSettle();
          expect(destination, 8);
        }
      },
    );
  }
  testWidgets(
    'Reader navigation opens shared Recitation check on the requested ayah',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final daily = GlobalKey<State<Daily>>();
      final session = _PracticeSession([]);
      await tester.pumpWidget(
        MaterialApp(
          home: Daily(
            key: daily,
            study: const SizedBox(),
            lang: 0,
            corpus: Corpus(_Database(docs), Int8List(0)),
            speak: (_, _) async {},
            stop: () {},
            quran: () {},
            hadith: () {},
            onLanguage: null,
            recording: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final route = Daily.recitation(daily, prefs, 262, session);
      await tester.pumpAndSettle();
      expect(find.text('Recitation check'), findsOneWidget);
      expect(find.text('Transcript'), findsOneWidget);
      final coach = tester.widget<Coach>(find.byType(Coach));
      expect(coach.verse.id, 262);
      expect(coach.session, same(session));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await route;
      session.dispose();
    },
  );
  testWidgets('One native model serves consecutive ayahs until exit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const channel = MethodChannel('prime/voice');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'inferPhones') return Float32List(32 * 43);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final session = PhoneSession();
    await session.open('verified-model');
    for (final n in [1, 2, 3, 2]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Coach(
            Passage(docs[n - 1]),
            0,
            prefs,
            key: ValueKey(n),
            session: session,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Hafs   ·   1:$n'), findsOneWidget);
      expect(find.text('Preparing offline model…'), findsNothing);
      expect(calls, ['openPhones', 'inferPhones']);
    }
    await tester.pumpWidget(const SizedBox());
    session.dispose();
    await tester.pump();
    expect(calls, ['openPhones', 'inferPhones', 'closePhones']);
  });
  test('Al-Mukhtasar covers every verse', () async {
    final book = jsonDecode(
      utf8.decode(
        gzip.decode(
          Uint8List.sublistView(await rootBundle.load('assets/mukhtasar.gz')),
        ),
      ),
    ) as List;
    expect(book.length, docs.length);
    expect(book.every((e) => e is String && e.isNotEmpty), isTrue);
  });
  for (int lang = 0; lang < 3; lang++) {
    testWidgets('Studio recitation and focus $lang', (tester) async {
      tester.view.physicalSize = const Size(350, 770);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'ramadan.mode': 2});
      const channel = MethodChannel('prime/voice');
      final messenger = tester.binding.defaultBinaryMessenger;
      var heard = 'بسم الله الرحيم';
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'permission') return true;
        expect(call.arguments['lang'], 'ar');
        return heard;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        MaterialApp(
          home: Daily(
            study: const SizedBox(),
            lang: lang,
            corpus: Corpus(_Database(docs), Int8List(0)),
            speak: (_, _) async {},
            stop: () {},
            quran: () {},
            hadith: () {},
            onLanguage: null,
            recording: false,
            voicePath: () => 'test',
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String name) async {
        final item = find.text(name).first;
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap(['Learn', 'പഠനം', 'تعلّم'][lang]);
      await tap(['Study studio', 'പഠന സ്റ്റുഡിയോ', 'استوديو الدراسة'][lang]);
      await tap(learningPaths[1][lang]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('mentor.track'), 1);
      // The native model loader runs outside the widget test clock. Switch
      // modes while its indeterminate progress indicator is still animating.
      final entry = find.text(
        ['Recitation check', 'പാരായണ പരിശീലനം', 'مراجعة التلاوة'][lang],
      );
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      final practiceList = tester.widget<ListView>(
        find
            .descendant(of: find.byType(Coach), matching: find.byType(ListView))
            .first,
      );
      final scroll = practiceList.controller!;
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      expect(find.text('Quran Muaalem · AI'), findsOneWidget);
      scroll.jumpTo(0);
      await tester.pump();
      final session = tester.widget<Coach>(find.byType(Coach)).session;
      for (final icon in [Icons.chevron_right, Icons.chevron_left]) {
        await tester.tap(find.byIcon(icon).first);
        await tester.pump();
        await tester.pump();
        final coach = tester.widget<Coach>(find.byType(Coach));
        expect(coach.session, same(session));
        expect(coach.verse.id, icon == Icons.chevron_right ? 2 : 1);
      }
      await tester.tap(find.text(['Transcript', 'വാക്കുകൾ', 'النص'][lang]));
      await tester.pumpAndSettle();
      final recite = ['Recite', 'ഓതുക', 'اتل'][lang];
      await tap(recite);
      expect(prefs.getInt('mentor.retry'), 1);
      expect(find.textContaining('3 / 4'), findsOneWidget);
      heard = 'بسم الله الرحمن الرحيم';
      await tap(recite);
      expect(prefs.getInt('mentor.retry'), isNull);
      expect(find.textContaining('4 / 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  test(
    'All ayat, page boundaries, offline glosses and recitation names align',
    () async {
      final words = jsonDecode(
        utf8.decode(
          gzip.decode(
            Uint8List.sublistView(await rootBundle.load('assets/glosses.gz')),
          ),
        ),
      ) as List;
      expect(docs.length, 6236);
      expect(words.length, docs.length);
      expect(pageStarts.length, 605);
      expect(juzStarts.length, 31);
      for (final row in docs) {
        final v = Passage(row);
        expect(reference(v.id), '${v.chapter}:${v.number}');
        final tokens = arabicWords(v);
        expect(tokens.join(' '), v.text(2));
        expect(tokens.length, (words[v.id - 1] as List).length);
        expect(pageOf(v.id), inInclusiveRange(1, 604));
      }
      expect(mp3(1), '001001.mp3');
      expect(mp3(6236), '114006.mp3');
      expect(pageOf(6236), 604);
      expect(dailyGoal(0, DateTime(2026, 2, 1), DateTime(2026, 1, 3)), 208);
    },
  );
  test(
    'Openings, chapter glyphs and page symbols preserve Quran structure',
    () {
      var decorated = 0;
      for (final record in docs) {
        final v = Passage(record);
        final (intro, body) = splitOpening(v);
        expect([intro, body].where((s) => s.isNotEmpty).join(' '), v.text(2));
        expect(intro.isNotEmpty, v.number == 1 && v.chapter != 9);
        if (intro == opening) decorated++;
      }
      expect(decorated, 111);
      expect(headingCode(102, 'SurahNameV2'), 0xe102);
      expect(eastern(286), '٢٨٦');
      expect(quarterStarts.length, 240);
      expect(sajdaVerses.length, 15);
    },
  );
  test('Avoid placeholder glyphs on complete words', () {
    expect(readingFont('QPCHafs', 'أُو۟لَٰٓئِكَ'), 'Madina');
    expect(readingFont('KFGQPCNastaleeq', 'كَانُوا۟'), 'Madina');
    expect(readingFont('QPCHafs', 'ٱلْحَمْدُ'), 'QPCHafs');
    expect(readingFont('IndoPak', 'لَهُۥ'), 'AmiriQuran');
  });
  test('Madina preserves the two uncommon combining marks', () {
    for (final font in ['Madina', 'OldMadina']) {
      expect(
        docs
            .where((v) => readingFont(font, v['ar'] as String) == 'AmiriQuran')
            .length,
        2,
      );
    }
  });
  testWidgets('Khatam continues from completed pages and marks a surah', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'q.pages': 1});
    final prefs = await SharedPreferences.getInstance();
    expect(khatamRead(prefs), 7);
    await prefs.setInt('q.pages', 604);
    expect(khatamRead(prefs), 6236);
    await prefs.remove('q.pages');
    await tester.pumpWidget(
      MaterialApp(
        home: QuranLibrary(
          Corpus(_Database(docs), Int8List(0)),
          0,
          (s, l) async {},
          () {},
          prefs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('208 ayahs per day'), findsOneWidget);
    final range = find.text('1:1 → 2:201');
    await tester.ensureVisible(range);
    await tester.tap(range);
    await tester.pumpAndSettle();
    final text = tester.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains(docs[1]['ar'] as String),
      ),
    );
    final second = text.text
        .toPlainText(includeSemanticsLabels: false)
        .indexOf(docs[1]['ar'] as String);
    final box = text
        .getBoxesForSelection(
          TextSelection(baseOffset: second, extentOffset: second + 8),
        )
        .first;
    await tester.tapAt(text.localToGlobal(box.toRect().center));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark through 1:2 read'));
    await tester.pumpAndSettle();
    expect(khatamRead(prefs), 2);
    final mark = find.text('Mark through 1:7 read');
    await tester.ensureVisible(mark);
    await tester.pumpAndSettle();
    await tester.tap(mark);
    await tester.pumpAndSettle();
    expect(prefs.getInt('q.ayahs'), 7);
    expect(find.text('2:1 → 2:201'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mushaf updates verse markers in place when appearance changes', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    SharedPreferences.setMockInitialValues({'q.mushaf': true, 'q.last': 262});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        theme: primeTheme(Brightness.light),
        darkTheme: primeTheme(Brightness.dark),
        home: QuranLibrary(
          Corpus(_Database(docs), Int8List(0)),
          0,
          (_, _) async {},
          () {},
          prefs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUE READING'));
    await tester.pumpAndSettle();
    final passage = find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.textSpan?.toPlainText().contains(docs[261]['ar'] as String) == true,
    );
    final top = tester.getTopLeft(passage).dy;
    for (final mode in [Brightness.light, Brightness.dark, Brightness.light]) {
      tester.platformDispatcher.platformBrightnessTestValue = mode;
      await tester.pumpAndSettle();
      final colors = primeTheme(mode).colorScheme;
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        colors.readingSurface,
      );
      final markers = <Color?>[];
      tester.widget<Text>(passage).textSpan!.visitChildren((span) {
        if (span is TextSpan && span.semanticsLabel?.contains('آية') == true) {
          markers.add(span.style?.color);
        }
        return true;
      });
      expect(markers, isNotEmpty);
      expect(markers, everyElement(colors.brass));
      expect(tester.getTopLeft(passage).dy, closeTo(top, 1));
    }
  });

  for (final mode in [false, true]) {
    testWidgets('Font and auto-scroll in Mushaf mode $mode', (tester) async {
      tester.view.physicalSize = const Size(360, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'q.mushaf': mode, 'q.last': 262});
      final prefs = await SharedPreferences.getInstance();
      final corpus = Corpus(_Database(docs), Int8List(0));
      await tester.pumpWidget(
        MaterialApp(
          home: QuranLibrary(corpus, 0, (s, l) async {}, () {}, prefs),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONTINUE READING'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.text_fields_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Noto Naskh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Noto Naskh'));
      await tester.pumpAndSettle();
      expect(prefs.getString('q.font'), 'NotoNaskh');
      Navigator.of(tester.element(find.text('Noto Naskh'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Auto-scroll'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final text = find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.textSpan?.toPlainText().contains(docs[261]['ar'] as String) ==
                true,
      );
      if (mode) {
        final paragraph = tester.widget<Text>(text).textSpan!.toPlainText();
        expect(paragraph, contains(docs[8]['ar']));
        expect(paragraph, contains(docs[292]['ar']));
        expect(paragraph, isNot(contains('\n')));
      }
      final top = tester.getTopLeft(text.first).dy;
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(tester.getTopLeft(text.first).dy, lessThan(top - 10));
      await tester.tap(find.byTooltip('Pause scrolling'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Pause scrolling'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  for (final l in [0, 1, 2]) {
    testWidgets('Library, reader and bookmark language $l', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final corpus = Corpus(_Database(docs), Int8List(0));
      await tester.pumpWidget(
        MaterialApp(
          home: QuranLibrary(corpus, l, (s, l) async {}, () {}, prefs),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').first);
      await tester.pumpAndSettle();
      expect(find.text('1:1'), findsWidgets);
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded).first);
      await tester.pumpAndSettle();
      expect(prefs.getStringList('q.bookmarks'), ['1']);
      await tester.tap(find.byIcon(Icons.school_outlined).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.visibility_outlined).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(['Recalled', 'ഓർമ്മയുണ്ട്', 'تذكرت'][l]));
      await tester.pumpAndSettle();
      expect(prefs.getStringList('q.review'), ['1']);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.auto_stories_outlined));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.bookmark_border_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
