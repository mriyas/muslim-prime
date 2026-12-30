import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/daily.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/tasbeeh.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> store([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Upgrade keeps an unlabeled running count and its goal without dating it',
    () async {
      final prefs = await store({'count': 127, 'goal': 99});
      final counter = Tasbeeh(prefs);
      expect(counter.selected, Tasbeeh.free);
      expect(
        (counter.count, counter.goal, counter.progress, counter.round),
        (127, 99, 28, 2),
      );
      expect(counter.dailyProgress, 0);
      counter.increment();
      counter.selected = Dhikr.hamd.name;
      counter.setGoal(10);
      expect(counter.count, 0);
      counter.increment();
      await counter.save();
      final restored = Tasbeeh(prefs);
      expect(
        (restored.phrase, restored.count, restored.goal),
        (Dhikr.hamd, 1, 10),
      );
      restored.selected = Tasbeeh.free;
      expect((restored.count, restored.goal), (128, 99));
      restored.reset();
      await restored.save();
      expect(Tasbeeh(prefs).count, 0);
      expect((restored.dailyProgress, restored.lifetime), (2, 129));
    },
  );

  test('Every guided sequence advances, stops, resumes and undoes across boundaries', () async {
    for (final seq in TasbeehSequence.values) {
      final prefs = await store();
      var c = Tasbeeh(prefs)..selected = seq.name;
      for (final (index, (phrase, goal)) in seq.steps.indexed) {
        expect(
          (c.step, c.phrase, c.goal, c.progress),
          (index, phrase, goal, 0),
        );
        for (var i = 1; i <= goal; i++) {
          expect(c.increment(), i == goal);
        }
        await c.save();
        c = Tasbeeh(prefs);
        expect(c.dayCount(c.today, phrase.name), goal);
        c.undo();
        expect((c.step, c.phrase, c.progress), (index, phrase, goal - 1));
        expect(c.dayCount(c.today, phrase.name), goal - 1);
        expect(c.completed, 0);
        c.increment();
      }
      expect(c.finished, isTrue);
      c.increment();
      expect((c.count, c.lifetime, c.completed), (seq.total, seq.total, 1));
      c.reset();
      c.undo();
      expect((c.count, c.dailyProgress, c.completed), (0, seq.total, 1));
    }
  });

  test(
    'Undo affects the correct day and sequence after midnight and reset',
    () async {
      final prefs = await store();
      final day = DateTime(2026, 12, 31, 23, 59);
      final date = tasbeehDay(day);
      final c = Tasbeeh(prefs)..dailyPhrase = Dhikr.subhan.name;
      withClock(Clock.fixed(day), () {
        for (int i = 0; i < 33; i++) {
          c.increment();
        }
        expect(c.dailyProgress, 33);
      });
      await c.save();
      withClock(Clock.fixed(DateTime(2027, 1, 1)), () {
        final restored = Tasbeeh(prefs);
        expect(restored.dailyProgress, 0);
        restored.increment();
        restored.selected = Dhikr.subhan.name;
        restored.increment();
        restored.reset();
        restored.selected = TasbeehSequence.salah.name;
        restored.undo();
        restored.undo();
        expect(restored.dayCount(date), 32);
        expect(restored.dayCount(date + 1), 1);
        expect(
          (restored.progress, restored.dailyProgress, restored.lifetime),
          (32, 1, 33),
        );
      });
    },
  );

  test('Unlimited, custom and repeating goals remain separate', () async {
    final prefs = await store();
    final c = Tasbeeh(prefs)..addPhrase('  ذِكْر  ', 0);
    final id = c.selected;
    for (int i = 0; i < 205; i++) {
      expect(c.increment(), isFalse);
    }
    expect((c.count, c.progress, c.round), (205, 205, 1));
    c.setGoal(103);
    expect(c.increment(), isTrue);
    expect((c.progress, c.round), (103, 2));
    c.increment();
    expect((c.progress, c.round), (1, 3));
    c.dailyPhrase = id;
    await c.save();
    final saved = Tasbeeh(prefs);
    expect(saved.custom[id], 'ذِكْر');
    expect(saved.goal, 103);
    saved.removePhrase(id);
    expect(saved.dailyPhrase, isNull);
    expect(
      (saved.selected, saved.count, saved.lifetime),
      (Tasbeeh.free, 0, 207),
    );
  });

  Future<SharedPreferences> render(
    WidgetTester t, {
    AppLanguage lang = AppLanguage.english,
    Size size = const Size(390, 844),
    TasbeehSequence seq = TasbeehSequence.salah,
    int taps = 0,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final prefs = await store();
    final c = Tasbeeh(prefs)..selected = seq.name;
    for (int i = 0; i < taps; i++) {
      c.increment();
    }
    await c.save();
    await t.pumpWidget(
      MaterialApp(
        locale: lang.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TasbeehScreen(prefs),
      ),
    );
    await t.pumpAndSettle();
    return prefs;
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  const button = Key('tasbeeh.tap');

  testWidgets('Large text keeps three-digit daily totals visible on rotation', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await render(t, size: const Size(780, 360), taps: 100);
    t.view.physicalSize = const Size(320, 640);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await tap(t, find.text('Goal reached'));
    expect(find.text('Today · 100'), findsOneWidget);
  });

  testWidgets(
    'Switch variants, count, undo and confirm reset without losing totals',
    (t) async {
      final prefs = await render(t);
      await tap(t, find.text('All'));
      await tap(t, find.text('10 · 10 · 10'));
      for (int i = 0; i < 10; i++) {
        await t.tap(find.byKey(button));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.text('10 / 30'), findsOneWidget);
      expect(Tasbeeh(prefs).phrase, Dhikr.hamd);
      await tap(t, find.byTooltip('Undo'));
      expect(Tasbeeh(prefs).progress, 9);
      await tap(t, find.byTooltip('Reset'));
      await tap(t, find.text('Cancel'));
      expect(Tasbeeh(prefs).count, 9);
      await tap(t, find.byTooltip('Reset'));
      await tap(t, find.text('Reset'));
      expect((Tasbeeh(prefs).count, Tasbeeh(prefs).dailyProgress), (0, 9));
    },
  );

  testWidgets(
    'Full screen, feedback settings, shortcuts and explicit restart',
    (t) async {
      final prefs = await render(t, taps: 99);
      await tap(t, find.byTooltip('Sound'));
      await tap(t, find.byTooltip('Vibration'));
      expect((Tasbeeh(prefs).sound, Tasbeeh(prefs).vibration), (true, false));
      await tap(t, find.byTooltip('Full screen'));
      await t.tapAt(const Offset(8, 350));
      await t.pumpAndSettle();
      expect(find.text('Sequence complete'), findsOneWidget);
      await t.tap(find.byKey(button), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(Tasbeeh(prefs).count, 100);
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.pumpAndSettle();
      expect(Tasbeeh(prefs).count, 99);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pumpAndSettle();
      await tap(t, find.text('Start again'));
      expect((Tasbeeh(prefs).count, Tasbeeh(prefs).completed), (0, 1));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byTooltip('Full screen'), findsOneWidget);
    },
  );

  testWidgets(
    'Personal phrases, editable goals, daily progress and milestones',
    (t) async {
      final prefs = await render(t);
      await tap(t, find.text('All'));
      await tap(t, find.byTooltip('Add a dhikr'));
      await t.enterText(find.byType(TextField).first, 'My phrase');
      await t.enterText(find.byType(TextField).last, '2');
      await tap(t, find.text('Save'));
      expect(Tasbeeh(prefs).goal, 2);
      await tap(t, find.byKey(button));
      await tap(t, find.byKey(button));
      expect(find.text('Goal reached'), findsOneWidget);
      await tap(t, find.text('Goal · 2'));
      await tap(t, find.text('No limit'));
      await tap(t, find.text('Save'));
      expect((Tasbeeh(prefs).count, Tasbeeh(prefs).goal), (2, 0));
      await tap(t, find.text('Daily goal'));
      expect(find.text('Milestones'), findsOneWidget);
      await tap(t, find.text('Daily goal').last);
      await tap(t, find.text('33'));
      await tap(t, find.text('Save'));
      expect(Tasbeeh(prefs).dailyGoal, 33);
    },
  );

  for (final lang in AppLanguage.values) {
    testWidgets('Small display and long dhikr in ${lang.code}', (t) async {
      await render(
        t,
        lang: lang,
        size: const Size(320, 640),
        seq: TasbeehSequence.morning,
      );
      await tap(t, find.byKey(button));
      await tap(t, find.byTooltip(lang.strings.devotionsUndo));
      await tap(t, find.text(lang.strings.tasAll));
      await tap(t, find.text(lang.strings.tasSleep));
      expect(find.text(lang.strings.tasStep(1, 3)), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
