import 'dart:async';
import 'dart:convert';

import 'package:adhan/adhan.dart';
import 'package:clock/clock.dart' show Clock, withClock;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:muslim_prime/daily.dart';
import 'package:muslim_prime/prayer_location.dart';
import 'package:muslim_prime/prayers.dart';
import 'package:muslim_prime/sky.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Geocoder extends PrayerGeocoder {
  _Geocoder(this.resolve) : super(apiKey: 'test');
  final Future<String?> Function(Coordinates, int) resolve;

  @override
  Future<String?> lookup(Coordinates point, int lang) => resolve(point, lang);
}

class _PositionSource extends GeolocatorPlatform {
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: 9.93121,
    longitude: 76.26734,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

Future<void> openApp(
  WidgetTester tester,
  PrayerGeocoder geocoder, {
  int lang = 0,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: lang == 2 ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: Daily(
        lang: lang,
        study: const SizedBox(),
        corpus: null,
        geocoder: geocoder,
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
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label).first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Prayer card follows the next prayer through overnight rollover',
    (tester) async {
      final day = DateTime(2026, 3, 20);
      final longitude = day.timeZoneOffset.inMinutes / 4;
      final times = Schedule(
        Coordinates(0, longitude),
        methods.keys.first,
        false,
      ).times(day);
      SharedPreferences.setMockInitialValues({'lat': 0.0, 'lon': longitude});
      var now = times.first.subtract(const Duration(minutes: 5));
      await withClock(Clock(() => now), () async {
        await openApp(tester, _Geocoder((_, _) async => null), lang: 2);
        const scenes = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha', 'fajr'];
        for (final (i, name) in scenes.indexed) {
          if (i > 0) {
            now = times[obligations[i - 1]];
            await tester.pump(const Duration(seconds: 1));
          }
          final scene = find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter is Skyline,
          );
          final painter = tester.widget<CustomPaint>(scene).painter as Skyline;
          expect(painter.scene.name, name);
          expect(painter.flip, isTrue);
        }
      });
      await tester.pumpWidget(const SizedBox());
    },
  );

