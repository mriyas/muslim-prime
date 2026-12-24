import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'arabic_font.dart';
import 'corpus.dart';

typedef Speaker = Future<void> Function(String, int);

class PassageView extends StatelessWidget {
  final Passage p;
  final int lang;
  final Speaker speak;
  final ValueChanged<Passage>? ask;
  final bool expanded;
  final VoidCallback? onSaved;
  final int? citation;
  const PassageView(
    this.p,
    this.lang,
    this.speak, {
    super.key,
    this.ask,
    this.expanded = false,
    this.citation,
    this.onSaved,
  });
  String t(String a, String b, String c) => [a, b, c][lang];
  Widget block(String s, int l) => l == 2
      ? ArabicPassage(s)
      : Directionality(
          textDirection: TextDirection.ltr,
          child: SelectableText(
            s,
            style: const TextStyle(fontSize: 16, height: 1.7),
          ),
        );
  @override
  Widget build(BuildContext context) {
    final local = p.text(lang).isNotEmpty ? lang : 2;
    final commentary = p.note(local);
    final label = p.quran
        ? [
            'Hilali & Khan · annotated translation',
            'അൽ മുഖ്തസർ · തഫ്സീർ',
            'التفسير الميسر',
          ][local]
        : t('Explanation', 'വിശദീകരണം', 'الشرح');
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ExpansionTile(
        key: ValueKey('${p.id}-$lang-$expanded'),
        initiallyExpanded: expanded,
        maintainState: false,
        title: Text(
          citation == null ? p.label : '[$citation] ${p.label}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: expanded
            ? null
            : local == 2
            ? ArabicPassage(
                p.text(2),
                selectable: false,
                maxLines: 2,
                style: const TextStyle(fontSize: 19, height: 1.9),
              )
            : Text(p.text(local), maxLines: 2, overflow: TextOverflow.ellipsis),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (local != lang)
            Text(
              t(
                'Translation unavailable · Arabic original',
                'പരിഭാഷ ലഭ്യമല്ല · അറബി മൂലം',
                'النص العربي',
              ),
            ),
          block(p.text(2), 2),
          if (local != 2) ...[const Divider(), block(p.text(local), local)],
          if (!p.quran)
            Text(p.source(local).isEmpty ? p.source(2) : p.source(local)),
          Wrap(
            children: [
              _SavePassage(p, lang, onSaved),
              if (ask != null)
                FilledButton.tonalIcon(
                  onPressed: () => ask!(p),
                  icon: const Icon(Icons.auto_awesome, size: 17),
                  label: Text(
                    t(
                      'Ask about this',
                      'ഇതിനെക്കുറിച്ച് ചോദിക്കൂ',
                      'اسأل عن النص',
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: () => speak(p.text(local), local),
                icon: const Icon(Icons.volume_up_outlined),
                label: Text(t('Listen', 'കേൾക്കുക', 'استمع')),
              ),
              TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (await launchUrl(
                      p.link(local),
                      mode: LaunchMode.externalApplication,
                    )) {
                      return;
                    }
                  } catch (_) {}
                  messenger.showSnackBar(
                    SnackBar(content: Text(p.link(local).toString())),
                  );
                },
                icon: const Icon(Icons.open_in_new),
                label: Text(p.quran ? 'Quran.com' : 'HadeethEnc.com'),
              ),
            ],
          ),
          if (commentary.isNotEmpty) ...[
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => speak(commentary, local),
                  icon: const Icon(Icons.volume_up_outlined),
                ),
              ],
            ),
            block(commentary, local),
          ],
          if (p.quran && local == 0)
            ExpansionTile(
              title: const Text('التفسير الميسر · Arabic tafsir'),
              children: [block(p.note(2), 2)],
            ),
          const SizedBox(height: 12),
          Text(
            p.quran
                ? 'Tanzil Project · Uthmani 1.1\nQuranEnc.com · ${["Rowwad 1.0.22 · Hilali & Khan 1.1.3", "Kunhi 1.0.3 · Al-Mukhtasar 1.0.0", "Al-Muyassar 1.0.1"][local]}'
                : 'HadeethEnc.com · ${local == 2 ? "2026-10-14" : "2026-06-02"} · #${p.number}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class Reader extends StatefulWidget {
  final Corpus corpus;
  final int lang, chapter;
  final Speaker speak;
  final ValueChanged<Passage>? ask;
  final VoidCallback stop;
  const Reader(
    this.corpus,
    this.lang,
    this.chapter,
    this.speak,
    this.stop, {
    super.key,
    this.ask,
  });
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  int offset = 0;
  final scroll = ScrollController();
  late Future<List<Passage>> results = widget.corpus.page(
    widget.chapter,
    offset,
  );
  void jump(int n) {
    widget.stop();
    setState(() {
      offset = n;
      results = widget.corpus.page(widget.chapter, offset);
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  void dispose() {
    scroll.dispose();
    widget.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.chapter;
    return Directionality(
      textDirection: widget.lang == 2 ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s == 0
                ? 'HadeethEnc · صحيح'
                : '$s · ${arabicNames.split(" ")[s - 1]}',
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.stop_circle_outlined),
              onPressed: widget.stop,
            ),
          ],
        ),
        body: FutureBuilder<List<Passage>>(
          future: results,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(snapshot.error.toString()));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snapshot.data!;
            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: rows.length,
                    itemBuilder: (_, i) => PassageView(
                      rows[i],
                      widget.lang,
                      widget.speak,
                      expanded: s != 0,
                      ask: widget.ask,
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        onPressed: offset > 0 ? () => jump(offset - 25) : null,
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Text('${offset + 1} – ${offset + rows.length}'),
                      IconButton(
                        onPressed: rows.length == 25
                            ? () => jump(offset + 25)
                            : null,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SavePassage extends StatefulWidget {
  final Passage passage;
  final int lang;
  final VoidCallback? onSaved;
  const _SavePassage(this.passage, this.lang, this.onSaved);
  @override
  State<_SavePassage> createState() => _SavePassageState();
}

class _SavePassageState extends State<_SavePassage> {
  late final prefs = SharedPreferences.getInstance();
  @override
  Widget build(BuildContext context) => FutureBuilder<SharedPreferences>(
    future: prefs,
    builder: (context, snap) {
      final store = snap.data;
      if (store == null) return const SizedBox.shrink();
      final p = widget.passage;
      final key = p.quran ? 'q.bookmarks' : 'savedHadith';
      final id = (p.quran ? p.id : p.number).toString();
      final saved = store.getStringList(key)?.contains(id) ?? false;
      return TextButton.icon(
        icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
        label: Text(
          (saved
              ? ['Saved', 'സൂക്ഷിച്ചു', 'محفوظ']
              : [
                  'Save to library',
                  'സൂക്ഷിക്കുക',
                  'حفظ في المكتبة',
                ])[widget.lang],
        ),
        onPressed: () async {
          final list = store.getStringList(key) ?? [];
          if (!list.remove(id)) list.add(id);
          await store.setStringList(key, list);
          if (mounted) {
            setState(() {});
            widget.onSaved?.call();
          }
        },
      );
    },
  );
}
