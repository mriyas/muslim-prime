import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/ads.dart';
import 'package:muslim_prime/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Live card opens both cities, radio and Quran', (tester) async {
    SharedPreferences.setMockInitialValues({'lang': 0});
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    void expectPlacements() {
      final slots = tester.widgetList<AdSlot>(find.byType(AdSlot));
      expect(slots.map((s) => s.native), unorderedEquals([true, false]));
    }

    expect(find.byType(AdSlot), findsNothing);
    final card = find.text('Live');
    await tester.dragUntilVisible(
      card,
      find.byKey(const PageStorageKey('today')),
      const Offset(0, -200),
    );
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expectPlacements();
    expect(find.textContaining('Saudi Quran TV'), findsOneWidget);
    await tester.tap(find.text('Madinah'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Saudi Sunnah TV'), findsOneWidget);
    await tester.tap(find.text('Live radio'));
    await tester.pumpAndSettle();
    expectPlacements();
    expect(find.text('Yasser Al-Dosari'), findsOneWidget);
    await tester.ensureVisible(find.text('Quran player'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quran player'));
    await tester.pumpAndSettle();
    expect(find.text('Al-Baqara'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    expect(find.byType(AdSlot), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AdSlot), findsNothing);
  });
}
