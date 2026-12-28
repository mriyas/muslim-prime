import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/verse_choices.dart';
import 'package:muslim_prime/verse_frames.dart';
import 'package:muslim_prime/verse_story.dart';

void main() {
  for (final ms in [9999, 10000, 11000]) {
    testWidgets('Preview delay for a ${ms}ms export', (tester) async {
      final done = Completer<String>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: VideoGenerationScreen(renderVideo: (_) => done.future),
        ),
      );
      await tester.pump(Duration(milliseconds: ms));
      done.complete('/test.mp4');
      await tester.pump();
      await tester.pump();
      if (ms < 10000) {
        expect(find.text('Preview · 0:05'), findsOneWidget);
        expect(find.text('Save to Gallery'), findsNothing);
        await tester.pump(const Duration(seconds: 5));
      }
      await tester.pumpAndSettle();
      expect(find.text('Save to Gallery'), findsOneWidget);
    });
  }

  testWidgets(
    'Generation reports progress and reuses one MP4 across destinations',
    (tester) async {
      const channel = MethodChannel('prime/stories');
      final messenger = tester.binding.defaultBinaryMessenger;
      var saves = 0;
      final targets = <String?>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'save') {
          expect(call.arguments['path'], '/test.mp4');
          saves++;
          return null;
        }
        expect(call.method, 'share');
        expect(call.arguments['path'], '/test.mp4');
        targets.add(call.arguments['target'] as String?);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final done = Completer<String>();
      var exports = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: VideoGenerationScreen(
            renderVideo: (update) {
              exports++;
              update(.5);
              return done.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Advertisement'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('WhatsApp'), findsNothing);
      done.complete('/test.mp4');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 4999));
      expect(find.text('Advertisement'), findsOneWidget);
      expect(find.text('Preview · 0:01'), findsOneWidget);
      expect(find.text('Share video'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Video ready'), findsOneWidget);
      expect(find.text('Advertisement'), findsNothing);
      await tester.tap(find.text('Save to Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Saved to Gallery'), findsOneWidget);
      expect(saves, 1);
      for (final name in ['WhatsApp', 'Facebook', 'Instagram']) {
        final button = find.byTooltip(name);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      final share = find.text('Share video');
      await tester.ensureVisible(share);
      await tester.tap(share);
      await tester.pumpAndSettle();
      expect(targets, ['whatsapp', 'facebook', 'instagram', null]);
      expect(exports, 1);
    },
  );

  testWidgets('Failed video can be retried before sharing', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: VideoGenerationScreen(
          renderVideo: (_) async {
            if (++attempts == 1) throw StateError('Test error');
            return '/test.mp4';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Facebook'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Video ready'), findsOneWidget);
  });
  test(
    'Extra editions request only selected chapters and reuse fetched verses',
    () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.host, 'quranenc.com');
        if (requests == 1) {
          expect(request.url.path, '/api/v1/translations/list/');
          return http.Response(
            '{"translations":[{"key":"example","title":"Example","direction":"rtl"}]}',
            200,
          );
        }
        expect(request.url.path, '/api/v1/translation/sura/example/2');
        return http.Response(
          '{"result":[{"sura":"2","aya":"253","translation":"(253) First[1]","footnotes":"extra"},{"sura":"2","aya":"254","translation":"Second"}]}',
          200,
        );
      });
      final source = StoryTranslations(client);
      await source.catalogue();
      final edition = source.editions.last;
      expect(edition.rtl, isTrue);
      expect(await source.text(edition, Passage({'s': 2, 'a': 253})), 'First');
      expect(await source.text(edition, Passage({'s': 2, 'a': 254})), 'Second');
      expect(requests, 2);
      client.close();
    },
  );
  testWidgets('Choose English and Malayalam together in Advanced', (
    tester,
  ) async {
    final source = StoryTranslations(
      MockClient((request) async => throw StateError('Offline')),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: EditionPicker(source, const [StoryEdition.english]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('മലയാളം'));
    await tester.pumpAndSettle();
    final tiles = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(tiles.map((t) => t.value), [true, true, false]);
    expect(tiles.last.onChanged, isNull);
    source.client.close();
  });

  testWidgets('Add next ayah or type a selection and reject reversed ranges', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<List<int>>(
                context: context,
                builder: (_) => const AyahPicker([260]),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Next ayah'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '2:253–254',
    );
    await tester.enterText(find.byType(TextField), '2:253-2:56');
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '2:253-256, 2:260');
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  test(
    'Adjacent and separate ayahs stay in Quran order without duplicates',
    () {
      expect(parseAyahs('2:253-2:256'), [260, 261, 262, 263]);
      expect(parseAyahs('2:256, 2:253–254, 2:254'), [260, 261, 263]);
      expect(parseAyahs('1:7-2:1'), [7, 8]);
      expect(ayahSummary([260, 261, 262, 263, 265]), '2:253–256, 2:258');
      for (final value in ['2:253-2:56', '1:8', '0:1', '114:7', '2:0', '']) {
        expect(() => parseAyahs(value), throwsFormatException);
      }
    },
  );

  testWidgets('Both translations and the active verse advance with audio', (
    tester,
  ) async {
    VerseTimeline example(int number, int length) => VerseTimeline.build(
      verse: Passage({'s': 1, 'a': number, 'ar': 'الله'}),
      language: 0,
      font: 'QPCHafs',
      size: 30,
      durationMs: length,
      translations: ['English $number', 'മലയാളം $number'],
    );
    final plan = VerseTimeline.join([example(2, 3490), example(3, 4510)]);
    expect(plan.durationMs, 8000);
    expect(plan.indexAt(const Duration(milliseconds: 3489)), 0);
    expect(plan.indexAt(const Duration(milliseconds: 3490)), 1);
    expect(plan.frames.last.verse!.number, 3);
    expect(plan.frames.last.second, 'മലയാളം 3');
    expect(plan.indexAt(const Duration(seconds: 8)), 1);
  });

  test('Share plain translations without numeric references or notes', () {
    final verse = Passage({
      'en': 'All praise[1] is due to Allah[2].\n\n[1] Notes',
      'ml': 'അല്ലാഹു(1) .\n\nവിവരണം',
    });
    expect(plainTranslation(verse, 0), 'All praise is due to Allah.');
    expect(plainTranslation(verse, 1), 'അല്ലാഹു.');
  });
  testWidgets(
    'Estimated timings keep short translation stable until the audio ends',
    (tester) async {
      final verse = Passage({
        's': 1,
        'a': 2,
        'ar': 'واحد اثنان ثلاثة أربعة خمسة ستة سبعة ثمانية تسعة عشرة',
        'en': 'One short translation.',
      });
      final plan = VerseTimeline.build(
        verse: verse,
        language: 0,
        font: 'QPCHafs',
        size: 46,
        durationMs: 10000,
      );
      expect(plan.frames.length, greaterThan(1));
      var words = 0;
      for (final frame in plan.frames) {
        expect(frame.startMs, words * 1000);
        expect(frame.translation, 'One short translation.');
        words += frame.arabic.split(' ').length;
      }
      expect(words, 10);
      expect(plan.indexAt(const Duration(seconds: 10)), plan.frames.length - 1);
    },
  );

  for (final language in [0, 1, 2]) {
    testWidgets('Portrait overlay keeps Arabic and translation for $language', (
      tester,
    ) async {
      final verse = Passage({
        's': 94,
        'a': 5,
        'ar': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
        'en': 'For indeed, with hardship comes ease.',
        'ml': 'തീർച്ചയായും പ്രയാസത്തോടൊപ്പം എളുപ്പമുണ്ട്.',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FittedBox(
              child: VerseOverlay(
                verse: verse,
                frame: VerseFrame(
                  verse.text(2),
                  plainTranslation(verse, language),
                  0,
                ),
                voice: 0,
                arabicFont: 'QPCHafs',
                translationFont: 'serif',
                arabicColor: Colors.amber,
                translationColor: Colors.white,
                arabicSize: 46,
                translationSize: 28,
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(VerseOverlay)), const Size(360, 640));
      expect(find.text(verse.text(2)), findsOneWidget);
      final translation = find.text(verse.text(language == 1 ? 1 : 0));
      expect(tester.widget<Text>(translation).style!.fontFamily, 'serif');
      final heading = find.text(String.fromCharCode(0xe000 + 94));
      expect(tester.widget<Text>(heading).style!.fontFamily, 'SurahNameV1');
      final reference = find.text('QURAN - 94 : 5');
      expect(
        tester.getBottomLeft(heading).dy,
        lessThanOrEqualTo(tester.getTopLeft(reference).dy),
      );
      expect(find.text('Muslim Prime'), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        const AssetImage('assets/prime_launcher.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
