import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (var l = 0; l < 3; l++) {
    testWidgets('Illustrated worship in language $l', (tester) async {
      tester.view.physicalSize = const Size(340, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'lang': l, 'ramadan.mode': 2});
      await tester.pumpWidget(const Prime(download: false));
      await tester.pumpAndSettle();
      Future<void> tap(String name) async {
        if (find.text(name).evaluate().isEmpty) {
          final up = [
            'Fiqh & fasting',
            'ഫിഖ്ഹും നോമ്പും',
            'الفقه والصيام',
            'Missed the first sitting',
          ].contains(name);
          await tester.scrollUntilVisible(
            find.text(name),
            up ? -200 : 200,
            scrollable: find.byType(Scrollable).first,
            maxScrolls: 10,
          );
        }
        final f = find.text(name).first;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(['Learn', 'പഠനം', 'تعلّم'][l]);
      await tap(
        ['Namaz & purification', 'നമസ്കാരവും ശുദ്ധിയും', 'الصلاة والطهارة'][l],
      );
      final help = [
        'Sujood, Masbooq & mistakes',
        'സുജൂദ്, മസ്ബൂഖ്, പിഴവുകൾ',
        'السجود والمسبوق والأخطاء',
      ][l];
      await tap(help);
      await tap(['Outside Namaz', 'നമസ്കാരത്തിന് പുറത്ത്', 'خارج الصلاة'][l]);
      expect(find.text(['Shafi‘i', 'ശാഫിഈ', 'الشافعي'][l]), findsOneWidget);
      await tap(['Next', 'അടുത്തത്', 'التالي'][l]);
      await tap(['Next', 'അടുത്തത്', 'التالي'][l]);
      expect(find.text('اللَّهُ أَكْبَرُ'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(
        [
          'Masbooq · All five prayers',
          'മസ്ബൂഖ് · അഞ്ചു നമസ്കാരങ്ങൾ',
          'المسبوق · الصلوات الخمس',
        ][l],
      );
      await tap('2');
      await tap(
        ['I missed this Rukoo', 'ഈ റുകൂഅ് ലഭിച്ചില്ല', 'فاتني هذا الركوع'][l],
      );
      await tap(['Step by step', 'ഘട്ടം ഘട്ടമായി', 'خطوة بخطوة'][l]);
      expect(
        find.text(
          [
            '0 caught · 2 to complete',
            '0 ലഭിച്ചു · 2 ബാക്കി',
            'أدركت 0 · بقي 2',
          ][l],
        ),
        findsOneWidget,
      );
      for (int j = 0; j < 3; j++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tap(['Fiqh & fasting', 'ഫിഖ്ഹും നോമ്പും', 'الفقه والصيام'][l]);
      await tap(['Ramadan fasting', 'റമദാൻ നോമ്പ്', 'صيام رمضان'][l]);
      expect(
        find.text(
          ['What invalidates it?', 'അസാധുവാക്കുന്ന കാര്യങ്ങൾ', 'المبطلات'][l],
        ),
        findsOneWidget,
      );
      for (final (index, schools) in [
        ['Hanafi', 'ഹനഫി', 'الحنفي'],
        ['Maliki', 'മാലികി', 'المالكي'],
        ['Hanbali', 'ഹൻബലി', 'الحنبلي'],
        ['Shafi‘i', 'ശാഫിഈ', 'الشافعي'],
      ].indexed) {
        await tester.ensureVisible(find.widgetWithText(ChoiceChip, schools[l]));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceChip, schools[l]));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            [
              'Nur al-Idah',
              'al-Akhdari',
              'Zad al-Mustaqniʿ',
              'Safinat al-Naja',
            ][index],
          ),
          findsOneWidget,
        );
        if (l == 0) {
          expect(
            find.textContaining(
              [
                'midpoint',
                'uninterrupted Ramadan',
                'wet cupping',
                'Each night after sunset',
              ][index],
            ),
            findsOneWidget,
          );
        }
      }
      expect(
        (await SharedPreferences.getInstance()).getString('worship.school'),
        isNull,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(
        [
          'More prayers & Qunoot',
          'മറ്റു നമസ്കാരങ്ങളും ഖുനൂത്തും',
          'صلوات أخرى والقنوت',
        ][l],
      );
      await tap(
        [
          'Qunoot · Fajr & Witr',
          'ഖുനൂത്ത് · സുബ്ഹും വിത്റും',
          'القنوت · الفجر والوتر',
        ][l],
      );
      expect(find.textContaining('اهْدِنِي'), findsOneWidget);
      for (int j = 0; j < 2; j++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tap(['Fajr · 2', 'സുബ്ഹ് · 2', 'الفجر · 2'][l]);
      final next = ['Next', 'അടുത്തത്', 'التالي'][l];
      await tap(next);
      expect(find.text('اللَّهُ أَكْبَرُ'), findsOneWidget);
      await tap(next);
      await tap(next);
      await tap(next);
      expect(
        find.text(
          [
            'Rakʿah 1 · Al-Fatihah',
            'റക്അത്ത് 1 · ഫാതിഹ',
            'الركعة 1 · الفاتحة',
          ][l],
        ),
        findsOneWidget,
      );
      if (l == 0) {
        int prostrations = 0;
        int qunoot = 0;
        bool afterRise = false;
        bool afterQunoot = false;
        for (
          int i = 0;
          i < 24 && find.text('Next').evaluate().isNotEmpty;
          i++
        ) {
          if (afterQunoot) {
            expect(find.text('Rakʿah 2 · Sujood 1'), findsOneWidget);
          }
          afterQunoot = find
              .textContaining('Fajr Qunoot')
              .evaluate()
              .isNotEmpty;
          if (afterQunoot) {
            expect(afterRise, isTrue);
            qunoot++;
          }
          afterRise = find.text('Iʿtidal').evaluate().isNotEmpty;
          if (find.textContaining('· Sujood').evaluate().isNotEmpty) {
            prostrations++;
          }
          await tap('Next');
        }
        expect(prostrations, 4);
        expect(qunoot, 1);
        await tap('Finish');
        for (final name in [
          'Dhuhr · 4',
          'Asr · 4',
          'Maghrib · 3',
          'Isha · 4',
        ]) {
          await tap(name);
          expect(
            find.text('1 / ${name.endsWith('3') ? 32 : 39}'),
            findsOneWidget,
          );
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        await tap('Janazah');
        expect(find.text('Janazah · Shafi‘i example'), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        var current = 'Overview';
        for (final choice in ['Shafi‘i', 'Maliki', 'Hanbali', 'Hanafi']) {
          await tester.scrollUntilVisible(
            find.text(current),
            -260,
            scrollable: find.byType(Scrollable).first,
          );
          await tap(current);
          await tap(choice);
          current = choice;
          await tap(help);
          expect(find.text(choice), findsOneWidget);
          expect(find.byType(ChoiceChip), findsNothing);
          await tap('Missed the first sitting');
          await tap('Next');
          expect(
            find.text(
              choice == 'Hanafi' ? 'One Salam to the right' : 'Before Salam',
            ),
            findsOneWidget,
          );
          for (final action in [
            'First prostration',
            'Sit between them',
            'Second prostration',
            'Return to sitting',
          ]) {
            await tap('Next');
            expect(find.text(action), findsOneWidget);
          }
          await tap('Finish');
          await tap('Three or four rakʿahs?');
          await tap('Next');
          await tap('Next');
          if (choice == 'Hanafi') {
            await tap('Next');
          }
          expect(
            find.text(
              choice == 'Maliki'
                  ? 'After Salam · Baʿdi'
                  : choice == 'Hanafi'
                  ? 'One Salam to the right'
                  : 'Before Salam',
            ),
            findsOneWidget,
          );
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tap('Outside Namaz');
          for (int n = 0; n < (choice == 'Shafi‘i' ? 4 : 3); n++) {
            await tap('Next');
          }
          expect(
            find.textContaining(
              choice == 'Hanafi' || choice == 'Maliki'
                  ? 'without tashahhud or Salam'
                  : 'give Salam without tashahhud',
            ),
            findsOneWidget,
          );
          await tap('Finish');
          await tap('Masbooq · All five prayers');
          await tap('Fajr · 2');
          await tap('Dhuhr · 4');
          await tap('3');
          await tap('Step by step');
          expect(find.text('2 caught · 2 to complete'), findsOneWidget);
          expect(find.text(choice), findsOneWidget);
          for (int n = 0; n < 4; n++) {
            await tap('Next');
          }
          expect(find.text('What remains?'), findsOneWidget);
          await tap('Next');
          expect(find.text('On your own · 1 of 2'), findsOneWidget);
          await tap('Next');
          await tap('Next');
          expect(
            find.textContaining(
              choice == 'Shafi‘i'
                  ? 'missed the extra surah'
                  : 'Recite a short surah',
            ),
            findsOneWidget,
          );
          for (int n = 0; n < 2; n++) {
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
          }
          await tester.scrollUntilVisible(
            find.text('Missed Fajr Qunoot'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tap('Missed Fajr Qunoot');
          await tap('Next');
          expect(
            find.text(
              choice == 'Shafi‘i' ? 'Continue Fajr' : 'Finish normally',
            ),
            findsOneWidget,
          );
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tap('Fiqh & fasting');
          expect(find.text('$choice · Fiqh'), findsOneWidget);
          expect(find.byType(ChoiceChip), findsNothing);
          for (final topic in ['Namaz', 'Wudu', 'Ghusl', 'Ramadan fasting']) {
            await tap(topic);
            for (final label in [
              'Sharth · Conditions',
              'Farl · Essentials',
              'Sunnah · Recommended',
              'What invalidates it?',
            ]) {
              expect(find.text(label), findsOneWidget);
            }
            if (topic == 'Wudu') {
              expect(
                find.textContaining(
                  {
                    'Shafi‘i': 'part of the head',
                    'Hanafi': 'one quarter',
                    'Maliki': 'Seven essentials',
                    'Hanbali': 'camel meat',
                  }[choice]!,
                ),
                findsOneWidget,
              );
            }
            await tap(topic);
          }
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tap('Fajr · 2');
          await tester.tap(find.byIcon(Icons.format_list_numbered));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Rakʿah 2 · Sujood 1'),
            180,
            scrollable: find
                .descendant(
                  of: find.byType(BottomSheet),
                  matching: find.byType(Scrollable),
                )
                .last,
          );
          final items = tester
              .widgetList<ListTile>(find.byType(ListTile))
              .map((e) => (e.title as Text).data)
              .toList();
          final q = items.indexOf('Fajr Qunoot · $choice');
          if (choice == 'Shafi‘i') {
            expect(q, items.indexOf('Rakʿah 2 · Sujood 1') - 1);
          } else if (choice == 'Maliki') {
            expect(q, items.indexOf('Rakʿah 2 · Rukoo') - 1);
          } else {
            expect(items.any((e) => e!.contains('Fajr Qunoot')), isFalse);
          }
          Navigator.pop(tester.element(find.byType(BottomSheet)));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tap('Namaz & purification');
        expect(find.text('Hanafi'), findsOneWidget);
        expect(
          (await SharedPreferences.getInstance()).getString('worship.school'),
          'hanafi',
        );
        await tester.scrollUntilVisible(
          find.text('Wudu'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tap('Wudu');
        for (int n = 0; n < 4; n++) {
          await tap('Next');
        }
        expect(find.textContaining('quarter'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