  const google = PrayerGeocoder(apiKey: 'test');
  final point = Coordinates(9.9312, 76.2673);
  test(
    'Google reverse geocodes in the app language and picks the named area',
    () async {
      final result = await http.runWithClient(
        () => google.lookup(point, 1),
        () => MockClient((request) async {
          expect(request.url.scheme, 'https');
          expect(request.url.host, 'geocode.googleapis.com');
          expect(request.url.path, '/v4/geocode/location/9.9312,76.2673');
          expect(request.url.queryParameters, {'languageCode': 'ml'});
          expect(request.headers['X-Goog-Api-Key'], 'test');
          expect(request.url.toString(), isNot(contains('test')));
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'results': [
                  {
                    'types': ['plus_code'],
                    'formattedAddress': 'CWC7+RV',
                  },
                  {
                    'formattedAddress': '123 Example Street',
                    'addressComponents': [
                      {
                        'types': ['street_number'],
                        'longText': '123',
                      },
                      {
                        'types': ['sublocality', 'political'],
                        'longText': 'ഫോർട്ട് കൊച്ചി',
                      },
                      {
                        'types': ['locality'],
                        'longText': 'കൊച്ചി',
                      },
                      {
                        'types': ['administrative_area_level_1'],
                        'longText': 'കേരളം',
                      },
                      {
                        'types': ['country'],
                        'longText': 'ഇന്ത്യ',
                      },
                    ],
                  },
                ],
              }),
            ),
            200,
          );
        }),
      );
      expect(result, 'ഫോർട്ട് കൊച്ചി, കൊച്ചി, കേരളം, ഇന്ത്യ');
    },
  );

  test(
    'Google can return an address, no match, a failure or malformed data',
    () async {
      Future<String?> lookup(String body, int status) => http.runWithClient(
        () => google.lookup(point, 2),
        () => MockClient((request) async {
          expect(request.url.queryParameters['languageCode'], 'ar');
          return http.Response(body, status);
        }),
      );
      expect(
        await lookup('{"results":[{"formattedAddress":"Kochi"}]}', 200),
        'Kochi',
      );
      expect(await lookup('{"results":[]}', 200), isNull);
      expect(await lookup('{"results":[null,{}]}', 200), isNull);
      expect(await lookup('denied', 403), isNull);
      expect(await lookup('invalid', 200), isNull);
    },
  );

  testWidgets('GPS previews the name and reuses the fix in Prayers and Qibla', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final original = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = _PositionSource();
    addTearDown(() => GeolocatorPlatform.instance = original);
    var calls = 0;
    await openApp(
      tester,
      _Geocoder((point, lang) async {
        calls++;
        expect((point.latitude, point.longitude, lang), (9.9312, 76.2673, 0));
        return 'Kochi, Kerala, India';
      }),
    );
    await tap(tester, 'Set location');
    await tap(tester, 'Use my location');
    expect(find.text('Kochi, Kerala, India'), findsOneWidget);
    expect(find.text('Google Maps'), findsOneWidget);
    expect(find.text('Latitude'), findsNothing);
    await tap(tester, 'Save');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('lat'), 9.9312);
    expect(prefs.getDouble('lon'), 76.2673);
    expect(prefs.getBool('showPlaceName'), isTrue);
    await tap(tester, 'Qibla');
    expect(find.text('Kochi, Kerala, India'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Prayers');
    expect(find.text('Kochi, Kerala, India'), findsOneWidget);
    expect(calls, 1);
  });

  testWidgets(
    'Saved coordinates default to place names and failed lookups can retry',
    (tester) async {
      SharedPreferences.setMockInitialValues({'lat': 25.2, 'lon': 55.27});
      var calls = 0;
      await openApp(
        tester,
        _Geocoder((_, _) async => ++calls == 1 ? null : 'Dubai'),
      );
      await tap(tester, 'Prayers');
      expect(calls, 1);
      await tap(tester, '25.200°, 55.270°');
      final toggle = find.widgetWithText(SwitchListTile, 'Show place name');
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(find.text('25.200°, 55.270°'), findsOneWidget);
      await tap(tester, 'Retry place lookup');
      expect(find.text('Dubai'), findsOneWidget);
      await tap(tester, 'Save');
      expect(find.text('Dubai'), findsOneWidget);
      await tap(tester, 'Dubai');
      await tap(tester, 'Clear location and alerts');
      expect(find.text('Dubai'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('lat'), isFalse);
      expect(prefs.containsKey('showPlaceName'), isFalse);
      expect(calls, 2);
    },
  );

  testWidgets('A saved off choice prevents place lookups after restart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lat': 25.2,
      'lon': 55.27,
      'showPlaceName': false,
    });
    var calls = 0;
    await openApp(
      tester,
      _Geocoder((_, _) async {
        calls++;
        return 'Dubai';
      }),
    );
    await tap(tester, 'Prayers');
    await tap(tester, '25.200°, 55.270°');
    final toggle = find.widgetWithText(SwitchListTile, 'Show place name');
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tap(tester, 'Save');
    expect(find.text('25.200°, 55.270°'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets(
    'Changing language refreshes the saved name and supports Arabic settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'lat': 25.2,
        'lon': 55.27,
        'showPlaceName': true,
      });
      final requests = <int>[];
      final geocoder = _Geocoder((_, lang) async {
        requests.add(lang);
        return lang == 2
            ? 'وسط مدينة دبي، دبي، الإمارات العربية المتحدة'
            : 'Downtown Dubai';
      });
      await openApp(tester, geocoder);
      await tap(tester, 'Prayers');
      expect(find.text('Downtown Dubai'), findsOneWidget);
      await openApp(tester, geocoder, lang: 2);
      expect(find.text('Downtown Dubai'), findsNothing);
      await tap(tester, 'وسط مدينة دبي، دبي، الإمارات العربية المتحدة');
      expect(find.text('عرض اسم المكان'), findsOneWidget);
      await tap(tester, 'عرض اسم المكان');
      await tap(tester, 'حفظ');
      expect(find.text('25.200°, 55.270°'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool('showPlaceName'),
        isFalse,
      );
      expect(requests, [0, 2]);
    },
  );

  testWidgets(
    'Editing a saved location ignores a late response for the old point',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'lat': 25.2,
        'lon': 55.27,
        'showPlaceName': true,
      });
      final old = Completer<String?>();
      final calls = <double>[];
      await openApp(
        tester,
        _Geocoder((point, _) {
          calls.add(point.latitude);
          return point.latitude == 25.2 ? old.future : Future.value('Kochi');
        }),
      );
      expect(calls, isEmpty);
      await tap(tester, 'Prayers');
      await tap(tester, 'Finding place…');
      await tester.tap(find.byTooltip('Edit coordinates'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '91');
      await tap(tester, 'Preview place name');
      expect(find.text('Enter valid coordinates'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '9.9312');
      await tester.enterText(find.byType(TextField).last, '76.2673');
      await tap(tester, 'Preview place name');
      expect(find.text('Kochi'), findsOneWidget);
      await tap(tester, 'Save');
      old.complete('Dubai');
      await tester.pumpAndSettle();
      expect(find.text('Kochi'), findsOneWidget);
      expect(find.text('Dubai'), findsNothing);
      expect(calls, [25.2, 9.9312]);
    },
  );
}
