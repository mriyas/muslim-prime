import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/history.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Database db;
  late List<ReadingBlock> zamzam;
  setUpAll(() async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('history-test');
    final file = File('${dir.path}/study.db');
    await file.writeAsBytes(
      gzip.decode(
        Uint8List.sublistView(await rootBundle.load('assets/study.gz')),
      ),
    );
    db = await databaseFactoryFfi.openDatabase(
      file.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    zamzam = await historyStories
        .firstWhere((s) => s.title.contains('Zamzam'))
        .readSources(db);
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
  });
  test(
    'Every English history reading resolves to two substantial pages',
    () async {
      expect(
        historyStories.map((s) => s.opening).toSet(),
        hasLength(historyStories.length),
      );
      expect(
        historyStories.map((s) => s.id).toSet(),
        hasLength(historyStories.length),
      );
      expect(
        historyStories.map((s) => s.title).toSet(),
        hasLength(historyStories.length),
      );
      expect(historyChapters, hasLength(24));
      expect(historyStories, hasLength(320));
      final seen = <String>{};
      for (final story in historyStories) {
        expect(
          '${story.first} ${story.second}'.split(RegExp(r'\s+')).length,
          greaterThanOrEqualTo(200),
          reason: story.title,
        );
        final sources = await story.readSources(db);
        expect(sources, isNotEmpty, reason: story.title);
        for (final b in sources) {
          expect(b.label, isNotEmpty, reason: story.title);
          expect(b.text, isNotEmpty, reason: story.title);
        }
        for (final (text, minWords) in [
          (story.first, 80),
          (story.second, 80),
          (story.lesson, 25),
          (story.action, 12),
        ]) {
          expect(seen.add(text), isTrue, reason: story.title);
          expect(
            text.trim().split(RegExp(r'\s+')).length,
            greaterThanOrEqualTo(minWords),
            reason: story.title,
          );
        }
      }
    },
  );
  testWidgets('Search, turn pages, return and resume on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(340, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HistoryLibrary((story) async => zamzam, prefs)),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Zamzam');
    await tester.pumpAndSettle();
    Future<void> open(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await open(find.text('Hajar’s search for water and the spring of Zamzam'));
    final story = historyStories.firstWhere((s) => s.title.contains('Zamzam'));
    expect(find.text(story.first), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 2'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await open(find.text('Continue reading'));
    expect(find.text('Page 2 of 2'), findsOneWidget);
    expect(find.text(story.second), findsOneWidget);
    expect(find.text(zamzam.first.label), findsNothing);
    final notes = find.text('Source notes');
    await tester.scrollUntilVisible(
      notes,
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await open(notes);
    expect(find.text(zamzam.first.label), findsOneWidget);
    await open(find.text('Lesson'));
    expect(find.text('Lesson for the Ummah'), findsOneWidget);
    expect(find.text(story.lesson), findsOneWidget);
    expect(find.text('One step today'), findsOneWidget);
    expect(find.text(story.action), findsOneWidget);
    await open(find.text('Done'));
    await open(find.text('Continue reading'));
    expect(find.text(story.lesson), findsOneWidget);
    await open(find.byTooltip('Previous page'));
    expect(find.text('Page 2 of 2'), findsOneWidget);
    await open(find.text('Lesson'));
    await open(find.text('Next story'));
    expect(
      find.text(historyStories[historyStories.indexOf(story) + 1].title),
      findsOneWidget,
    );
    expect(find.text('Page 1 of 2'), findsOneWidget);
  });
}
