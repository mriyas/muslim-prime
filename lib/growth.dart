part of 'daily.dart';

/// Calendar dates are local, so a check-in stays on its original civil day.
String _day(DateTime value) =>
    dayPlus(value, 0).toIso8601String().split('T').first;

class GrowthLog {
  final SharedPreferences prefs;
  GrowthLog(this.prefs);
  String key(DateTime day) => 'growth.${_day(day)}';
  List<String> checks(DateTime day) => prefs.getStringList(key(day)) ?? [];
  bool checked(DateTime day, String item) => checks(day).contains(item);
  int prayers(DateTime day) =>
      obligations.where((i) => checked(day, 'p$i')).length;
  Future<bool> toggle(DateTime day, String item) {
    final values = checks(day);
    if (!values.remove(item)) values.add(item);
    return prefs.setStringList(key(day), values);
  }

  String entry(DateTime date) => prefs.getString('journal.${_day(date)}') ?? '';
  int? mood(DateTime date) => prefs.getInt('mood.${_day(date)}');
  List<DateTime> get entries =>
      (prefs
          .getKeys()
          .where((s) => s.startsWith('journal.') || s.startsWith('mood.'))
          .map((s) => DateTime.parse(s.split('.').last))
          .toSet()
          .toList()
        ..sort((a, b) => b.compareTo(a)));
  List<String> get habits => prefs.getStringList('growthHabits') ?? [];
  String name(String id) => prefs.getString('habit.$id') ?? '';
  Future<void> create(String value) async {
    final id = 'h${DateTime.now().microsecondsSinceEpoch}';
    await prefs.setString('habit.$id', value);
    await prefs.setStringList('growthHabits', [...habits, id]);
  }

  Future<bool> archive(String id) =>
      prefs.setStringList('growthHabits', habits..remove(id));
  List<String> habitsOn(DateTime day) => {
    ...habits.where(
      (id) => !dayPlus(
        DateTime.fromMicrosecondsSinceEpoch(int.parse(id.substring(1))),
        0,
      ).isAfter(day),
    ),
    if (!DateUtils.isSameDay(day, DateTime.now()))
      ...checks(day).where((s) => s.startsWith('h')),
  }.toList();
}

extension _GrowthEntry on _DailyState {
  String get growthTitle => strings.spiritualGrowth;
  Widget growthLink({bool compact = false}) {
    final p = prefs;
    if (p == null) return const SizedBox.shrink();
    final log = GrowthLog(p);
    final n = log.prayers(now);
    final habits = log.habits;
    final done = habits.where((id) => log.checked(now, id)).length;
    void open() => page(growthTitle, (_) => _Growth(log, widget));
    if (compact) {
      return _homeCard(
        palette: _TilePalette.olive,
        title: growthTitle,
        detail: habits.isEmpty
            ? strings.growthPrayersHabitsJournal
            : '$prayers · ${strings.growthHabits} $done/${habits.length}',
        icon: Icons.eco_outlined,
        progress: (n, obligations.length),
        tap: open,
      );
    }
    return panel(
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 55,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    value: n / 5,
                    color: context.colors.primary,
                    backgroundColor: context.colors.surfaceContainerHighest,
                  ),
                  Center(
                    child: Text(
                      '$n/5',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.colors.onSurface,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 17),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(growthTitle, style: titleStyle),
                  const SizedBox(height: 4),
                  Text(
                    habits.isEmpty
                        ? strings.growthPrayersHabitsJournal
                        : '$prayers  $n/5  ·  ${strings.growthHabits}  $done/${habits.length}',
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: context.colors.primary,
            ),
          ],
        ),
      ),
      tap: open,
    );
  }
}

class _Growth extends StatefulWidget {
  final GrowthLog log;
  final Daily daily;
  const _Growth(this.log, this.daily);
  @override
  State<_Growth> createState() => _GrowthState();
}

