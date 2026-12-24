import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/dua_catalog.dart';
import 'package:muslim_prime/languages.dart';
import 'package:muslim_prime/lessons.dart';
import 'package:muslim_prime/localized_content.dart';
import 'package:muslim_prime/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Map<String, dynamic> catalog(String code) =>
      jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
          as Map<String, dynamic>;

  final template = catalog('en');
  for (final locale in AppLanguage.values.where((l) => l.content == null)) {
    final strings = locale.strings;
    test('${locale.code} covers the interface and offline study labels', () {
      final values = catalog(locale.code);
      for (final key in template.keys.where((k) => !k.startsWith('@'))) {
        expect(values[key], isA<String>(), reason: key);
        expect((values[key] as String).trim(), isNotEmpty, reason: key);
      }
      expect(strings.prayerLabels.toSet(), hasLength(6));
      expect(strings.hijriMonths.toSet(), hasLength(12));
      for (final label in [
        for (final lesson in lessons) ...[
          lesson.title,
          lesson.body,
          lesson.question,
        ],
        for (final group in duaGroups) ...[
          group.$2,
          for (final item in group.$3) item.$3,
        ],
        for (final e in examples) e.$2,
      ]) {
        if (label.first.contains(' ')) {
          expect(
            strings.contentLabel(label.first),
            isNot(label.first),
            reason: label.first,
          );
        }
      }
      for (final lesson in lessons) {
        expect(
          lesson.options.first.map(strings.contentLabel).toSet(),
          hasLength(3),
          reason: lesson.id,
        );
      }
    });

    testWidgets(
      '${locale.code} learning, worship, growth, travel and fasting',
      (tester) async {
        tester.view.physicalSize = const Size(340, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'app.locale': locale.code,
          'ramadan.mode': 2,
        });
        await tester.pumpWidget(const Prime(download: false));
        await tester.pumpAndSettle();
        Future<void> tap(String text) async {
          final target = find.text(text);
          if (target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              target,
              180,
              scrollable: find.byType(Scrollable).first,
              maxScrolls: 14,
            );
          }
          await tester.ensureVisible(target.first);
          await tester.pumpAndSettle();
          await tester.tap(target.first);
          await tester.pumpAndSettle();
        }

        Future<void> back() async {
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }

        await tap(strings.spiritualGrowth);
        expect(find.text(strings.growthJournal), findsWidgets);
        await back();
        await tap(strings.learn);
        await tap(strings.learningStartLearning);
        expect(
          find.text(strings.contentLabel(lessons.first.question.first)),
          findsWidgets,
        );
        await tap(strings.contentLabel(lessons.first.options.first.first));
        expect(
          (await SharedPreferences.getInstance()).getStringList(
            'learn.completed',
          ),
          ['kind'],
        );
        await back();
        await tap(strings.worshipNamazPurification);
        await tap(strings.fiqhFiqhFasting);
        await tap(strings.fiqhRamadanFasting);
        expect(find.text(strings.fiqhWhatInvalidatesIt), findsWidgets);
        await back();
        await back();
        await back();
        await tap(strings.fastingGiving);
        await tap(strings.ramadanZakat);
        await tap(strings.ramadanCharity);
        await back();
        await tap(strings.travelPilgrimage);
        await tester.tap(find.byIcon(Icons.document_scanner_outlined).first);
        await tester.pumpAndSettle();
        expect(find.text(strings.journeyOnDeviceReading), findsWidgets);
      },
    );
  }
}
