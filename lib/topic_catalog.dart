import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_language.dart';
import 'corpus.dart' show VerseLink;

String _fold(String text) => text
    .toLowerCase()
    .replaceAll(
      RegExp(
        r"['’‘ʿʾـ\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u200c\u200d\u093c]",
      ),
      '',
    )
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(RegExp('[ىی]'), 'ي')
    .replaceAll('ک', 'ك')
    .replaceAll('ā', 'a')
    .replaceAll('ī', 'i')
    .replaceAll('ū', 'u')
    .replaceAll('ḥ', 'h')
    .replaceAll('ṣ', 's')
    .replaceAll(RegExp(r'[-(),،·\s]+'), ' ')
    .trim();

class TopicGroup {
  TopicGroup(this.titles, this.topics);
  final Map<String, String> titles;
  final List<QuranTopic> topics;
  String title(AppLanguage language) => titles[language.code]!;
}

class QuranTopic {
  QuranTopic(this.key, this.titles, this._keywords, this._rows);
  final String key;
  final Map<String, String> titles;
  final String _keywords;
  final List _rows;

  String title(AppLanguage language) => titles[language.code]!;
  int get count => _rows.length;
  late final verses = [for (final row in _rows) VerseLink(List<int>.from(row))];
  late final _search = _fold([key, ...titles.values, _keywords].join(' '));
  static bool Function(QuranTopic) filter(String query) {
    final key = _fold(query);
    if (key.isEmpty) return (_) => true;
    final tokens = key.split(' ');
    return (topic) => tokens.every(topic._search.contains);
  }
}

Future<List<TopicGroup>> loadTopics() async {
  Future<dynamic> asset(String name) async {
    final bytes = await rootBundle.load('assets/topics/$name.json');
    return jsonDecode(utf8.decode(Uint8List.sublistView(bytes)));
  }

  final groups = await asset('index') as List;
  final verses = await asset('verses') as Map;
  return [
    for (final group in groups)
      TopicGroup(Map<String, String>.from(group['title']), [
        for (final topic in group['topics'])
          QuranTopic(
            topic['key'],
            Map<String, String>.from(topic['title']),
            "${topic['aliases'] ?? ''} ${verses[topic['key']]['forms']}",
            verses[topic['key']]['links'],
          ),
      ]),
  ];
}

/// Study languages already have their translations in Passage. Other languages
/// use a separate QuranEnc edition, without changing the study/voice slots.
class TopicEdition {
  const TopicEdition(this.version, [this._rows]);
  final String version;
  final List? _rows;

  ({String text, String footnotes})? meaning(int id) {
    final row = _rows?[id - 1];
    if (row == null) return null;
    return (text: row[0] as String, footnotes: row[1] as String? ?? '');
  }

  static Future<TopicEdition> load(AppLanguage language) async {
    switch (language.content) {
      case ContentLanguage.en:
        return const TopicEdition('1.0.22');
      case ContentLanguage.ml:
        return const TopicEdition('1.0.3');
      case ContentLanguage.ar:
        return const TopicEdition('1.0.1');
      case null:
        final bytes = await rootBundle.load(
          'assets/topics/${language.code}.gz',
        );
        return compute(decode, Uint8List.sublistView(bytes));
    }
  }

  static TopicEdition decode(Uint8List bytes) {
    final data = jsonDecode(utf8.decode(gzip.decode(bytes)));
    return TopicEdition(data['version'], data['rows']);
  }
}
