import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prophet_catalog.dart';
import 'story_reader.dart';

const _bookmark = 'prophets.english.narrative';
final _books = <String, List<ProphetStory>>{
  for (final name in prophetStories.map((s) => s.prophet).toSet())
    name: prophetStories.where((s) => s.prophet == name).toList(),
};

String _count(int n) => n == 1 ? '1 story' : '$n stories';

class ProphetLibrary extends StatefulWidget {
  final SharedPreferences prefs;
  const ProphetLibrary(this.prefs, {super.key});
  @override
  State<ProphetLibrary> createState() => _LibraryState();
}

class _LibraryState extends State<ProphetLibrary> {
  String query = '';
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> open(ProphetStory story, [int page = 0]) async {
    FocusScope.of(context).unfocus();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StoryReader<ProphetStory>(
          book: _books[story.prophet]!,
          initial: story,
          page: page,
          heading: story.prophet,
          onPosition: (s, n) =>
              widget.prefs.setStringList(_bookmark, [s.title, '$n']),
          sources: (s) => SelectableText(s.reference),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> chapters(String name) async {
    final stories = _books[name]!;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (c) => Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(
            appBar: AppBar(title: Text(name)),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: stories.length,
                    itemBuilder: (context, i) {
                      final s = stories[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (s.section.isNotEmpty &&
                              (i == 0 || s.section != stories[i - 1].section))
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                              child: Text(
                                s.section,
                                style: Theme.of(c).textTheme.titleLarge,
                              ),
                            ),
                          ListTile(
                            leading: Text('${i + 1}'.padLeft(2, '0')),
                            title: Text(s.title),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => open(s),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.prefs.getStringList(_bookmark);
    final resume = prophetStories
        .where((s) => s.title == saved?.firstOrNull)
        .firstOrNull;
    final matches = prophetStories
        .where((s) => '${s.prophet} ${s.title}'.toLowerCase().contains(query))
        .toList();
    final names = _books.keys.toList();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search prophets or stories',
                border: const OutlineInputBorder(),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          search.clear();
                          setState(() => query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(query),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (resume != null && query.isEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.bookmark),
                      title: const Text('Continue reading'),
                      subtitle: Text('${resume.prophet} · ${resume.title}'),
                      onTap: () => open(resume, switch (saved?.lastOrNull) {
                        '2' => 2,
                        '1' => 1,
                        _ => 0,
                      }),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    query.isEmpty
                        ? '${names.length} prophets · ${_count(matches.length)}'
                        : matches.isEmpty
                        ? 'No stories found'
                        : _count(matches.length),
                  ),
                ),
                if (query.isEmpty)
                  for (final (i, name) in names.indexed)
                    ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(_count(_books[name]!.length)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => chapters(name),
                    )
                else
                  for (final s in matches)
                    ListTile(
                      title: Text(s.title),
                      subtitle: Text(s.prophet),
                      onTap: () => open(s),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
