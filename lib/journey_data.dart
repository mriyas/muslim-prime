import 'dart:convert';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:http/http.dart' as http;

const destinations = <String, (double, double, int)>{
  'Makkah': (21.3891, 39.8579, 180),
  'Madinah': (24.4672, 39.6111, 180),
  'Jeddah': (21.5433, 39.1728, 180),
  'Dubai': (25.2048, 55.2708, 240),
  'Abu Dhabi': (24.4539, 54.3773, 240),
  'Doha': (25.2854, 51.531, 180),
  'Muscat': (23.588, 58.3829, 240),
  'Kochi': (9.9312, 76.2673, 330),
  'Kozhikode': (11.2588, 75.7804, 330),
  'Bengaluru': (12.9716, 77.5946, 330),
  'Mumbai': (19.076, 72.8777, 330),
  'Kuala Lumpur': (3.139, 101.6869, 480),
  'Istanbul': (41.0082, 28.9784, 180),
};

double distanceKm(Coordinates from, Coordinates to) {
  const rad = math.pi / 180;
  final h =
      math.pow(math.sin((to.latitude - from.latitude) * rad / 2), 2) +
      math.cos(from.latitude * rad) *
          math.cos(to.latitude * rad) *
          math.pow(math.sin((to.longitude - from.longitude) * rad / 2), 2);
  return 12742 * math.asin(math.sqrt(h.clamp(0, 1)));
}

class Mosque {
  final String name;
  final Coordinates position;
  final double km;
  Mosque(this.name, this.position, this.km);
}

List<Mosque> parseMosques(
  Map<String, dynamic> body,
  Coordinates point,
  double radius,
  int lang,
) {
  final found = <Mosque>[];
  for (final item in body['elements'] as List) {
    final pos = item['center'] ?? item;
    final lat = pos['lat'], lon = pos['lon'];
    if (lat is! num || lon is! num || lat.abs() > 90 || lon.abs() > 180) {
      continue;
    }
    final location = Coordinates(lat.toDouble(), lon.toDouble());
    final km = distanceKm(point, location);
    if (km > radius) continue;
    final tags = item['tags'] ?? {};
    final name =
        tags[['name:en', 'name:ml', 'name:ar'][lang]] ??
        tags['name'] ??
        tags['name:en'] ??
        '';
    if (name is String) found.add(Mosque(name, location, km));
  }
  found.sort((a, b) => a.km.compareTo(b.km));
  return found.take(30).toList();
}

Future<List<Mosque>> nearbyMosques(
  Coordinates point,
  double radius,
  int lang,
) async {
  // Round before transmission. The extra margin covers the rounding distance.
  final around =
      'around:${(radius * 1000).round() + 100},${point.latitude.toStringAsFixed(3)},${point.longitude.toStringAsFixed(3)}';
  final query =
      '[out:json][timeout:18];(nwr["amenity"="place_of_worship"]["religion"="muslim"]($around);nwr["building"="mosque"]($around););out center;';
  final response = await http
      .post(
        Uri.https('overpass-api.de', '/api/interpreter'),
        headers: {'User-Agent': 'MuslimPrime/1.10 (app.muslimprime.study)'},
        body: {'data': query},
      )
      .timeout(const Duration(seconds: 26));
  if (response.statusCode != 200) throw const FormatException();
  final data =
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  if (data.containsKey('remark')) throw const FormatException();
  return parseMosques(data, point, radius, lang);
}

