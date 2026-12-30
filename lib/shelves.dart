part of 'daily.dart';

class _Shelves extends StatefulWidget {
  final _AcademyState hub;
  final int? start;
  const _Shelves(this.hub, this.start);
  @override
  State<_Shelves> createState() => _ShelvesState();
}

class _ShelvesState extends State<_Shelves> {
  _AcademyState get h => widget.hub;
  late final query = TextEditingController(
    text: reference(widget.start ?? h.prefs.getInt('mentor.library') ?? 1),
  );
  bool hadith = false;
  int request = 0;
  bool busy = true;
  String? error;
  List<Passage> rows = [];
  List<String>? book;
  @override
  void initState() {
    super.initState();
    search();
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final token = ++request;
    setState(() {
      busy = true;
      error = null;
      rows = [];
    });
    final corpus = h.home.widget.corpus;
    final q = normalized(query.text);
    final ref = _verseId(q);
    final reports = hadith;
    try {
      if (corpus == null) throw StateError('library');
      if (!reports && book == null) {
        final bytes = await rootBundle.load('assets/mukhtasar.gz');
        book = (jsonDecode(
          utf8.decode(
            gzip.decode(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            ),
          ),
        ) as List).cast<String>();
      }
      if (!mounted || token != request) return;
      List<Passage> found;
      if (!reports && ref != null) {
        found = await corpus.ref(surah(ref), ayah(ref));
      } else if (reports && int.tryParse(q) != null) {
        found = await corpus.ref(0, int.parse(q));
      } else {
        final ar = RegExp('[ء-ي]').hasMatch(q);
        final col = ar
            ? 'tar'
            : RegExp('[ഀ-ൿ]').hasMatch(q)
            ? 'tml'
            : 'ten';
        final ids = <int>[];
        if (!reports && ar) {
          for (int i = 0; i < book!.length && ids.length < 40; i++) {
            if (normalized(book![i]).contains(q)) ids.add(i + 1);
          }
        }
        final keys = ids.isEmpty ? '' : ' OR id IN (${ids.join(",")})';
        final data = await corpus.db.query(
          'docs',
          where: '${reports ? "s=0" : "s>0"} AND (instr(lower($col),?)>0$keys)',
          whereArgs: [q],
          orderBy: 'id',
          limit: 40,
        );
        found = data.map(Passage.new).toList();
      }
      if (!mounted || token != request) return;
      rows = found;
      if (!reports && found.length == 1) {
        h.prefs.setInt('mentor.library', found.single.id);
      }
    } catch (_) {
      if (mounted && token == request) {
        error = h.strings.shelvesLibraryUnavailableTryAgain;
      }
    } finally {
      if (mounted && token == request) setState(() => busy = false);
    }
  }

  void open(int id) {
    query.text = hadith ? '$id' : reference(id);
    search();
  }

