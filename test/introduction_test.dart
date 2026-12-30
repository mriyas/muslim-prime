import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/introduction.dart';
import 'package:muslim_prime/main.dart';
import 'package:muslim_prime/prayer_location.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Places extends PrayerGeocoder {
  int calls = 0;
  @override
  bool get available => true;

  @override
  Future<String?> lookup(Coordinates point, int lang) async =>
      ++calls == 1 ? null : 'Kochi, Kerala, India';
}

void main() {
  testWidgets('Malayalam, skip and reopen on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'app.locale': 'ar'});
    const app = Prime(download: false, showIntroduction: true);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('In progress'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(2));
    await tester.tap(find.text('മലയാളം'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLanguage.malayalam.strings.coachNext));
    await tester.pumpAndSettle();
    await tester.tap(find.text('പിന്നീട്'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app.locale'), 'ml');
    expect(prefs.containsKey('lat'), isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.byType(Home), findsOneWidget);
    expect(find.text(AppLanguage.malayalam.strings.homeTab), findsOneWidget);
    final picker = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>),
    );
    expect(picker.items!.where((item) => item.enabled), hasLength(2));
  });

  testWidgets('Location is opt-in and can be retried', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var attempts = 0;
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Introduction(
          prefs: prefs,
          language: AppLanguage.english,
          onLanguage: (_) {},
          onDone: () => done = true,
          geocoder: _Places(),
          locate: () async {
            if (++attempts == 1) throw StateError('denied');
            return Coordinates(10.1, 76.3);
          },
        ),
      ),
    );
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(attempts, 0);
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(done, isFalse);
    expect(find.textContaining('permissions'), findsOneWidget);
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('10.1000°, 76.3000°'), findsOneWidget);
    await tester.tap(find.text('Retry place lookup'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Kochi, Kerala, India'), findsOneWidget);
    expect(prefs.containsKey('lat'), isFalse);
    expect(done, isFalse);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(done, isTrue);
    expect(prefs.getBool('showPlaceName'), isTrue);
    expect(prefs.getDouble('lat'), 10.1);
    expect(prefs.getDouble('lon'), 76.3);
    expect(prefs.getBool(Introduction.completionKey), isTrue);
    await tester.pumpWidget(
      const Prime(download: false, showIntroduction: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prayers').last);
    await tester.pumpAndSettle();
    expect(find.text('Kochi, Kerala, India'), findsOneWidget);
  });
}