// A match is a prompt to read the actual label, never a certification decision.
final _terms = [
  RegExp(
    r'\b(?:pork|porcine|lard|porkfat|swine|pig|pigskin|hog|bacon|ham|prosciutto|pancetta)\b|خنزير|പന്നി|പോർക്ക്|ബേക്കൺ',
  ),
  RegExp(
    r'\b(?:alcohol|ethanol|wine|beer|rum|whisky|whiskey|brandy|vodka|liquor|liqueur|sake|spirits|champagne|isopropyl alcohol)\b|كحول|خمر|മദ്യം|ആൽക്കഹോൾ',
  ),
  RegExp(
    r'\b(?:gelatine?s?|gelat[i1l]n[e]?|beef|chicken|lamb|meat|poultry|bovine|duck|turkey|sausage|pepperoni|salami|broth|suet|whey|cheese|lipase|worcestershire|bone broth|rennet|collagen|enzymes?|pepsin|animal fat|tallow|shortening|(?:e|ins)[ .:-]*441)\b|جيلاتين|جلاتين|منفحة|كولاجين|إنزيم|انزيم|لحم|دجاج|جبن|മാംസം|കോഴി|ബീഫ്|ചീസ്|ജെലാറ്റിൻ|ജലാറ്റിൻ|എൻസൈം',
  ),
  RegExp(
    r'\b(?:(?:e|ins)[ .:-]*(?:120|422|47[0-8][a-f]?|48[1-3]|542|57[02]|62[78]|631|635|90[14]|920)|shellac|stearic acid|stearates?|l-cysteine|polysorbate|lecithins?|carmine|cochineal|glycer(?:ol|in|ine)|mono[ -]?(?:and )?diglycerides?|diglycerides?|monoglycerides?|emulsifiers?|flavou?r(?:ing|ing agent)?s?|vanilla extract)\b|مستحلب|جلسرين|جليسرين|نكهة|نكهات|ഗ്ലിസറിൻ|എമൽസിഫയർ',
  ),
];
final _basic = RegExp(
  r'\b(?:waters?|sugar|salt|milk|rice|wheat|flour|corn|maize|oats?|barley|starch|honey|cocoa|butter|eggs?|vanilla|vegetable oil|palm oil|sunflower oil|olive oil|canola oil|coconut|peanuts?|almonds?|soy(?:a)?|beans?|peas|potatoes|tomatoes|spices|pepper|garlic|onion|yeast|citric acid|sodium bicarbonate|glucose|fructose|dextrose|syrup|coffee|tea|dates|apples?|fruit|chocolate|baking soda)\b|ماء|سكر|ملح|حليب|دقيق|قمح|أرز|പാൽ|ഉപ്പ്|പഞ്ചസാര|വെള്ളം|അരി',
);
final _claim = RegExp(
  r'\b(?:(?:no|without|free from|free of|non)[ -]+(?:pork|alcohol|gelatine?|lard|bacon|ham|meat)|(?:pork|alcohol|gelatine?|lard|bacon|ham|meat)[ -]+free)\b',
);
final _codes = RegExp(r'\b(?:e|ins)[ .:-]*[0-9]{3,4}[a-z]?\b');

class LabelReport {
  final List<List<String>> flags;
  final List<String> basics, claims, unknownCodes;
  LabelReport(this.flags, this.basics, this.claims, this.unknownCodes);
  bool get review => flags.any((g) => g.isNotEmpty) || unknownCodes.isNotEmpty;
  bool get recognized => review || basics.isNotEmpty || claims.isNotEmpty;
}

LabelReport analyzeLabel(String raw) {
  final text = raw
      .toLowerCase()
      .replaceAll(RegExp('[ً-ٟـ]'), '')
      .replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => (m[0]!.codeUnitAt(0) - 0x660).toString(),
      )
      .replaceAll(RegExp('[‐‑‒–—]'), '-')
      .replaceAll(RegExp(r'-\s*\n\s*'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAllMapped(
        RegExp(r'\b(e|ins)[ .:-]*([0-9il]{3,4})([a-f]?)\b'),
        (m) => m[0]!.replaceFirst(m[2]!, m[2]!.replaceAll(RegExp('[il]'), '1')),
      );
  List<String> matches(RegExp reg, String input) =>
      reg.allMatches(input).map((m) => m[0]!).toSet().toList();
  final ingredients = text.replaceAll(_claim, ' ');
  final flags = [for (final pattern in _terms) matches(pattern, ingredients)];
  final other = matches(
    _codes,
    ingredients,
  ).where((code) => !flags.any((g) => g.contains(code))).toList();
  return LabelReport(
    flags,
    matches(_basic, ingredients),
    matches(_claim, text),
    other,
  );
}

List<List<String>> ingredientFlags(String raw) => analyzeLabel(raw).flags;
