import 'dart:convert';

import 'package:flutter/services.dart';

import 'app_language.dart';
import 'corpus.dart' show VerseLink;

class DivineName {
  DivineName(this.number, Map<String, dynamic> data)
    : arabic = data['arabic'],
      latin = data['latin'],
      meanings = [data['en'], data['ml'], data['ar']],
      related = data['related'],
      verses = [
        for (final row in data['verses']) VerseLink(List<int>.from(row)),
      ];

  final int number;
  final String arabic, latin;
  final List<String> meanings;
  final bool related;
  final List<VerseLink> verses;
  String get audio => 'assets/names/$number.mp3';
  String meaning(AppLanguage language) => meanings[language.contentIndex];

  late final _keywords = [arabic, latin, ...meanings].map(_searchKey).toList();
  bool matches(String query) {
    final key = _searchKey(query);
    final index = int.tryParse(key);
    if (index != null) return index == number;
    return _keywords.any((word) => word.contains(key));
  }
}

String _searchKey(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[’'‘ʿـ\u064b-\u065f\u0670]"), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ā', 'a')
    .replaceAll('ū', 'u')
    .replaceAll('ī', 'i')
    .replaceAll('ḥ', 'h')
    .replaceAll('ṣ', 's')
    .replaceAll('ḍ', 'd')
    .replaceAll('ṭ', 't')
    .replaceAll('ẓ', 'z')
    .replaceAll('ee', 'i')
    .replaceAll('aa', 'a')
    .replaceAll('oo', 'u')
    .replaceAll(RegExp(r'[-\s]'), '')
    .replaceAllMapped(
      RegExp('[٠-٩۰-۹]'),
      (match) => (match[0]!.codeUnitAt(0) & 15).toString(),
    );

Future<List<DivineName>> loadNames() async {
  final raw = await rootBundle.load('assets/names/catalog.json');
  final data = jsonDecode(utf8.decode(Uint8List.sublistView(raw))) as List;
  return [for (int i = 0; i < data.length; i++) DivineName(i + 1, data[i])];
}
