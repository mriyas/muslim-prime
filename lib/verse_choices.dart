import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app_theme.dart';
import 'corpus.dart';
import 'l10n/generated/app_localizations.dart';
import 'quran_data.dart';
import 'recitation.dart';
import 'verse_frames.dart';

/// A comma-separated list of references or inclusive ranges, in reading order.
/// An abbreviated end (2:253-256) inherits the first chapter.
List<int> parseAyahs(String input) {
  final ids = <int>{};
  int checked(int chapter, int number) {
    if (chapter < 1 ||
        chapter > 114 ||
        number < 1 ||
        number > surahStarts[chapter] - surahStarts[chapter - 1]) {
      throw const FormatException();
    }
    return surahStarts[chapter - 1] + number - 1;
  }

  for (final part in input.split(RegExp('[,،]'))) {
    final match = RegExp(
      r'^(\d{1,3}):(\d{1,3})(?:[-–](?:(\d{1,3}):)?(\d{1,3}))?$',
    ).firstMatch(part.replaceAll(RegExp(r'\s+'), ''));
    if (match == null) throw const FormatException();
    final chapter = int.parse(match[1]!);
    final first = checked(chapter, int.parse(match[2]!));
    final last = match[4] == null
        ? first
        : checked(int.parse(match[3] ?? match[1]!), int.parse(match[4]!));
    if (last < first) throw const FormatException();
    for (var id = first; id <= last; id++) {
      ids.add(id);
    }
  }
  return ids.toList()..sort();
}

String ayahSummary(List<int> ids) {
  final labels = <String>[];
  for (var i = 0; i < ids.length; i++) {
    final first = ids[i];
    while (i + 1 < ids.length &&
        ids[i + 1] == ids[i] + 1 &&
        surah(ids[i + 1]) == surah(first)) {
      i++;
    }
    labels.add(
      first == ids[i]
          ? reference(first)
          : '${reference(first)}–${ayah(ids[i])}',
    );
  }
  return labels.join(', ');
}

class StoryEdition {
  const StoryEdition(this.key, this.title, {this.rtl = false});
  final String key, title;
  final bool rtl;
  static const english = StoryEdition('english_rwwad', 'English');
  static const malayalam = StoryEdition('malayalam_kunhi', 'മലയാളം');
  static const hilali = StoryEdition(
    'english_hilali_khan',
    'English · Hilali & Khan',
  );
  static const local = [english, malayalam, hilali];
}

class StoryTranslations {
  StoryTranslations(this.client);
  final http.Client client;
  final editions = [...StoryEdition.local];
  final _texts = <(String, int, int), String>{};

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await client
        .get(Uri.https('quranenc.com', '/api/v1/$path'))
        .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) throw const FormatException();
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<void> catalogue() async {
    if (editions.length > StoryEdition.local.length) return;
    final rows = (await _get('translations/list/'))['translations'] as List;
    final keys = editions.map((e) => e.key).toSet();
    for (final row in rows) {
      final key = row['key'] as String;
      if (keys.add(key) &&
          RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(key) &&
          !key.startsWith('arabic_')) {
        editions.add(
          StoryEdition(
            key,
            row['title'] as String,
            rtl: row['direction'] == 'rtl',
          ),
        );
      }
    }
    if (editions.length == StoryEdition.local.length) {
      throw const FormatException();
    }
  }

  Future<String> text(StoryEdition edition, Passage v) async {
    if (edition == StoryEdition.english) return plainTranslation(v, 0);
    if (edition == StoryEdition.malayalam) return plainTranslation(v, 1);
    if (edition == StoryEdition.hilali) return cleanTranslation(v.note(0));
    final key = (edition.key, v.chapter, v.number);
    if (!_texts.containsKey(key)) {
      final result = await _get('translation/sura/${edition.key}/${v.chapter}');
      for (final row in result['result'] as List) {
        final chapter = int.parse(row['sura'].toString());
        final number = int.parse(row['aya'].toString());
        if (chapter == v.chapter) {
          _texts[(edition.key, chapter, number)] = cleanTranslation(
            row['translation'] as String,
          );
        }
      }
    }
    final value = _texts[key];
    if (value == null || value.isEmpty) throw const FormatException();
    return value;
  }
}

class AyahPicker extends StatefulWidget {
  const AyahPicker(this.initial, {super.key});
  final List<int> initial;
  @override
  State<AyahPicker> createState() => _AyahPickerState();
}

class _AyahPickerState extends State<AyahPicker> {
  late final input = TextEditingController(text: ayahSummary(widget.initial));
  late List<int> ids = widget.initial;
  void setIds(List<int> next) {
    input.text = ayahSummary(next);
    setState(() => ids = next);
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      scrollable: true,
      title: Text(s.storyAdvanced),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: input,
            textDirection: TextDirection.ltr,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(
              labelText: s.quranAyahs,
              hintText: '2:253–256, 2:260',
              errorText: ids.isEmpty ? s.storyInvalid : null,
            ),
            onChanged: (value) {
              try {
                setState(() => ids = parseAyahs(value));
              } on FormatException {
                setState(() => ids = []);
              }
            },
          ),
          const SizedBox(height: 8),
          Text(
            '2:253–256, 2:260',
            textDirection: TextDirection.ltr,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (ids.isNotEmpty) ...[
            Text('${ids.length} · ${s.quranAyahs}'),
            SizedBox(
              height: 56,
              width: double.maxFinite,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final id in ids.take(60))
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: InputChip(
                          label: Text(
                            reference(id),
                            textDirection: TextDirection.ltr,
                          ),
                          onDeleted: ids.length == 1
                              ? null
                              : () => setIds([...ids]..remove(id)),
                        ),
                      ),
                    if (ids.length > 60) Text('+${ids.length - 60}'),
                  ],
                ),
              ),
            ),
            if (ids.last < 6236)
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text('${s.storyNext} · ${reference(ids.last + 1)}'),
                onPressed: () => setIds([...ids, ids.last + 1]),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.quranCancel),
        ),
        FilledButton(
          onPressed: ids.isEmpty ? null : () => Navigator.pop(context, ids),
          child: Text(s.quranDone),
        ),
      ],
    );
  }
}

class EditionPicker extends StatefulWidget {
  const EditionPicker(this.source, this.initial, {super.key});
  final StoryTranslations source;
  final List<StoryEdition> initial;
  @override
  State<EditionPicker> createState() => _EditionPickerState();
}

class _EditionPickerState extends State<EditionPicker> {
  late final selected = [...widget.initial];
  bool loading = false, failed = false;
  String query = '';
  Future<void> more() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      await widget.source.catalogue();
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final online = widget.source.editions.length > StoryEdition.local.length;
    final items = widget.source.editions
        .where(
          (e) => e.title.toLowerCase().contains(query) || e.key.contains(query),
        )
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(s.storyChoose),
              trailing: FilledButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, selected),
                child: Text(s.quranDone),
              ),
            ),
            if (online)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: s.search,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                ),
              ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final e = items[i];
                  final active = selected.contains(e);
                  return CheckboxListTile(
                    title: Text(e.title),
                    value: active,
                    onChanged: !active && selected.length == 2
                        ? null
                        : (v) => setState(() {
                            if (active) {
                              selected.remove(e);
                            } else {
                              selected.add(e);
                            }
                          }),
                  );
                },
              ),
            ),
            if (!online)
              TextButton.icon(
                onPressed: loading ? null : more,
                icon: const Icon(Icons.cloud_download_outlined),
                label: Text(
                  failed ? s.coachRetry : '${s.storyMore} · QuranEnc',
                ),
              ),
            if (loading) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
