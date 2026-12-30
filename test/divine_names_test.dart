import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/arabic_font.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/divine_names.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/name_catalog.dart';
import 'package:muslim_prime/recitation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<DivineName> names;
  late Map<int, Passage> verses;
  // Do not reuse a cached asset Future across widget tests' fake clocks.
  setUp(() => rootBundle.evict('assets/stickers/packs.json'));
  setUpAll(() async {
    names = await loadNames();
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('names-test');
    final file = await File('${dir.path}/study.db')
        .writeAsBytes(gzip.decode(File('assets/study.gz').readAsBytesSync()));
    final db = await databaseFactoryFfi.openDatabase(
      file.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    final rows = await db.query(
      'docs',
      where: 's > 0',
      columns: ['id', 's', 'a', 'ar', 'en', 'ml'],
    );
    verses = {for (final row in rows) row['id'] as int: Passage(row)};
    await db.close();
    await dir.delete(recursive: true);
  });

  test(
    '99 unique names, offline recordings and matching sticker labels',
    () async {
      expect(names, hasLength(99));
      expect(names.map((n) => n.arabic).toSet(), hasLength(99));
      expect(names.where((n) => !n.related), hasLength(72));
      expect(names.first.latin, 'Allah');
      expect(names[66].latin, 'Al-Wahid');
      expect(names[67].latin, 'As-Samad');
      expect(names.last.latin, 'As-Sabur');
      final manifest = jsonDecode(
        await rootBundle.loadString('assets/stickers/packs.json', cache: false),
      ) as List;
      expect(
        manifest
            .where((p) => p['id'].startsWith('mp_names_'))
            .expand((p) => List<String>.from(p['labels'])),
        names.map((n) => n.arabic),
      );
      for (final name in names) {
        expect(name.meanings, everyElement(isNotEmpty));
        final bytes = await rootBundle.load(name.audio);
        expect(bytes.lengthInBytes, greaterThan(1024));
        expect(bytes.getUint8(0) == 0xff || bytes.getUint8(0) == 0x49, isTrue);
      }
    },
  );

  test(
    'All verse links and highlights resolve against unchanged study text',
    () {
      for (final name in names) {
        expect(name.verses, isNotEmpty);
        expect(
          name.verses.map((v) => v.id).toSet(),
          hasLength(name.verses.length),
        );
        for (final link in name.verses) {
          final passage = verses[link.id]!;
          expect(reference(link.id), '${passage.chapter}:${passage.number}');
          final arabic = passage.text(2);
          final spans = highlightedReadingSpans('QPCHafs', arabic, link.words);
          expect(spans.map((s) => s.text).join(), arabic);
          final marked = spans.where((s) => s.style?.backgroundColor != null);
          expect(marked, isNotEmpty);
          expect(marked, hasLength(link.words.length));
          if (name.number == 1) {
            expect(
              marked.every((s) => normalized(s.text!).contains('لله')),
              isTrue,
            );
          }
        }
      }
      expect(names[1].verses.first.words, {11});
      expect(names[1].verses.first.id, 5148);
      expect(names[1].verses.singleWhere((v) => v.id == 2915).words, {4, 7});
      expect(names[36].verses.singleWhere((v) => v.id == 527).words, {38});
      expect(names[83].verses.single.words, {2, 3});
      expect(names[84].verses.first.words, {3, 4, 5});
      expect(names[20].related, isTrue);
      expect(names[20].verses.first.words, {12});
      expect(names[21].verses.first.words, {13});
    },
  );

  test('Search accepts Arabic with or without marks, numerals, meanings and transliteration', () {
    for (final key in [
      'الرَّحْمَنُ',
      'الرحمن',
      '٢',
      '۲',
      'Ar Rahmaan',
      'Raḥmān',
      'Compassionate',
    ]) {
      expect(names[1].matches(key), isTrue, reason: key);
    }
    expect(names.where((n) => n.matches('99')).single.latin, 'As-Sabur');
    expect(names[62].matches('Ever-Living'), isTrue);
    expect(names[11].matches('സ്രഷ്ടാവ്'), isTrue);
  });

  testWidgets(
    'Today opens the library and the WhatsApp shortcut filters packs',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      final link = find.text('99 Names of Allah');
      await tester.scrollUntilVisible(
        link,
        260,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('Allah'), findsOneWidget);
      await tester.tap(find.text('WhatsApp stickers'));
      await tester.pumpAndSettle();
      expect(find.text('Everyday faith'), findsNothing);
      expect(find.text('99 Names of Allah · 1–25'), findsOneWidget);
    },
  );

  for (final language in [
    AppLanguage.english,
    AppLanguage.arabic,
    AppLanguage.malayalam,
  ]) {
    testWidgets(
      'Details, highlighted verses, navigation and pack import in ${language.code}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 720);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        const channel = MethodChannel('prime/stickers');
        final messenger = tester.binding.defaultBinaryMessenger;
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await tester.pumpWidget(
          MaterialApp(
            locale: language.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: NamesLibrary(
                language: language,
                readVerse: (id) async => verses[id]!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final strings = language.strings;
        Future<void> tap(Finder item) async {
          await tester.ensureVisible(item);
          await tester.pumpAndSettle();
          await tester.tap(item);
          await tester.pumpAndSettle();
        }

        await tester.enterText(find.byType(TextField), '٢');
        await tester.pumpAndSettle();
        await tap(find.text('Ar-Rahman'));
        expect(find.text(strings.namesListen), findsOneWidget);
        expect(find.byTooltip('${strings.quranPlay} 59:22'), findsOneWidget);
        final arabic = tester.widget<ArabicPassage>(
          find.byType(ArabicPassage).first,
        );
        expect(arabic.text, verses[5148]!.text(2));
        expect(arabic.highlights, {11});
        await tap(find.byTooltip(strings.coachNext));
        expect(find.text('Ar-Rahim'), findsOneWidget);
        expect(
          tester
              .widget<ArabicPassage>(find.byType(ArabicPassage).first)
              .highlights,
          {12},
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '99');
        await tester.pumpAndSettle();
        await tap(find.text('As-Sabur'));
        expect(find.text(strings.namesRelatedHint), findsOneWidget);
        await tap(find.text(strings.namesStickerPack));
        expect(
          tester.widget<Image>(find.byType(Image).first).semanticLabel,
          names.last.arabic,
        );
        await tap(find.text(strings.stickersAdd));
        expect(calls.single.method, 'add');
        expect(calls.single.arguments, 'mp_names_4');
        expect(find.text(strings.stickersAdded), findsOneWidget);
      },
    );
  }
}
