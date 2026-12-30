import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/challenge_round.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/daily.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/lessons.dart';
import 'package:muslim_prime/prayers.dart';
import 'package:muslim_prime/quran_data.dart';
import 'package:muslim_prime/verse_story.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Routes extends NavigatorObserver {
  late Route<dynamic> last;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    last = route;
  }
}

class _Library implements Corpus {
  @override
  Future<List<Passage>> ref(int s, int a) async => [
    Passage({'s': s, 'a': a, 'en': 'Verse $s:$a(2)\n\n2) Footnote'}),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Widget keeps the full day without reactivating earlier alerts', () {
    final schedule = Schedule(Coordinates(25.2, 55.27), 'Dubai', false);
    final date = DateTime(2026, 12, 22);
    final now = schedule.times(date).last.add(const Duration(minutes: 1));
    final events = schedule.events(now, 0, 63, 15, includeToday: true);
    final past = events.where(
      (e) => (e['at'] as int) <= now.millisecondsSinceEpoch,
    );
    expect(past.map((e) => e['index']), obligations);
    expect(past.every((e) => e['alert'] == false), isTrue);
    final next = events
        .skip(past.length)
        .firstWhere((e) => e['early'] == false);
    expect(next['at'], schedule.next(now).$2.millisecondsSinceEpoch);
    expect(next['index'], 0);
  });

  test('Launcher catalog matches every Quran chapter and verse count', () {
    final catalog = jsonDecode(
      File('android/app/src/main/res/raw/widget_surahs.json')
          .readAsStringSync(),
    );
    expect(catalog, [
      for (var i = 0; i < surahTitles.length; i++)
        {'name': surahTitles[i], 'count': surahStarts[i + 1] - surahStarts[i]},
    ]);
  });

  test('Launcher timing index covers every ayah for both reciters', () {
    final times = jsonDecode(
      File('android/app/src/main/res/raw/widget_times.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(times.keys, unorderedEquals(['alafasy', 'husary']));
    for (final chapters in times.values) {
      expect(chapters, hasLength(surahTitles.length));
      for (var i = 0; i < surahTitles.length; i++) {
        expect(chapters[i], hasLength(surahStarts[i + 1] - surahStarts[i]));
        expect(chapters[i], everyElement(greaterThan(0)));
      }
    }
  });

  testWidgets(
    'Widget waits for corpus, publishes ayahs, pins and opens Share',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'learn.completed': [lessons.first.id],
        'challenge.${challengeDay(DateTime.now())}': ['0', '1', '2'],
      });
      final log = GrowthLog(await SharedPreferences.getInstance());
      await log.toggle(DateTime.now(), 'p0');
      final messenger = tester.binding.defaultBinaryMessenger;
      final routes = _Routes();
      String? pinned;
      String? action = 'home';
      final content = <String, dynamic>{};
      messenger.setMockMethodCallHandler(widgetBridge, (call) async {
        if (call.method == 'take') {
          final result = action;
          action = null;
          return result;
        }
        if (call.method == 'pin') {
          pinned = call.arguments;
          return true;
        }
        if (call.method == 'content') {
          content.addAll(Map<String, dynamic>.from(call.arguments));
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(widgetBridge, null));
      Widget home(Corpus? corpus) => MaterialApp(
        navigatorObservers: [routes],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Daily(
          homeWidgets: true,
          study: const SizedBox(),
          lang: 0,
          corpus: corpus,
          speak: (_, _) async {},
          stop: () {},
          onLanguage: (_) {},
          quran: () {},
          hadith: () {},
          recording: false,
        ),
      );
      await tester.pumpWidget(home(null));
      await tester.pumpAndSettle();
      expect(action, 'home');
      await tester.pumpWidget(home(_Library()));
      await tester.pumpAndSettle();
      expect(jsonDecode(content['verses']), [
        for (final r in dailyAyahs)
          {'ref': '${r.$1}:${r.$2}', 'text': 'Verse ${r.$1}:${r.$2}'},
      ]);
      await tester.dragUntilVisible(
        find.text('Widgets'),
        find.byKey(const PageStorageKey('today')),
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      Rect tile(String label) => tester.getRect(
        find
            .ancestor(of: find.text(label), matching: find.byType(Material))
            .first,
      );
      final widgets = tile('Widgets');
      final live = tile('Live');
      final growth = tile('Spiritual growth');
      final challenge = tile('Daily Challenge');
      expect(find.text('1/5'), findsOneWidget);
      expect(find.text('3/10'), findsOneWidget);
      expect(find.text('1/${lessons.length}'), findsOneWidget);
      final progress = tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .map((bar) => bar.value);
      expect(progress, containsAll([1 / 5, 3 / 10, 1 / lessons.length]));
      expect(widgets.top, live.top);
      expect(live.left - widgets.right, closeTo(12, .01));
      expect(growth.left, widgets.left);
      expect(challenge.left, live.left);
      expect(growth.top - widgets.bottom, closeTo(12, .01));
      expect(challenge.top - live.bottom, closeTo(12, .01));
      expect(challenge.top, greaterThan(growth.top));
      await tester.tap(find.text('Widgets'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add_circle_outline), findsNWidgets(3));
      await tester.tap(find.text('Today’s ayah'));
      await tester.pumpAndSettle();
      expect(pinned, 'ayah');
      action = 'share:94:5';
      await tester.pumpWidget(home(_Library()));
      final route = routes.last as MaterialPageRoute;
      final editor =
          route.builder(tester.element(find.byType(Daily))) as VerseStory;
      expect(editor.verse.chapter, 94);
      expect(editor.verse.number, 5);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