  Widget sheet(BuildContext context, Passage p) {
    final strings = h.strings;
    Widget edition(String name, String value, int l, {bool expanded = false}) =>
        ExpansionTile(
          key: ValueKey('${p.id}-$name'),
          initiallyExpanded: expanded,
          tilePadding: EdgeInsets.zero,
          title: Text(
            name,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: context.colors.primary,
            ),
          ),
          children: [
            if (l == 2)
              ArabicPassage(value)
            else
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  value,
                  style: const TextStyle(height: 1.6, fontSize: 16),
                ),
              ),
            gap,
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.quran) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: p.id == 1 ? null : () => open(p.id - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: Text(
                  '${surahTitles[p.chapter - 1]}  ·  ${reference(p.id)}',
                  style: titleStyle,
                ),
              ),
              IconButton(
                onPressed: p.id == 6236 ? null : () => open(p.id + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          h.panel([
            ArabicPassage(p.text(2)),
            if (h.lang != 2) ...[gap, h.text(p.text(h.lang))],
            gap,
            Wrap(
              spacing: 6,
              children: [
                TextButton.icon(
                  onPressed: () => h.recite(p.id),
                  icon: const Icon(Icons.mic_outlined),
                  label: Text(h.reciteTitle),
                ),
                TextButton.icon(
                  onPressed: () => h.askVerse(p.id),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(strings.coachAskAboutAyah),
                ),
              ],
            ),
            const Divider(),
            if (h.lang == 0)
              edition('Hilali & Khan · 1.1.3', p.note(0), 0, expanded: true),
            if (h.lang == 1)
              edition('അൽ മുഖ്തസർ · 1.0.0', p.note(1), 1, expanded: true),
            edition(
              'المختصر في التفسير · 1.0.0',
              book![p.id - 1],
              2,
              expanded: h.lang == 2,
            ),
            edition('التفسير الميسر · 1.0.1', p.note(2), 2),
            if (h.lang != 0) edition('Hilali & Khan · 1.1.3', p.note(0), 0),
            if (h.lang != 1) edition('അൽ മുഖ്തസർ · 1.0.0', p.note(1), 1),
            TextButton(
              onPressed: () => h.home.external(
                Uri.https(
                  'quranenc.com',
                  '/en/browse/arabic_mokhtasar/${p.chapter}',
                ),
              ),
              child: const Text('QuranEnc.com ↗'),
            ),
            Text(
              'Tanzil · Uthmani 1.1\nQuranEnc.com · Rowwad 1.0.22 · Kunhi 1.0.3',
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ]),
        ] else
          PassageView(
            p,
            h.lang,
            h.home.widget.speak,
            ask: h.home.widget.ask,
            expanded: true,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = h.strings;
    return Column(
      children: [
        Expanded(child: results(strings)),
        if (hadith) const AdSlot.banner(),
      ],
    );
  }

  Widget results(AppLocalizations strings) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        h.home._banner(
          h.libraryTitle,
          hadith ? 'HadeethEnc' : 'Al-Mukhtasar',
          hadith
              ? strings.shelves3213ReportsArabicOriginalsWithAvailable
              : strings.shelves6236AyahsCompareArabicTafsirMalayalam,
          emblem: Icons.local_library_outlined,
        ),
        gap,
        Wrap(
          spacing: 8,
          children: [
            for (final mode in [false, true])
              ChoiceChip(
                label: Text(mode ? strings.hadith : strings.shelvesTafsir),
                selected: mode == hadith,
                onSelected: (_) {
                  if (hadith == mode) return;
                  hadith = mode;
                  query.text = mode
                      ? ''
                      : reference(h.prefs.getInt('mentor.library') ?? 1);
                  search();
                },
              ),
          ],
        ),
        gap,
        TextField(
          controller: query,
          onSubmitted: (_) => search(),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: hadith
                ? strings.shelvesReportIdOrKeyword
                : strings.shelvesAyahOrKeyword,
            suffixIcon: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                FocusScope.of(context).unfocus();
                search();
              },
            ),
          ),
        ),
        gap,
        if (busy)
          const LinearProgressIndicator()
        else if (error != null)
          Text(error!)
        else if (rows.isEmpty)
          h.text(strings.shelvesNoMatchTryAnotherWord)
        else if (rows.length == 1)
          sheet(context, rows.single)
        else ...[
          h.hint(strings.shelvesShowingUpTo40MatchesOpenA),
          for (final p in rows) ...[
            gap,
            h.home.panel(
              ListTile(
                title: Text(strings.sourceLabel(p)),
                subtitle: Text(
                  p.text(h.lang).isEmpty ? p.text(2) : p.text(h.lang),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (p.quran) {
                    h.library(p.id);
                  } else {
                    h.home.page(
                      strings.sourceLabel(p),
                      (context) => ListView(
                        padding: const EdgeInsets.all(16),
                        children: [sheet(context, p)],
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ],
      ],
    );
  }
}
