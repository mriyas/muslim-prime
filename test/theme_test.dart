import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_theme.dart';
import 'package:muslim_prime/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> start(WidgetTester tester, Brightness brightness) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
  }

  testWidgets('phone appearance updates the active tab and search field', (
    tester,
  ) async {
    await start(tester, Brightness.dark);
    final nav = find.byType(NavigationBar);
    expect(Theme.of(tester.element(nav)).brightness, Brightness.dark);
    await tester.tap(
      find.descendant(of: nav, matching: find.byIcon(Icons.auto_awesome)),
    );
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.enterText(field, '2:183');
    for (final mode in [Brightness.dark, Brightness.light, Brightness.dark]) {
      tester.platformDispatcher.platformBrightnessTestValue = mode;
      await tester.pumpAndSettle();
      final theme = Theme.of(tester.element(nav));
      expect(theme.brightness, mode);
      expect(tester.widget<NavigationBar>(nav).selectedIndex, 2);
      expect(
        theme.navigationBarTheme.backgroundColor,
        theme.colorScheme.surfaceContainer,
      );
      final input = tester.widget<TextField>(field);
      expect(input.controller!.text, '2:183');
      expect(input.decoration!.fillColor, theme.colorScheme.surfaceContainer);
    }
  });

  testWidgets(
    'Tasbeeh and its open sheet change theme without losing the count',
    (tester) async {
      await start(tester, Brightness.light);
      await tester.tap(find.byIcon(Icons.blur_circular_rounded));
      await tester.pumpAndSettle();
      final counter = find.byKey(const Key('tasbeeh.tap'));
      await tester.tap(counter);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.list_rounded));
      await tester.pumpAndSettle();
      final selected = find.byWidgetPredicate(
        (w) => w is ListTile && w.selected,
      );
      for (final mode in [Brightness.light, Brightness.dark]) {
        tester.platformDispatcher.platformBrightnessTestValue = mode;
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(selected));
        expect(theme.brightness, mode);
        expect(
          tester.widget<ListTile>(selected).selectedTileColor,
          theme.colorScheme.secondaryContainer,
        );
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final number = find.descendant(of: counter, matching: find.text('1'));
      expect(
        tester.widget<Text>(number).style!.color,
        primeTheme(Brightness.dark).colorScheme.primary,
      );
    },
  );

  test('text and controls stay legible on both palettes', () {
    for (final mode in Brightness.values) {
      final c = primeTheme(mode).colorScheme;
      for (final (foreground, background) in [
        (c.onSurface, c.surface),
        (c.onSurface, c.readingSurface),
        (c.onSurfaceVariant, c.surfaceContainer),
        (c.primary, c.primaryContainer),
        (c.onPrimary, c.primary),
        (c.primary, c.secondaryContainer),
        (c.brass, c.goldSurface),
        (c.violet, c.violetSurface),
        (c.blue, c.blueSurface),
        (pine, gold),
      ]) {
        final a = foreground.computeLuminance() + .05;
        final b = background.computeLuminance() + .05;
        expect(
          a > b ? a / b : b / a,
          greaterThanOrEqualTo(4.5),
          reason: '$mode $foreground on $background',
        );
      }
    }
  });
}
