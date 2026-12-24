import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Picker and generated catalogs agree, content slots stay valid', () {
    expect(
      AppLanguage.values.map((l) => l.locale),
      unorderedEquals(AppLocalizations.supportedLocales),
    );
    expect(ContentLanguage.values.map((l) => l.name), codes);
    for (final language in AppLanguage.values) {
      expect(codes[language.contentIndex], language.content?.name ?? 'en');
    }
  });

  test('Unknown preferences safely fall back to English', () async {
    for (final values in [
      {'lang': 77},
      {'app.locale': 'xx', 'lang': 2},
    ]) {
      SharedPreferences.setMockInitialValues(values);
      expect(
        AppLanguage.restore(await SharedPreferences.getInstance()),
        AppLanguage.english,
      );
    }
  });

  for (final language in AppLanguage.values) {
    testWidgets('Small screen and saved locale ${language.code}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        if (language.content != null)
          'lang': language.contentIndex
        else
          'app.locale': language.code,
      });
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      final nav = tester.element(find.byType(NavigationBar));
      expect(Localizations.localeOf(nav), language.locale);
      expect(
        Directionality.of(nav),
        ['ur', 'ar'].contains(language.code)
            ? TextDirection.rtl
            : TextDirection.ltr,
      );
      expect(find.text(language.strings.today), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString('app.locale'),
        language.code,
      );
      await tester.tap(find.text(language.strings.prayers).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(language.strings.askAI).last);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
    });
  }

  testWidgets('Both pickers switch between locales sharing English content', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Prime(download: false));
    await tester.pumpAndSettle();
    for (final l in [AppLanguage.urdu, AppLanguage.indonesian]) {
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${l.label} · Preview').last);
      await tester.pumpAndSettle();
      expect(find.text(l.strings.today), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString('app.locale'),
        l.code,
      );
      if (l == AppLanguage.urdu) {
        await tester.tap(find.text(l.strings.askAI));
        await tester.pumpAndSettle();
      }
    }
  });
}
