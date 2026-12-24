part of 'daily.dart';

extension _Devotions on _DailyState {
  Widget verse() {
    const refs = [
      (94, 5),
      (20, 114),
      (2, 201),
      (55, 13),
      (93, 5),
      (94, 6),
      (2, 152),
      (13, 28),
      (26, 80),
      (53, 39),
      (87, 17),
      (97, 3),
      (3, 8),
      (23, 118),
      (71, 10),
      (15, 98),
      (51, 56),
      (55, 60),
      (19, 96),
      (17, 24),
      (20, 25),
    ];
    final day =
        DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
        86400000;
    final ref = refs[day % refs.length];
    return panel(
      Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_stories_outlined, size: 20, color: pine),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    t('Verse of the day', 'ഇന്നത്തെ ആയത്ത്', 'آية اليوم'),
                    style: const TextStyle(
                      color: pine,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${ref.$1}:${ref.$2}',
                  style: const TextStyle(color: muted),
                ),
                const Icon(Icons.chevron_right, size: 18, color: muted),
              ],
            ),
            gap,
            _VerseText(widget.corpus, ref, lang),
            if (widget.ask != null && widget.corpus != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () async {
                    final verses = await widget.corpus!.ref(ref.$1, ref.$2);
                    if (mounted && verses.isNotEmpty) widget.ask!(verses.first);
                  },
                  icon: const Icon(Icons.auto_awesome, size: 17),
                  label: Text(
                    t('Explore this verse', 'ഈ ആയത്ത് പഠിക്കൂ', 'تدبر الآية'),
                  ),
                ),
              ),
          ],
        ),
      ),
      tap: () => detail(t('Quran', 'ഖുർആൻ', 'القرآن'), ref, 0, ''),
    );
  }

  Future<void> detail(
    String title,
    (int, int) ref,
    int goal,
    String key, {
    int? end,
  }) async {
    final corpus = widget.corpus;
    if (corpus == null) {
      message(t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'));
      return;
    }
    final rows = <Passage>[
      for (int number = ref.$2; number <= (end ?? ref.$2); number++)
        ...await corpus.ref(ref.$1, number),
    ];
    if (!mounted || rows.isEmpty) return;
    int count = prefs?.getInt(key) ?? 0;
    await page(
      title,
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(14),
          children: [
            for (final passage in rows)
              PassageView(
                passage,
                lang,
                widget.speak,
                ask: widget.ask,
                expanded: true,
              ),
            if (goal > 0)
              FilledButton.icon(
                onPressed: () {
                  update(() => count = count == goal ? 0 : count + 1);
                  prefs?.setInt(key, count);
                  HapticFeedback.selectionClick();
                },
                icon: Icon(count == goal ? Icons.restart_alt : Icons.add),
                label: Text('$count / $goal'),
              ),
            IconButton(
              onPressed: widget.stop,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
          ],
        ),
      ),
    );
  }

  void readCollection(int session) {
    if (session < 0) {
      page(duas, (_) => _DuaBrowser(this));
      return;
    }
    final entries = [
      (
        0,
        3008,
        t('Morning and evening', 'രാവിലെയും വൈകുന്നേരവും', 'الصباح والمساء'),
        1,
      ),
      (0, 6093, t('Protection', 'സംരക്ഷണം', 'الحفظ'), 3),
      (0, 5503, t('Forgiveness', 'പാപമോചനം', 'الاستغفار'), 1),
      (0, 5485, t('Well-being', 'സൗഖ്യം', 'العافية'), 1),
      (0, 3006, t('Seeking refuge', 'അഭയം തേടൽ', 'الاستعاذة'), 1),
    ];
    final day = dayPlus(now, 0).toIso8601String();
    if (prefs?.getString('date$session') != day) {
      for (final e in entries) {
        prefs?.remove('dhikr$session-${e.$2}');
      }
      prefs?.setString('date$session', day);
    }
    page(
      session == 0 ? morning : evening,
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(18),
          children: [
            for (final (s, a, title, goal) in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: panel(
                  ListTile(
                    title: Text(title),
                    subtitle: Text(
                      s == 0
                          ? 'HadeethEnc #$a'
                          : '${chapters.split(" ")[s - 1]} $s:$a',
                    ),
                    trailing: goal == 0
                        ? const Icon(Icons.chevron_right)
                        : Text(
                            '${prefs?.getInt("dhikr$session-$a") ?? 0} / $goal',
                          ),
                    onTap: () async {
                      await detail(title, (s, a), goal, 'dhikr$session-$a');
                      if (c.mounted) update(() {});
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void openCounter() {
    var count = prefs?.getInt('count') ?? 0;
    var goal = prefs?.getInt('goal') ?? 33;
    page(
      tasbeeh,
      (c) => StatefulBuilder(
        builder: (c, update) {
          void save(int value) {
            update(() => count = value);
            prefs?.setInt('count', count);
          }

          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Wrap(
                  spacing: 10,
                  children: [
                    for (final n in [33, 99, 100])
                      ChoiceChip(
                        label: Text('$n'),
                        selected: goal == n,
                        onSelected: (_) {
                          update(() => goal = n);
                          prefs?.setInt('goal', goal);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Center(
                child: SizedBox.square(
                  dimension: 242,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: count == 0 ? 0 : ((count - 1) % goal + 1) / goal,
                        strokeWidth: 7,
                        backgroundColor: const Color(0xffd9e6dd),
                        color: const Color(0xffbe9145),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            shape: const CircleBorder(),
                          ),
                          onPressed: () {
                            save(count + 1);
                            if (count % goal == 0) {
                              HapticFeedback.heavyImpact();
                            } else {
                              HapticFeedback.selectionClick();
                            }
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                child: Text(
                                  '$count',
                                  style: const TextStyle(fontSize: 60),
                                ),
                              ),
                              Text(
                                t('Tap to count', 'അമർത്തുക', 'اضغط للعد'),
                                style: const TextStyle(color: gold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: t('Undo', 'തിരികെ', 'تراجع'),
                    onPressed: count == 0 ? null : () => save(count - 1),
                    icon: const Icon(Icons.undo),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      final old = count;
                      save(0);
                      ScaffoldMessenger.of(c).showSnackBar(
                        SnackBar(
                          content: Text(
                            t(
                              'Counter reset',
                              'പുനഃക്രമീകരിച്ചു',
                              'تم التصفير',
                            ),
                          ),
                          action: SnackBarAction(
                            label: t('Undo', 'തിരികെ', 'تراجع'),
                            onPressed: () {
                              if (c.mounted) save(old);
                            },
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text(t('Reset', 'വീണ്ടും', 'تصفير')),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VerseText extends StatefulWidget {
  final Corpus? corpus;
  final (int, int) ref;
  final int lang;
  const _VerseText(this.corpus, this.ref, this.lang);
  @override
  State<_VerseText> createState() => _VerseTextState();
}

class _VerseTextState extends State<_VerseText> {
  Future<List<Passage>>? fetch() =>
      widget.corpus?.ref(widget.ref.$1, widget.ref.$2);
  late Future<List<Passage>>? data = fetch();
  @override
  void didUpdateWidget(_VerseText old) {
    super.didUpdateWidget(old);
    if (old.corpus != widget.corpus || old.ref != widget.ref) data = fetch();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: data,
    builder: (context, snap) {
      final p = snap.data?.firstOrNull;
      if (p == null) return const Text('…');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ArabicPassage(
            p.text(2),
            selectable: false,
            style: const TextStyle(fontSize: 26, height: 2.0, color: ink),
          ),
          if (widget.lang != 2) ...[
            const SizedBox(height: 10),
            Text(
              p.text(widget.lang),
              style: const TextStyle(fontSize: 16, height: 1.55, color: muted),
            ),
          ],
        ],
      );
    },
  );
}

class _DuaBrowser extends StatefulWidget {
  final _DailyState home;
  const _DuaBrowser(this.home);
  @override
  State<_DuaBrowser> createState() => _DuaBrowserState();
}

class _DuaBrowserState extends State<_DuaBrowser> {
  _DailyState get home => widget.home;
  int get lang => home.lang;
  TextDirection get dir => home.dir;
  String t(String a, String b, String c) => home.t(a, b, c);
  void openEntry(DuaEntry e) {
    final range = switch (e.$1) {
      20 when e.$2 >= 25 && e.$2 <= 28 => (25, 28),
      43 => (13, 14),
      23 when e.$2 == 97 || e.$2 == 98 => (97, 98),
      _ => (e.$2, e.$2),
    };
    home.detail(e.$3[lang], (e.$1, range.$1), 0, '', end: range.$2);
  }

  int? selected;
  String query = '';
  final search = TextEditingController();
  final results = ScrollController();
  String label(int i) => duaGroups[i].$2[lang];
  String ref(DuaEntry e) => e.$1 == 0
      ? 'HadeethEnc #${e.$2}'
      : '${chapters.split(" ")[e.$1 - 1]} ${e.$1}:${e.$2}';
  String getAll() => t('All occasions', 'എല്ലാ വിഭാഗങ്ങളും', 'كل المناسبات');

  @override
  void dispose() {
    search.dispose();
    results.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    void choose(int? i) {
      FocusScope.of(ctx).unfocus();
      search.clear();
      setState(() {
        selected = i;
        query = '';
      });
      if (results.hasClients) results.jumpTo(0);
    }

    Future<void> groups() async {
      final index = await showModalBottomSheet<int>(
        context: ctx,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheet) => Directionality(
          textDirection: dir,
          child: SafeArea(
            child: FractionallySizedBox(
              heightFactor: .8,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.grid_view_rounded),
                    title: Text(getAll(), style: titleStyle),
                    onTap: () => Navigator.pop(sheet, -1),
                  ),
                  for (final (i, g) in duaGroups.indexed)
                    ListTile(
                      leading: Seal(child: Icon(g.$1, size: 20)),
                      title: Text(label(i)),
                      selected: selected == i,
                      trailing: Text('${g.$3.length}'),
                      onTap: () => Navigator.pop(sheet, i),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      if (index != null && ctx.mounted) choose(index < 0 ? null : index);
    }

    final list = <Widget>[];
    for (final (i, g) in duaGroups.indexed) {
      if (selected != null && i != selected) continue;
      final groupMatch = normalized(g.$2.join(' ')).contains(query);
      final items = g.$3
          .where(
            (e) =>
                groupMatch ||
                normalized('${e.$3.join(" ")} ${ref(e)}').contains(query),
          )
          .toList();
      if (items.isEmpty) continue;
      list.add(
        Padding(
          padding: const EdgeInsets.only(top: 15, bottom: 9),
          child: Row(
            children: [
              Seal(child: Icon(g.$1, color: pine, size: 20)),
              const SizedBox(width: 10),
              Expanded(child: Text(label(i), style: titleStyle)),
              Text('${items.length}', style: const TextStyle(color: muted)),
            ],
          ),
        ),
      );
      list.add(
        home.panel(
          Column(
            children: [
              for (final (n, e) in items.indexed) ...[
                if (n > 0) const Divider(height: 1, indent: 18, endIndent: 18),
                ListTile(
                  title: Text(
                    e.$3[lang],
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  subtitle: Text(
                    ref(e),
                    style: const TextStyle(fontSize: 13, color: muted),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 19),
                  onTap: () => openEntry(e),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            controller: search,
            onChanged: (value) {
              setState(() {
                query = normalized(value);
              });
              if (results.hasClients) results.jumpTo(0);
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: t(
                'Search by need or reference',
                'വിഷയമോ നമ്പറോ തിരയുക',
                'ابحث بالموضوع أو المرجع',
              ),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => choose(selected),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: groups,
                  icon: const Icon(Icons.grid_view_rounded, size: 18),
                  label: Text(
                    selected == null ? getAll() : label(selected!),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (selected != null)
                IconButton(
                  onPressed: () => choose(null),
                  icon: const Icon(Icons.close),
                )
              else
                TextButton(
                  onPressed: groups,
                  child: Text(
                    '${duaGroups.length} ${t("groups", "വിഭാഗങ്ങൾ", "مجموعة")}',
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: results,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            children: [
              if ((selected == null || selected == 1) && query.isEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(23),
                  child: PatternBanner(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t(
                              'Daily Adhkar',
                              'ദിവസേനയുള്ള ദിക്റുകൾ',
                              'الأذكار اليومية',
                            ),
                            style: titleStyle.copyWith(color: gold),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final i in [0, 1]) ...[
                                if (i == 1) const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: .13,
                                      ),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 10,
                                      ),
                                    ),
                                    onPressed: () => home.readCollection(i),
                                    icon: Icon(
                                      i == 0
                                          ? Icons.wb_sunny_outlined
                                          : Icons.dark_mode_outlined,
                                      size: 17,
                                      color: gold,
                                    ),
                                    label: Text(
                                      i == 0
                                          ? t('Morning', 'രാവിലെ', 'الصباح')
                                          : t('Evening', 'വൈകിട്ട്', 'المساء'),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(25),
                  child: Text(
                    t(
                      'No matching titles or references.',
                      'ഫലമില്ല',
                      'لا نتائج',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ...list,
            ],
          ),
        ),
      ],
    );
  }
}
