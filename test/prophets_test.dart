import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/prophet_catalog.dart';
import 'package:muslim_prime/prophets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'Every story has two narrative pages, source notes and a unique reflection',
    () {
      expect(prophetStories.length, greaterThan(300));
      expect(
        prophetStories.map((s) => s.title).toSet(),
        hasLength(prophetStories.length),
      );
      expect(prophetStories.map((s) => s.prophet).toSet(), hasLength(25));
      expect(prophetStories.first.prophet, 'Adam');
      expect(prophetStories.last.prophet, 'Muhammad');
      final texts = <String>{};
      for (final s in prophetStories) {
        expect(s.reference, isNotEmpty);
        expect(
          s.first.split(RegExp(r'\s+')).length,
          greaterThanOrEqualTo(100),
          reason: s.title,
        );
        for (final addition in [s.lesson, s.action]) {
          expect(texts.add(addition), isTrue, reason: s.title);
          expect(
            addition.split(RegExp(r'\s+')).length,
            greaterThanOrEqualTo(15),
            reason: s.title,
          );
        }
        for (final page in [s.first, s.second]) {
          expect(texts.add(page), isTrue, reason: s.title);
          expect(
            page.split(RegExp(r'\s+')).length,
            greaterThanOrEqualTo(70),
            reason: s.title,
          );
        }
      }
    },
  );
  testWidgets(
    'Browse, turn pages, resume, continue and search on a small phone',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: ProphetLibrary(prefs))),
      );
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
      }

      await tap('Adam');
      await tap(prophetStories.first.title);
      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text(prophetStories.first.reference), findsNothing);
      await tap('Next');
      expect(find.text('Page 2 of 2'), findsOneWidget);
      await tap('Done');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap('Continue reading');
      expect(find.text('Page 2 of 2'), findsOneWidget);
      await tap('Lesson');
      expect(find.text('Lesson for the Ummah'), findsOneWidget);
      expect(find.text('One step today'), findsOneWidget);
      expect(find.text(prophetStories.first.lesson), findsOneWidget);
      expect(find.text(prophetStories.first.action), findsOneWidget);
      await tester.tap(find.byTooltip('Previous page'));
      await tester.pumpAndSettle();
      expect(find.text('Page 2 of 2'), findsOneWidget);
      await tap('Lesson');
      await tap('Done');
      await tap('Continue reading');
      expect(find.text('Lesson for the Ummah'), findsOneWidget);
      await tap('Next story');
      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text(prophetStories[1].title), findsOneWidget);
      await tap('Done');
      await tester.enterText(find.byType(TextField), 'Halimah');
      await tester.pumpAndSettle();
      await tap('Halimah turns back');
      expect(find.text('Muhammad'), findsOneWidget);
    },
  );
}
