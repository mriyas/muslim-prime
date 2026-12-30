import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class PrayerGeocoder {
  const PrayerGeocoder({
    this.apiKey = const String.fromEnvironment('GOOGLE_GEOCODING_API_KEY'),
  });

  final String apiKey;
  bool get usesGoogleMaps => apiKey.isNotEmpty;
  bool get available => usesGoogleMaps || Platform.isAndroid;
  static const _channel = MethodChannel('prime/daily');
  static const _timeout = Duration(seconds: 8);

  Future<String?> lookup(Coordinates point, int lang) async {
    if (!available) return null;
    final language = const ['en', 'ml', 'ar'][lang];
    try {
      if (!usesGoogleMaps) {
        return await _channel
            .invokeMethod<String>('placeName', {
              'lat': point.latitude,
              'lon': point.longitude,
              'language': language,
            })
            .timeout(_timeout);
      }

      final uri = Uri.https(
        'geocode.googleapis.com',
        '/v4/geocode/location/${point.latitude},${point.longitude}',
        {'languageCode': language},
      );
      final headers = {
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask':
            'results.addressComponents,results.formattedAddress,results.types',
        if (Platform.isIOS)
          'X-Ios-Bundle-Identifier': 'com.example.muslimPrime',
      };
      if (Platform.isAndroid) {
        final identity = await _channel.invokeMapMethod<String, String>(
          'mapsIdentity',
        );
        if (identity == null) return null;
        headers.addAll(identity);
      }
      final response = await http.get(uri, headers: headers).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body case {'results': List results}) return _placeName(results);
    } on Exception {
      // A network failure or unavailable system geocoder must not block prayer times.
    }
    return null;
  }

  String? _placeName(List<dynamic> results) {
    String? address;
    for (final result in results) {
      if (result is! Map) continue;
      if (result case {'types': List types} when types.contains('plus_code')) {
        continue;
      }
      if (result case {'formattedAddress': String text}
          when text.trim().isNotEmpty) {
        address ??= text.trim();
      }
      final components = result['addressComponents'];
      if (components is! List) continue;
      final names = <String, String>{};
      for (final component in components) {
        if (component case {'longText': String name, 'types': List types}
            when name.trim().isNotEmpty) {
          for (final type in types.whereType<String>()) {
            names.putIfAbsent(type, () => name.trim());
          }
        }
      }
      // Prefer the local area over a house number or the nearest street.
      final area =
          names['neighborhood'] ??
          names['sublocality'] ??
          names['sublocality_level_1'];
      final city =
          names['locality'] ??
          names['postal_town'] ??
          names['administrative_area_level_2'];
      if (area != null || city != null) {
        return {
          ?area,
          ?city,
          ?names['administrative_area_level_1'],
          ?names['country'],
        }.join(', ');
      }
    }
    return address;
  }
}

Future<Coordinates> currentPrayerLocation() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    throw StateError('permission');
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return Coordinates(
    double.parse(pos.latitude.toStringAsFixed(4)),
    double.parse(pos.longitude.toStringAsFixed(4)),
    validate: true,
  );
}
