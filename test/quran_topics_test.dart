import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:muslim_prime/ads.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/arabic_font.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/quran_topics.dart';
import 'package:muslim_prime/recitation.dart';
import 'package:muslim_prime/topic_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Player extends Fake implements AudioPlayer {
  final positions = StreamController<int?>();
  final errors = StreamController<PlayerException>();
  final done = Completer<void>();
  final sources = <Uri>[];
  bool started = false;
  bool disposed = false;

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    sources.addAll(audioSources.cast<UriAudioSource>().map((s) => s.uri));
    return const Duration(seconds: 3);
  }

  @override
  Stream<int?> get currentIndexStream => positions.stream;

  @override
  Stream<PlayerException> get errorStream => errors.stream;

  @override
  Future<void> play() {
    started = true;
    return done.future;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    if (!done.isCompleted) done.complete();
    await positions.close();
    await errors.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<TopicGroup> groups;
  late Map<String, QuranTopic> topics;
  late Map<int, Passage> verses;
  final editions = <AppLanguage, TopicEdition>{};

  setUpAll(() async {
    groups = await loadTopics();
    topics = {
      for (final group in groups)
        for (final t in group.topics) t.key: t,
    };
    for (final language in AppLanguage.values) {
      editions[language] = await TopicEdition.load(language);
    }
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('topics-test');
    final file = await File('${dir.path}/study.db')
        .writeAsBytes(gzip.decode(File('assets/study.gz').readAsBytesSync()));
    final db = await databaseFactoryFfi.openDatabase(
      file.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    final rows = await db.query('docs', where: 's > 0');
    verses = {for (final row in rows) row['id'] as int: Passage(row)};
    await db.close();
    await dir.delete(recursive: true);
  });

  test('All reference pages, whole surahs and highlights resolve to the local Quran', () {
    expect(groups, hasLength(11));
    expect(groups.first.topics, hasLength(10));
    expect(topics, hasLength(238));
    expect(topics['allah']!.count, 908);
    expect(topics['patience']!.count, 57);
    expect(topics['patience']!.verses.first.id, 52);
    expect(topics['patience']!.verses.first.words, {1});
    expect(
      topics['before-sleep']!.verses.map((v) => reference(v.id)),
      containsAll(['2:255', '67:30', '64:18']),
    );
    expect(
      topics['friday']!.verses.map((v) => reference(v.id)),
      containsAll(['18:1', '18:110', '88:26']),
    );
    var count = 0, marked = 0;
    for (final topic in topics.values) {
      expect(topic.verses, isNotEmpty);
      expect(topic.verses.map((v) => v.id).toSet(), hasLength(topic.count));
      for (final link in topic.verses) {
        count++;
        final passage = verses[link.id]!;
        expect(reference(link.id), '${passage.chapter}:${passage.number}');
        if (link.words.isNotEmpty) {
          marked++;
          final words = passage.text(2).split(RegExp(r'\s+'));
          for (final i in link.words) {
            expect(words[i], matches(RegExp('[ء-يٱ]')));
          }
        }
      }
    }
    expect(count, 12722);
    expect(marked, 4917);
  });

  test('All localized titles are searchable and each edition covers the full Quran', () {
    for (final language in AppLanguage.values) {
      for (final group in groups) {
        expect(group.title(language), isNotEmpty);
        for (final topic in group.topics) {
          final title = topic.title(language);
          expect(title, isNotEmpty);
          expect(QuranTopic.filter(title)(topic), isTrue, reason: title);
        }
      }
      final edition = editions[language]!;
      expect(edition.version, isNotEmpty);
      for (final v in verses.values) {
        final meaning = switch (language.content) {
          ContentLanguage.ar => v.note(2),
          ContentLanguage.en ||
          ContentLanguage.ml => v.text(language.contentIndex),
          null => edition.meaning(v.id)!.text,
        };
        expect(meaning.trim(), isNotEmpty, reason: '${language.code} ${v.id}');
      }
    }
    for (final q in [
      'PATIENCE',
      'الصابرين',
      'وَٱصْبِرُوا۟',
      '  الصَّبْر  ',
      'sabr',
      'സഹനം',
      'صبر',
      'பொறுமை',
      'धैर्य',
      'సహనం',
      'sabar',
    ]) {
      expect(QuranTopic.filter(q)(topics['patience']!), isTrue, reason: q);
    }
    expect(QuranTopic.filter('namaz')(topics['prayer']!), isTrue);
    expect(QuranTopic.filter('allah trust')(topics['trust-in-allah']!), isTrue);
    expect(QuranTopic.filter('musa')(topics['prophet-moses']!), isTrue);
  });

  testWidgets(
    'Today opens a searchable, grouped index with clear and empty states',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      final link = find.text('Quran Topics');
      await tester.scrollUntilVisible(
        link,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(AdSlot), findsNothing);
      expect(find.text('Before sleeping'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zz-no-result');
      await tester.pumpAndSettle();
      expect(find.text('No topics found'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Faith'));
      await tester.pumpAndSettle();
      expect(find.text('Before sleeping'), findsNothing);
      expect(find.text('Allah'), findsOneWidget);
    },
  );

  Future<void> openPatience(
    WidgetTester tester,
    AppLanguage language, {
    AudioPlayer Function() createPlayer = AudioPlayer.new,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        locale: language.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: QuranTopics(
            language: language,
            readVerse: (id) async => verses[id]!,
            voice: 1,
            createPlayer: createPlayer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = topics['patience']!.title(language);
    await tester.enterText(find.byType(TextField), title);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Card), matching: find.text(title)),
    );
    await tester.pump();
    // The bundled translations for five languages decode in an isolate.
    if (language.content == null) {
      for (
        var i = 0;
        i < 100 && find.byType(ArabicPassage).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    await tester.pumpAndSettle();
  }

  for (final language in AppLanguage.values) {
    testWidgets(
      'Localized search, verse, meaning and back navigation in ${language.code}',
      (tester) async {
        await openPatience(tester, language);
        expect(find.text(language.strings.topicsListenAll), findsOneWidget);
        expect(
          find.byTooltip('${language.strings.quranPlay} 2:45'),
          findsOneWidget,
        );
        final arabic = tester.widget<ArabicPassage>(
          find.byType(ArabicPassage).first,
        );
        expect(arabic.text, verses[52]!.text(2));
        expect(arabic.highlights, {1});
        final extra = editions[language]!.meaning(52);
        if (language == AppLanguage.arabic) {
          expect(find.text(verses[52]!.note(2)), findsOneWidget);
          expect(find.text('57 آية'), findsOneWidget);
        } else {
          final meaning =
              extra?.text ?? verses[52]!.text(language.contentIndex);
          expect(find.text(meaning), findsOneWidget);
          if (extra != null) {
            expect(find.text(verses[52]!.text(0)), findsNothing);
          }
          if (language == AppLanguage.urdu) {
            expect(
              tester.widget<EditableText>(find.text(meaning)).textDirection,
              TextDirection.rtl,
            );
            expect(find.text(language.strings.topicsFootnotes), findsWidgets);
          }
        }
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          topics['patience']!.title(language),
        );
      },
    );
  }

  testWidgets('Recitation queues use the chosen voice and stop when leaving', (
    tester,
  ) async {
    final players = <_Player>[];
    await openPatience(
      tester,
      AppLanguage.english,
      createPlayer: () {
        final player = _Player();
        players.add(player);
        return player;
      },
    );
    await tester.tap(find.byTooltip('Play 2:45'));
    await tester.pump();
    for (var i = 0; i < 100 && !players.single.started; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(players.single.started, isTrue);
    expect(players.single.sources, [recording(1, 52)]);
    await tester.tap(find.byIcon(Icons.stop_circle_outlined));
    await tester.pumpAndSettle();
    expect(players.single.disposed, isTrue);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(reciters.keys.first).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listen to all'));
    await tester.pumpAndSettle();
    expect(
      players.last.sources,
      topics['patience']!.verses.map((v) => recording(0, v.id)),
    );
    players.last.positions.add(1);
    await tester.pumpAndSettle();
    expect(find.text('Patience · 2:153'), findsOneWidget);
    players.last.errors.add(PlayerException(0, 'Offline', 1));
    await tester.pumpAndSettle();
    expect(players.last.disposed, isTrue);
    expect(find.textContaining('Audio unavailable'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Play 2:153'));
    await tester.pumpAndSettle();
    expect(players.last.sources, [recording(0, 160)]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(players.last.disposed, isTrue);
  });
}
