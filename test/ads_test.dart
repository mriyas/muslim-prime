import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/ad_config.dart';
import 'package:muslim_prime/ads.dart';
import 'package:muslim_prime/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('debug tests and both platform catalogs are isolated', () {
    expect(AdPolicy.test, isTrue);
    final ids = <String>{};
    for (final format in AdFormat.values) {
      for (final ios in [true, false]) {
        for (final test in [true, false]) {
          final id = format.unit(ios: ios, test: test);
          expect(
            id,
            startsWith(
              test
                  ? 'ca-app-pub-3940256099942544/'
                  : 'ca-app-pub-1796311180989613/',
            ),
          );
          expect(ids.add(id), isTrue);
        }
      }
    }
    expect(ids.length, 20);
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('ca-app-pub-1796311180989613~2400202902'),
    );
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      contains('ca-app-pub-1796311180989613~3267788674'),
    );
  });

  test(
    'full-screen gates include onboarding, repeat use and shared cooldown',
    () {
      bool eligible(
        int launches,
        int quizzes,
        int minutes, {
        bool opening = false,
      }) => AdPolicy.canInterrupt(
        launches: launches,
        quizzes: quizzes,
        sinceFullScreen: Duration(minutes: minutes),
        opening: opening,
      );
      expect(eligible(1, 10, 1440), isFalse);
      expect(eligible(2, 2, 1440), isFalse);
      expect(eligible(2, 3, 19), isFalse);
      expect(eligible(2, 3, 20), isTrue);
      expect(eligible(3, 0, 1440, opening: true), isFalse);
      expect(eligible(4, 0, 1439, opening: true), isFalse);
      expect(eligible(4, 0, 1440, opening: true), AdPolicy.appOpen);
    },
  );

  testWidgets(
    'One persistent banner across pages, hidden for dialogs and Quran',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      final banners = find.byWidgetPredicate((w) => w is AdSlot && !w.native);
      expect(find.byType(AdSlot), findsNothing);
      expect(find.byType(AdOptions), findsNothing);
      await tester.tap(find.text('Prayers').last);
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      final initial = tester.element(banners);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(tester.element(banners), same(initial));
      showDialog<void>(
        context: navigator.overlay!.context,
        builder: (_) => const AlertDialog(),
      );
      await tester.pumpAndSettle();
      expect(banners, findsNothing);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      navigator.push(
        MaterialPageRoute<void>(
          settings: const WithoutAppBanner(),
          builder: (_) => const Scaffold(),
        ),
      );
      await tester.pumpAndSettle();
      expect(banners, findsNothing);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      await tester.tap(find.text('Ask AI').last);
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      expect(find.byType(AdSlot), findsNothing);
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(banners, findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.byType(AdSlot), findsNothing);
    },
  );

  testWidgets('before consent ad slots take no space and callbacks are inert', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [AdSlot.banner(), AdSlot.native()]),
        ),
      ),
    );
    for (final element in find.byType(AdSlot).evaluate()) {
      expect(element.size!.height, 0);
    }
    await ads.completedQuiz();
    await ads.prepareReward();
    ads.leaveResults();
    ads.watch();
    expect(ads.rewardReady, isFalse);
    expect(tester.takeException(), isNull);
  });
}
