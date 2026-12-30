import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/daily.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/localized_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Map<String, Object> status;
  late List<MethodCall> calls;
  late Directory directory;
  String? selected;
  final s = AppLanguage.english.strings;

  setUpAll(() async {
    // Decode the large asset outside the widget test clock.
    await rootBundle.loadString('assets/adhan-catalog.json');
  });

  setUp(() {
    status = {'needsExactAccess': true, 'exact': false, 'notifications': false};
    calls = [];
    directory = Directory.systemTemp.createTempSync('alarm_guide');
    selected = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (call) async {
          calls.add(call);
          if (call.method == 'selectAdhan') {
            selected = call.arguments;
            return true;
          }
          return switch (call.method) {
            'adhanLibrary' => {
              'directory': directory.path,
              'selected': selected,
            },
            'alarmStatus' => status,
            'enable' => status['notifications'],
            'exact' ||
            'notificationSettings' ||
            'testAdhan' ||
            'stopTestAdhan' => true,
            _ => throw MissingPluginException(call.method),
          };
        });
  });

  tearDown(() {
    directory.deleteSync(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, null);
  });

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> waitFor(WidgetTester tester, Finder target) async {
    // Reading the recording directory runs outside the test clock.
    for (int i = 0; i < 60 && target.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(target, findsWidgets);
    await tester.pumpAndSettle();
  }

  Future<void> openSound(WidgetTester tester) async {
    final shortcut = find.text(s.adhanSound);
    if (shortcut.evaluate().isEmpty) {
      await tester.scrollUntilVisible(shortcut, 300);
    }
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pump();
    await waitFor(tester, find.text(s.adhanSelected));
  }

  Future<void> open(
    WidgetTester tester, {
    AppLanguage language = AppLanguage.english,
    bool location = true,
  }) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      AppLanguage.preference: language.code,
      if (location) ...{'lat': 9.931, 'lon': 76.267, 'showPlaceName': false},
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        locale: language.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Daily(
          language: language,
          lang: language.contentIndex,
          study: const SizedBox(),
          corpus: null,
          speak: (_, _) async {},
          stop: () {},
          onLanguage: null,
          quran: () {},
          hadith: () {},
          recording: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text(language.strings.prayers));
    await tap(tester, find.text(language.strings.alarmGuide));
  }

  bool canTest(WidgetTester tester) =>
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, s.alarmTest))
          .onPressed !=
      null;

  testWidgets(
    'settings shortcuts, resume, manual recheck and sound-only test',
    (tester) async {
      await open(tester);
      expect(find.byIcon(Icons.toggle_off_outlined), findsNWidgets(2));
      expect(canTest(tester), isFalse);
      await tap(tester, find.text(s.alarmOpen).first);
      expect(calls.last.method, 'exact');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      status['exact'] = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.toggle_on), findsOneWidget);
      await tap(tester, find.text(s.alarmOpen).last);
      expect(calls.last.method, 'notificationSettings');
      status.addAll({'notifications': true, 'silentChannel': true});
      await tap(tester, find.text(s.alarmCheck));
      expect(find.byIcon(Icons.toggle_on), findsNWidgets(2));
      expect(find.text(s.alarmChannel), findsWidgets);
      expect(
        find.text('${s.alarmNotifications} · ${s.ramadanOn}'),
        findsOneWidget,
      );
      expect(canTest(tester), isFalse);
      status['silentChannel'] = false;
      await tap(tester, find.text(s.alarmCheck));
      expect(canTest(tester), isTrue);
      await tap(tester, find.text(s.alarmTest));
      expect(calls.last.method, 'testAdhan');
      expect(calls.last.arguments, s.alarmTestTitle);
      await tap(tester, find.text(s.stopAudio));
      expect(calls.last.method, 'stopTestAdhan');
      await tap(tester, find.text(s.alarmTest));
      await tester.pump(const Duration(seconds: 9));
      expect(find.text(s.alarmTest), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).containsKey('alerts'),
        isFalse,
      );
    },
  );

  testWidgets(
    'bells share the timetable settings and respect denied notifications',
    (tester) async {
      await open(tester);
      final prefs = await SharedPreferences.getInstance();
      final bells = find.byTooltip(s.dailyToggleReminder);
      expect(bells, findsNWidgets(5));
      expect(find.text(s.prayerLabels[1]), findsNothing);
      expect(find.text(s.alarmMissing), findsOneWidget);
      await tap(tester, bells.first);
      expect(
        find.text(s.dailyEnableNotificationsInAndroidSettings),
        findsOneWidget,
      );
      expect(prefs.containsKey('alerts'), isFalse);
      status.addAll({
        'notifications': true,
        'nextAt': DateTime.now()
            .add(const Duration(hours: 2))
            .millisecondsSinceEpoch,
        'nextTitle': 'Dhuhr · 12:21 PM',
      });
      await tap(tester, bells.at(1));
      expect(prefs.getInt('alerts'), 1 << 2);
      expect(find.textContaining('Dhuhr · 12:21 PM'), findsOneWidget);
      await tap(tester, bells.last);
      expect(prefs.getInt('alerts'), (1 << 2) | (1 << 5));
      await tap(tester, bells.last);
      expect(prefs.getInt('alerts'), 1 << 2);
      expect(find.byType(Switch), findsNothing);
      await openSound(tester);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tap(tester, find.byType(Switch));
      expect(prefs.getBool('sound'), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(canTest(tester), isFalse);
      expect(find.text('${s.adhanSound} · ${s.ramadanOff}'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.notifications_active), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      await openSound(tester);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tap(tester, find.byType(Switch));
      expect(prefs.getBool('sound'), isTrue);
    },
  );

  testWidgets('both shortcuts follow the selected recording', (tester) async {
    selected = '3-1-${'a' * 64}.mp3';
    File('${directory.path}/$selected').writeAsBytesSync([1]);
    await open(tester);
    final downloaded = find.text('Rabeh Ibn Darah Al Jazairi');
    final builtIn = find.text('Ahmed Al-Haddad');
    await waitFor(tester, downloaded);
    await openSound(tester);
    await tester.enterText(find.byType(TextField), 'Haddad');
    await tester.pumpAndSettle();
    await tap(tester, builtIn);
    expect(selected, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await waitFor(tester, builtIn);
    expect(downloaded, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(s.adhanSound), 300);
    await waitFor(tester, builtIn);
    expect(find.text('Off uses your notification tone'), findsNothing);
  });

  testWidgets('older Android and no location still offer useful actions', (
    tester,
  ) async {
    status.addAll({'needsExactAccess': false, 'exact': true});
    await open(tester, location: false);
    expect(find.text(s.alarmOlder), findsOneWidget);
    expect(find.text(s.alarmExactPath), findsNothing);
    expect(find.text(s.alarmOpen), findsOneWidget);
    expect(find.byTooltip(s.dailyToggleReminder), findsNothing);
    await tap(tester, find.text(s.setLocation));
    expect(find.text(s.save), findsOneWidget);
  });

  for (final language in AppLanguage.values) {
    testWidgets('${language.code} guide fits a narrow phone', (tester) async {
      await open(tester, language: language);
      final labels = language.strings;
      for (final text in [
        labels.alarmWhy,
        labels.alarmExact,
        labels.alarmNotifications,
        labels.alarmBells,
        labels.alarmVerify,
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.byTooltip(labels.dailyToggleReminder), findsNWidgets(5));
      expect(find.textContaining(RegExp(r' (AM|PM)$')), findsNWidgets(5));
      await tester.ensureVisible(find.text(labels.alarmCheck));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
