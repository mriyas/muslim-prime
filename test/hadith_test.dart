import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/arabic_font.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/hadith.dart';
import 'package:muslim_prime/hadith_catalog.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/reader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Arabic punctuation keeps the source text and uses a prose glyph', () {
    const sample = 'قال، ثم قال';
    final spans = readingSpans('QPCHafs', sample);
    expect(spans.map((s) => s.text).join(), sample);
    expect(
      spans.singleWhere((s) => s.text == '،').style?.fontFamily,
      'NotoNaskh',
    );
  });

  const editions = {
    'ar': (3582, 3582),
    'en': (2328, 2328),
    'ml': (920, 854),
    'hi': (2314, 1325),
    'te': (854, 854),
    'ta': (737, 737),
    'ur': (2220, 2215),
    'id': (2260, 2254),
  };

  for (final language in AppLanguage.values) {
    group(language.code, () {
      late HadithCatalog catalog;
      final strings = language.strings;
      setUpAll(() async => catalog = await HadithCatalog.load(language));

      test('full topic tree, editions and source integrity', () {
        final ids = catalog.reports.keys.toSet();
        expect(ids.length, 3582);
        expect(catalog.topics.length, 493);
        expect(catalog.roots.length, 7);
        expect(catalog.popular.length, 16);
        final slugs = catalog.topics.values
            .map((t) => t.slug)
            .whereType<String>();
        expect(slugs.toSet().length, 280);
        final seen = <int>{};
        void verify(HadithTopic t) {
          expect(seen.add(t.id), isTrue);
          expect(t.title.trim(), isNotEmpty);
          expect(t.ids, isNotEmpty);
          final unique = t.ids.toSet();
          expect(unique.length, t.ids.length);
          expect(ids.containsAll(unique), isTrue);
          for (final sub in t.children) {
            expect(unique.containsAll(sub.ids), isTrue);
            verify(sub);
          }
        }

        catalog.roots.forEach(verify);
        expect(seen, catalog.topics.keys.toSet());
        final rows = catalog.reports.values;
        expect(
          rows.every(
            (r) =>
                r.arabic.isNotEmpty &&
                r.reading.grade.isNotEmpty &&
                r.reading.attribution.isNotEmpty &&
                r.commentary.explanation.isNotEmpty,
          ),
          isTrue,
        );
        final (translations, explanations) = editions[language.code]!;
        expect(
          rows.where((r) => r.reading.language == language),
          hasLength(translations),
        );
        expect(
          rows.where((r) => r.commentary.language == language),
          hasLength(explanations),
        );
        final daily = catalog.forDay(DateTime(2026, 12, 30));
        expect(daily.reading.language, language);
        expect(daily.commentary.language, language);
        expect(daily.original.grade, 'صحيح');
        expect(daily.id, isNot(catalog.forDay(DateTime(2026, 12, 31)).id));
      });

      test(
        'topic names, Arabic marks, localized digits and reference search',
        () {
          final prayer = catalog.topics[134]!;
          for (final q in [prayer.title, 'Salah', 'الصَّلَاة']) {
            expect(catalog.searchTopics(q), contains(prayer), reason: q);
          }
          expect(
            catalog.search('').map((r) => r.id),
            unorderedEquals(catalog.reports.keys),
          );
          expect(catalog.search('Bukhari 1').map((r) => r.id), contains(4560));
          expect(
            catalog.search('صحيح البخاري ١').map((r) => r.id),
            contains(4560),
          );
          expect(
            catalog.search('Muslim 1907').map((r) => r.id),
            contains(4560),
          );
          for (final id in [
            '#4560',
            'HadeethEnc 4560',
            '٤٥٦٠',
            '۴۵۶۰',
            '४५६०',
            '௪௫௬௦',
            '౪౫౬౦',
            '൪൫൬൦',
          ]) {
            expect(catalog.search(id).single.id, 4560, reason: id);
          }
          final r = catalog.reports[4560]!;
          expect(r.reading.language, language);
          expect(r.commentary.language, language);
          expect(catalog.search(r.reading.title), contains(r));
          expect(catalog.search('الأعمال بالنيات'), contains(r));
          final file = catalog.search('', prayer);
          expect(file.map((r) => r.id), unorderedEquals(prayer.ids));
          expect(file.first.reading.language, language);
          expect(catalog.search('1751', prayer), isEmpty);
        },
      );

      testWidgets('narrow screen search, topic and full report', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        void expectNoLinks() {
          expect(find.byIcon(Icons.open_in_new), findsNothing);
          expect(find.textContaining('Assabile'), findsNothing);
          expect(find.textContaining('https://'), findsNothing);
        }

        await tester.pumpWidget(
          MaterialApp(
            locale: language.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: HadithBrowser(catalog: catalog)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(strings.hadithDaily), findsOneWidget);
        expectNoLinks();
        await tester.tap(find.text(strings.hadithAll));
        await tester.pumpAndSettle();
        expect(find.text('3582'), findsOneWidget);
        expectNoLinks();
        final search = find.byType(TextField);
        // This report is present in the edition but has no category.
        await tester.enterText(search, '65585');
        await tester.pumpAndSettle();
        await tester.tap(find.text('HadeethEnc #65585'));
        await tester.pumpAndSettle();
        expect(find.byType(ArabicPassage), findsOneWidget);
        expectNoLinks();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.enterText(search, 'unknown-no-such-topic');
        await tester.pumpAndSettle();
        expect(find.text(strings.growthNoMatches), findsOneWidget);
        expectNoLinks();
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();
        final prayer = catalog.topics[134]!;
        await tester.enterText(search, prayer.title);
        await tester.pumpAndSettle();
        if (language == AppLanguage.english) {
          await tester.tap(find.byType(ChoiceChip).last);
          await tester.pumpAndSettle();
          expect(find.textContaining('HadeethEnc #'), findsWidgets);
          await tester.tap(find.byType(ChoiceChip).first);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.widgetWithText(ListTile, prayer.title).first);
        await tester.pumpAndSettle();
        expect(find.textContaining(strings.hadithSubtopics), findsOneWidget);
        expect(find.byType(ArabicPassage), findsOneWidget);
        expectNoLinks();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(search).controller!.text, prayer.title);
        await tester.enterText(search, '٤٥٦٠');
        await tester.pumpAndSettle();
        await tester.tap(find.text('HadeethEnc #4560'));
        await tester.pumpAndSettle();
        final report = catalog.reports[4560]!;
        expect(
          tester.widget<ArabicPassage>(find.byType(ArabicPassage)).text,
          report.arabic,
        );
        expect(find.text(report.reading.grade), findsOneWidget);
        expect(find.text(report.reading.attribution), findsOneWidget);
        if (language != AppLanguage.arabic) {
          expect(find.text(report.reading.text), findsOneWidget);
        }
        expect(find.text(report.commentary.explanation), findsOneWidget);
        expect(find.textContaining(strings.hadithReferences), findsOneWidget);
        expect(find.text('HadeethEnc.com'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'HadeethEnc.com'), findsNothing);
        expectNoLinks();
        if (language == AppLanguage.hindi) {
          final fallback = catalog.reports.values.firstWhere(
            (r) =>
                r.reading.language == language &&
                r.commentary.language == AppLanguage.english,
          );
          await tester.enterText(search, fallback.id.toString());
          await tester.pumpAndSettle();
          await tester.tap(find.text('HadeethEnc #${fallback.id}'));
          await tester.pumpAndSettle();
          expect(
            find.text('${strings.mainExplanation} · English'),
            findsOneWidget,
          );
          expect(find.text(fallback.reading.text), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets(
    'Study reader keeps hadith citations offline and Quran links available',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      for (final chapter in [0, 1]) {
        final passage = Passage({
          'id': 1,
          's': chapter,
          'a': 1,
          'ar': 'نص',
          'en': 'Text',
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PassageView(passage, 0, (_, _) async {}, expanded: true),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (chapter == 0) {
          expect(passage.quranLink, isNull);
          expect(find.byIcon(Icons.open_in_new), findsNothing);
          expect(find.textContaining('HadeethEnc.com'), findsOneWidget);
        } else {
          expect(passage.quranLink.toString(), 'https://quran.com/1/1');
          expect(find.byIcon(Icons.open_in_new), findsOneWidget);
        }
      }
    },
  );

  testWidgets('Today and the Hadith tab open the independent topic library', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    final link = find.text(AppLanguage.english.strings.hadithProphet);
    await tester.scrollUntilVisible(
      link,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    for (final button in [link, find.text('Hadith').last]) {
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(HadithLibrary), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