class _GrowthState extends State<_Growth> {
  GrowthLog get log => widget.log;
  int get lang => widget.daily.lang;
  AppLocalizations get strings => interfaceStrings(context, lang);
  int tab = 0;
  DateTime selected = dayPlus(DateTime.now(), 0);
  String query = '';
  int sourceFilter = 0;
  int limit = 20;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  String get habitLabel => strings.growthDailyHabits;
  String get journal => strings.growthJournal;
  String get library => strings.growthMyLibrary;
  String get reflection => strings.growthReflection;
  String get save => strings.growthSave;
  String get moodTitle => strings.growthHowDoYouFeel;
  List<String> get moods => [
    strings.growthCalm,
    strings.growthGrateful,
    strings.growthHopeful,
    strings.growthWorried,
    strings.growthSad,
    strings.growthTired,
  ];
  static const moodIcons = [
    Icons.spa_outlined,
    Icons.favorite_outline,
    Icons.wb_sunny_outlined,
    Icons.waves,
    Icons.water_drop_outlined,
    Icons.bedtime_outlined,
  ];
  String date(DateTime day) =>
      MaterialLocalizations.of(context).formatMediumDate(day);
  void refresh() {
    if (mounted) setState(() {});
  }

  void switchTab(int n) {
    setState(() {
      tab = n;
      query = '';
      sourceFilter = 0;
      limit = 20;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Widget card(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: context.colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: context.colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
  Widget title(String name, [Widget? action]) => Row(
    children: [
      Expanded(child: Text(name, style: titleStyle)),
      ?action,
    ],
  );
  Future<void> pick() async {
    final today = DateTime.now();
    final result = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (result != null && mounted) setState(() => selected = result);
  }

  Future<void> toggle(String item) async {
    HapticFeedback.selectionClick();
    await log.toggle(selected, item);
    refresh();
  }

  Widget week() {
    final today = dayPlus(DateTime.now(), 0);
    final start = dayPlus(
      selected.isBefore(dayPlus(today, -6)) ? selected : today,
      -6,
    );
    final list = List.generate(7, (i) => dayPlus(start, i));
    final local = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: PatternBanner(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 19),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        onPressed: pick,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 18,
                        ),
                        label: Text(
                          date(selected),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (selected != today)
                      TextButton(
                        onPressed: () => setState(() => selected = today),
                        child: Text(
                          strings.today,
                          style: const TextStyle(color: gold),
                        ),
                      ),
                  ],
                ),
                Row(
                  children: [
                    for (final d in list)
                      Expanded(
                        child: Semantics(
                          selected: d == selected,
                          label: '${date(d)}, ${log.prayers(d)}/5',
                          child: InkWell(
                            onTap: () => setState(() => selected = d),
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              children: [
                                Text(
                                  local.narrowWeekdays[d.weekday % 7],
                                  style: TextStyle(
                                    color: d == selected
                                        ? gold
                                        : Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                SizedBox.square(
                                  dimension: 32,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CircularProgressIndicator(
                                        value: log.prayers(d) / 5,
                                        strokeWidth: 2.5,
                                        strokeCap: StrokeCap.round,
                                        backgroundColor: Colors.white24,
                                        color: gold,
                                      ),
                                      Center(
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: d == selected ? gold : null,
                                          ),
                                          child: Text(
                                            '${d.day}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: d == selected
                                                  ? pine
                                                  : Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${strings.growthPrayersIn7Days}   ·   ${list.fold<int>(0, (total, d) => total + log.prayers(d))} / 35',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget prayerCard() {
    final n = log.prayers(selected);
    return card([
      title(strings.growthPrayerTracker, Text('$n / 5', style: titleStyle)),
      gap,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final i in obligations) Expanded(child: prayer(i))],
      ),
    ]);
  }

  Widget prayer(int i) {
    final value = log.checked(selected, 'p$i');
    final label = strings.prayerLabels[i];
    return Semantics(
      checked: value,
      button: true,
      child: InkWell(
        onTap: () => toggle('p$i'),
        borderRadius: BorderRadius.circular(15),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value
                    ? context.colors.primary
                    : context.colors.surfaceContainerHigh,
              ),
              child: Icon(
                value
                    ? Icons.check_rounded
                    : [
                        Icons.wb_twilight,
                        null,
                        Icons.light_mode_outlined,
                        Icons.sunny_snowing,
                        Icons.wb_twilight_rounded,
                        Icons.nightlight_outlined,
                      ][i],
                size: 21,
                color: value
                    ? context.colors.onPrimary
                    : context.colors.primary,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              style: TextStyle(
                color: context.colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> edit(
    String heading,
    String value, {
    bool long = false,
  }) async {
    return showDialog<String>(
      context: context,
      builder: (c) => Directionality(
        textDirection: Directionality.of(context),
        child: AlertDialog(
          scrollable: true,
          title: Text(heading),
          content: TextFormField(
            initialValue: value,
            autofocus: true,
            minLines: long ? 4 : 1,
            maxLines: long ? 9 : 2,
            maxLength: long ? 3000 : 60,
            onChanged: (v) => value = v,
            decoration: InputDecoration(
              hintText: long
                  ? strings.growthWhatStayedWithYouToday
                  : strings.growthReadTwoPages,
            ),
          ),
          actions: [
            const CloseButton(),
            FilledButton(
              onPressed: () => Navigator.pop(c, value.trim()),
              child: Text(save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> habit([String? id]) async {
    final value = await edit(
      id == null ? strings.growthAddHabit : strings.growthRename,
      id == null ? '' : log.name(id),
    );
    if (value == null || value.isEmpty || !mounted) return;
    if (id == null) {
      await log.create(value);
    } else {
      await log.prefs.setString('habit.$id', value);
    }
    refresh();
  }

  Future<bool> confirm(String prompt) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(prompt),
          actions: [
            const CloseButton(),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(strings.growthRemove),
            ),
          ],
        ),
      ) ??
      false;
  Widget habitsCard() {
    final today = DateUtils.isSameDay(selected, DateTime.now());
    final ids = log.habitsOn(selected);
    return card([
      title(habitLabel, addHabitButton(today)),
      if (ids.isEmpty)
        Text(
          today
              ? strings.growthChooseASmallPracticeToRepeatEach
              : strings.growthNoHabitsRecorded,
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
      for (final id in ids)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => toggle(id),
          leading: Icon(
            log.checked(selected, id)
                ? Icons.check_circle_rounded
                : Icons.circle_outlined,
            color: context.colors.primary,
          ),
          title: Text(log.name(id)),
          subtitle: Row(
            children: [
              for (int i = -6; i <= 0; i++)
                Container(
                  width: 12,
                  height: 4,
                  margin: const EdgeInsetsDirectional.only(end: 3, top: 6),
                  decoration: BoxDecoration(
                    color: log.checked(dayPlus(selected, i), id)
                        ? context.colors.primary
                        : context.colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          trailing: !today
              ? null
              : PopupMenuButton<int>(
                  onSelected: (n) async {
                    if (n == 0) {
                      habit(id);
                    } else if (await confirm(
                      strings.growthRemoveThisHabitFromYourRoutinePast,
                    )) {
                      await log.archive(id);
                      refresh();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 0, child: Text(strings.growthRename)),
                    PopupMenuItem(value: 1, child: Text(strings.growthRemove)),
                  ],
                ),
        ),
    ]);
  }

  Widget? addHabitButton(bool today) => today
      ? IconButton.filledTonal(
          tooltip: strings.growthAddHabit,
          onPressed: () => habit(),
          icon: const Icon(Icons.add),
        )
      : null;
  Future<void> write() async {
    final key = 'journal.${_day(selected)}';
    final old = log.entry(selected);
    final text = await edit(reflection, old, long: true);
    if (text == null || !mounted) return;
    if (text.isNotEmpty) {
      await log.prefs.setString(key, text);
    } else if (old.isNotEmpty &&
        await confirm(strings.growthRemoveThisReflection)) {
      await log.prefs.remove(key);
    }
    refresh();
  }

  Widget routine() {
    final p = log.prefs;
    final current = dayPlus(selected, 0).toIso8601String();
    int adhkar(int session) => p.getString('date$session') != current
        ? 0
        : [3008, 6093, 5503, 5485, 3006].fold<int>(
            0,
            (sum, id) => sum + (p.getInt('dhikr$session-$id') ?? 0),
          );
    final ayahs = khatamRead(p);
    return card([
      title(strings.growthReadingRemembrance),
      for (final (name, n, total, icon) in [
        (strings.morning, adhkar(0), 7, Icons.wb_sunny_outlined),
        (strings.evening, adhkar(1), 7, Icons.bedtime_outlined),
        (
          strings.growthKhatamPlan,
          ayahs,
          surahStarts.last - 1,
          Icons.auto_stories_outlined,
        ),
      ]) ...[
        gap,
        Row(
          children: [
            Icon(icon, size: 17, color: context.colors.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.colors.onSurface,
                ),
              ),
            ),
            Text('$n / $total'),
          ],
        ),
        const SizedBox(height: 7),
        LinearProgressIndicator(
          value: n / total,
          borderRadius: BorderRadius.circular(10),
          minHeight: 6,
          color: context.colors.primary,
          backgroundColor: context.colors.surfaceContainerHighest,
        ),
      ],
    ]);
  }

  Widget checkIn() {
    final mood = log.mood(selected);
    final value = log.entry(selected);
    return card([
      title(moodTitle),
      const SizedBox(height: 10),
      Wrap(
        spacing: 7,
        children: [
          for (int i = 0; i < moods.length; i++)
            ChoiceChip(
              showCheckmark: false,
              avatar: Icon(
                moodIcons[i],
                size: 17,
                color: context.colors.primary,
              ),
              label: Text(moods[i]),
              selected: mood == i,
              backgroundColor: context.colors.surface,
              onSelected: (enabled) async {
                final key = 'mood.${_day(selected)}';
                if (enabled) {
                  await log.prefs.setInt(key, i);
                } else {
                  await log.prefs.remove(key);
                }
                refresh();
              },
            ),
        ],
      ),
      const Divider(height: 30),
      title(
        reflection,
        IconButton(
          onPressed: write,
          tooltip: reflection,
          icon: const Icon(Icons.edit_outlined),
        ),
      ),
      InkWell(
        onTap: write,
        child: Text(
          value.isNotEmpty ? value : strings.growthWhatAreYouGratefulForToday,
          style: TextStyle(
            color: value.isEmpty
                ? context.colors.onSurfaceVariant
                : context.colors.onSurface,
            height: 1.5,
          ),
        ),
      ),
      gap,
      Row(
        children: [
          Icon(
            Icons.lock_outline,
            size: 15,
            color: context.colors.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              strings.growthSavedOnThisDeviceExcludedFromAi,
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    ]);
  }

  Widget searchBox() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      key: ValueKey(tab),
      onChanged: (s) => setState(() => query = s.toLowerCase().trim()),
      decoration: InputDecoration(
        fillColor: context.colors.surfaceContainer,
        prefixIcon: const Icon(Icons.search),
        hintText: strings.search,
      ),
    ),
  );
  List<Widget> history() {
    final dates = log.entries
        .where(
          (d) =>
              '${date(d)} ${log.entry(d)} ${log.mood(d) == null ? '' : moods[log.mood(d)!]}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
    return [
      searchBox(),
      if (dates.isEmpty)
        card([Text(strings.growthYourReflectionsAndMoodCheckInsWill)]),
      for (final d in dates)
        card([
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Seal(
              child: Icon(
                log.mood(d) == null
                    ? Icons.edit_outlined
                    : moodIcons[log.mood(d)!],
              ),
            ),
            title: Text(date(d), style: titleStyle),
            subtitle: log.mood(d) == null ? null : Text(moods[log.mood(d)!]),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              selected = d;
              switchTab(0);
            },
          ),
          if (log.entry(d).isNotEmpty)
            Text(
              log.entry(d),
              style: TextStyle(height: 1.55, color: context.colors.onSurface),
            ),
        ]),
    ];
  }

  List<Widget> saved() {
    final prefs = log.prefs;
    final ids = <int>{
      for (final id in prefs.getStringList('q.bookmarks') ?? <String>[])
        int.parse(id),
      for (final key in prefs.getKeys())
        if (key.startsWith('q.note.')) int.parse(key.split('.').last),
    };
    final records = [
      for (final id in ids.toList().reversed)
        (
          surah(id),
          ayah(id),
          '${chapters.split(" ")[surah(id) - 1]} · ${reference(id)}',
          prefs.getString('q.note.$id') ?? '',
        ),
      for (final n
          in (prefs.getStringList('savedHadith') ?? <String>[]).reversed)
        (0, int.parse(n), 'HadeethEnc #$n', ''),
    ];
    final labels = [
      strings.all,
      strings.quran,
      strings.hadith,
      strings.growthNotes,
    ];
    final matches = records
        .where(
          (r) =>
              sourceFilter == 0 ||
              sourceFilter == 1 && r.$1 > 0 ||
              sourceFilter == 2 && r.$1 == 0 ||
              sourceFilter == 3 && r.$4.isNotEmpty,
        )
        .toList();
    return [
      searchBox(),
      Wrap(
        spacing: 6,
        children: [
          for (final (i, label) in labels.indexed)
            ChoiceChip(
              label: Text(label),
              showCheckmark: false,
              selected: i == sourceFilter,
              onSelected: (_) => setState(() => sourceFilter = i),
            ),
        ],
      ),
      gap,
      if (matches.isEmpty)
        card([Text(strings.growthBookmarkAnAyahOrSaveAHadith)])
      else if (widget.daily.corpus == null)
        Text(strings.libraryUnavailable)
      else
        FutureBuilder<List<(Passage, String)>>(
          future: resolve(matches),
          builder: (c, snap) {
            if (snap.hasError) {
              return Text(strings.libraryUnavailable);
            }
            if (snap.connectionState != ConnectionState.done || !snap.hasData) {
              return const LinearProgressIndicator();
            }
            final shown = snap.data!
                .where(
                  (e) =>
                      '${strings.sourceLabel(e.$1)} ${e.$1.quran ? chapters.split(" ")[e.$1.chapter - 1] : ''} ${e.$1.text(lang)} ${e.$1.text(2)} ${e.$2}'
                          .toLowerCase()
                          .contains(query),
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (shown.isEmpty) Text(strings.growthNoMatches),
                for (final (p, note) in shown.take(limit))
                  Column(
                    key: ValueKey(p.id),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 14, 10, 4),
                          child: Text(
                            note,
                            style: TextStyle(
                              color: context.colors.primary,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      PassageView(
                        p,
                        lang,
                        widget.daily.speak,
                        ask: widget.daily.ask,
                        onSaved: refresh,
                      ),
                    ],
                  ),
                if (shown.length > limit)
                  TextButton(
                    onPressed: () => setState(() => limit += 20),
                    child: Text(strings.growthShowMore),
                  ),
              ],
            );
          },
        ),
    ];
  }

  String? recordKey;
  Future<List<(Passage, String)>>? recordsFuture;
  Future<List<(Passage, String)>> resolve(
    List<(int, int, String, String)> records,
  ) {
    final key = records.map((r) => r.$3).join(',');
    if (key != recordKey) {
      recordKey = key;
      recordsFuture = Future.wait([
        for (final r in records)
          widget.daily.corpus!
              .ref(r.$1, r.$2)
              .then((rows) => (rows.first, r.$4)),
      ]);
    }
    return recordsFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final labels = [strings.growthDaily, journal, library];
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
          child: Row(
            children: [
              for (final (i, label) in labels.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Text(label),
                    labelStyle: TextStyle(
                      color: i == tab
                          ? context.colors.onPrimary
                          : context.colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: context.colors.primary,
                    selected: tab == i,
                    showCheckmark: false,
                    onSelected: (_) => switchTab(i),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: tab == 0
                ? [
                    week(),
                    prayerCard(),
                    habitsCard(),
                    checkIn(),
                    if (DateUtils.isSameDay(selected, DateTime.now()))
                      routine(),
                  ]
                : tab == 1
                ? history()
                : saved(),
          ),
        ),
      ],
    );
  }
}
