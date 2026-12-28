import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'story_reader.dart';
import 'story_text.dart';

part 'history_data.dart';

final historyStories = historyChapters.values
    .expand((items) => items)
    .toList(growable: false);
const _positionKey = 'history.position.en';
typedef ReadingBlock = ({String label, String text});

class HistoryStory extends StoryText {
  final String opening;
  final List<(int, int, int)> sources;
  const HistoryStory(
    super.title,
    this.opening,
    this.sources,
    super.first,
    super.second,
    super.lesson,
    super.action,
  );

  String get id => sources.first.toString();

  Future<List<ReadingBlock>> readSources(Database db) async {
    final blocks = <ReadingBlock>[];
    for (final (chapter, start, end) in sources) {
      final rows = await db.query(
        'docs',
        columns: ['a', 'en', 'ten', 'srcen'],
        where: 's = ? AND a BETWEEN ? AND ?',
        whereArgs: [chapter, start, end],
        orderBy: 'a',
      );
      if (rows.length != end - start + 1) {
        throw StateError('Missing source for $title');
      }
      for (final row in rows) {
        final body = (row['en'] as String).trim();
        if (body.isEmpty) throw StateError('Missing English text for $title');
        if (chapter != 0) {
          blocks.add((label: 'Quran $chapter:${row['a']}', text: body));
        } else {
          // The Zamzam episode opens a much longer report about Ismail’s life.
          final stop = start == 8346
              ? body.indexOf(' The House (the Ka‘bah) at that time')
              : -1;
          final report = stop > 0 ? body.substring(0, stop) : body;
          final attribution = row['srcen'] as String;
          blocks.add((
            label: [
              'HadeethEnc #$start',
              if (stop > 0) 'Excerpt',
              if (attribution.isNotEmpty) attribution,
            ].join(' · '),
            text: report,
          ));
          final commentary = (row['ten'] as String?)?.trim() ?? '';
          if (stop < 0 && commentary.isNotEmpty) {
            blocks.add((label: 'HadeethEnc commentary', text: commentary));
          }
        }
      }
    }
    return blocks;
  }
}

class HistoryLibrary extends StatefulWidget {
  final Future<List<ReadingBlock>> Function(HistoryStory) read;
  final SharedPreferences prefs;
  const HistoryLibrary(this.read, this.prefs, {super.key});
  @override
  State<HistoryLibrary> createState() => _HistoryLibraryState();
}

class _HistoryLibraryState extends State<HistoryLibrary> {
  String query = '';
  Future<void> open(HistoryStory story, [int page = 0]) async {
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryReader<HistoryStory>(
          book: historyStories,
          initial: story,
          page: page,
          heading: 'Islamic History',
          onPosition: (s, n) =>
              widget.prefs.setStringList(_positionKey, [s.id, '$n']),
          sources: (s) =>
              _SourceNotes(key: ValueKey(s.id), story: s, read: widget.read),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.prefs.getStringList(_positionKey);
    final last = historyStories
        .where((s) => s.id == saved?.firstOrNull)
        .firstOrNull;
    final matches = historyStories
        .where(
          (s) => '${s.title} ${s.opening} ${s.first} ${s.second}'
              .toLowerCase()
              .contains(query),
        )
        .toList();
    Widget tile(HistoryStory story) => ListTile(
      leading: Text('${historyStories.indexOf(story) + 1}'.padLeft(3, '0')),
      title: Text(story.title),
      onTap: () => open(story),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search stories and people',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  setState(() => query = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: query.isNotEmpty
                ? matches.isEmpty
                      ? const Center(child: Text('No stories found'))
                      : ListView.builder(
                          key: ValueKey(query),
                          itemCount: matches.length,
                          itemBuilder: (_, i) => tile(matches[i]),
                        )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    children: [
                      if (last != null)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.bookmark_rounded),
                            title: const Text('Continue reading'),
                            subtitle: Text(last.title),
                            onTap: () => open(last, switch (saved?.lastOrNull) {
                              '2' => 2,
                              '1' => 1,
                              _ => 0,
                            }),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${historyStories.length} English stories in ${historyChapters.length} chapters. Each story has two pages, a lesson for the Ummah and one step to try today.',
                        ),
                      ),
                      for (final (i, chapter)
                          in historyChapters.entries.indexed)
                        Card(
                          child: ExpansionTile(
                            key: PageStorageKey(chapter.key),
                            leading: Text('${i + 1}'.padLeft(2, '0')),
                            title: Text(chapter.key),
                            subtitle: Text('${chapter.value.length} stories'),
                            children: chapter.value.map(tile).toList(),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ExpansionTile mounts this child only when source notes are opened.
class _SourceNotes extends StatefulWidget {
  final HistoryStory story;
  final Future<List<ReadingBlock>> Function(HistoryStory) read;
  const _SourceNotes({super.key, required this.story, required this.read});
  @override
  State<_SourceNotes> createState() => _SourceNotesState();
}

class _SourceNotesState extends State<_SourceNotes> {
  late Future<List<ReadingBlock>> notes = widget.read(widget.story);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: notes,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(() => notes = widget.read(widget.story)),
          child: const Text('Could not load sources. Retry'),
        );
      }
      if (!snapshot.hasData) return const LinearProgressIndicator();
      return SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final b in snapshot.requireData) ...[
              Text(b.label, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Text(b.text, style: const TextStyle(fontSize: 16, height: 1.5)),
              const SizedBox(height: 18),
            ],
          ],
        ),
      );
    },
  );
}
