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
  String get growthTitle =>
      t('Spiritual growth', 'ആത്മീയ വളർച്ച', 'النمو الروحي');
  Widget growthLink() {
    final p = prefs;
    if (p == null) return const SizedBox.shrink();
    final log = GrowthLog(p);
    final n = log.prayers(now);
    final habits = log.habits;
    final done = habits.where((id) => log.checked(now, id)).length;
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
                    color: pine,
                    backgroundColor: const Color(0xffe7f1eb),
                  ),
                  Center(
                    child: Text(
                      '$n/5',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: ink,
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
                        ? t(
                            'Prayers · Habits · Journal',
                            'നമസ്കാരം · ശീലങ്ങൾ · ഡയറി',
                            'الصلاة · العادات · اليوميات',
                          )
                        : '$prayers  $n/5  ·  ${t("Habits", "ശീലങ്ങൾ", "العادات")}  $done/${habits.length}',
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: pine),
          ],
        ),
      ),
      tap: () => page(growthTitle, (_) => _Growth(log, widget)),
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
  String t(String a, String b, String c) => [a, b, c][lang];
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

  String get habitLabel =>
      t('Daily habits', 'ദൈനംദിന ശീലങ്ങൾ', 'العادات اليومية');
  String get journal => t('Journal', 'ഡയറി', 'اليوميات');
  String get library => t('My library', 'എന്റെ ശേഖരം', 'مكتبتي');
  String get reflection => t('Reflection', 'ചിന്തകൾ', 'تأمل');
  String get save => t('Save', 'സൂക്ഷിക്കുക', 'حفظ');
  String get moodTitle =>
      t('How do you feel?', 'ഇപ്പോൾ എങ്ങനെ തോന്നുന്നു?', 'كيف تشعر؟');
  List<String> get moods => [
    t('Calm', 'ശാന്തി', 'سكينة'),
    t('Grateful', 'നന്ദി', 'امتنان'),
    t('Hopeful', 'പ്രതീക്ഷ', 'أمل'),
    t('Worried', 'ആശങ്ക', 'قلق'),
    t('Sad', 'ദുഃഖം', 'حزن'),
    t('Tired', 'ക്ഷീണം', 'إرهاق'),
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
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xffe4ebe5)),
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
                          t('Today', 'ഇന്ന്', 'اليوم'),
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
                                                  ? ink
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
                  '${t("Prayers in 7 days", "7 ദിവസത്തെ നമസ്കാരങ്ങൾ", "الصلوات خلال ٧ أيام")}   ·   ${list.fold<int>(0, (total, d) => total + log.prayers(d))} / 35',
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
      title(
        t('Prayer tracker', 'നമസ്കാര രേഖ', 'تتبع الصلاة'),
        Text('$n / 5', style: titleStyle),
      ),
      gap,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final i in obligations) Expanded(child: prayer(i))],
      ),
    ]);
  }

  Widget prayer(int i) {
    final value = log.checked(selected, 'p$i');
    final label = prayerNames[lang][i];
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
                color: value ? pine : const Color(0xffedf4f0),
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
                color: value ? gold : pine,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              style: const TextStyle(
                color: ink,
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
        textDirection: lang == 2 ? TextDirection.rtl : TextDirection.ltr,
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
                  ? t(
                      'What stayed with you today?',
                      'ഇന്ന് മനസ്സിൽ നിറഞ്ഞത് എന്താണ്?',
                      'ماذا بقي في ذهنك اليوم؟',
                    )
                  : t('Read two pages', 'രണ്ട് പേജ് വായിക്കുക', 'قراءة صفحتين'),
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
      id == null
          ? t('Add habit', 'ശീലം ചേർക്കുക', 'إضافة عادة')
          : t('Rename', 'പേര് മാറ്റുക', 'تغيير الاسم'),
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
              child: Text(t('Remove', 'നീക്കുക', 'إزالة')),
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
              ? t(
                  'Choose a small practice to repeat each day.',
                  'ദിവസവും ചെയ്യാനുള്ള ഒരു ശീലം ചേർക്കൂ.',
                  'اختر عملا صغيرا تكرره كل يوم.',
                )
              : t(
                  'No habits recorded',
                  'ശീലങ്ങൾ രേഖപ്പെടുത്തിയിട്ടില്ല',
                  'لم تسجل عادات',
                ),
          style: const TextStyle(color: muted),
        ),
      for (final id in ids)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => toggle(id),
          leading: Icon(
            log.checked(selected, id)
                ? Icons.check_circle_rounded
                : Icons.circle_outlined,
            color: pine,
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
                        ? pine
                        : const Color(0xffdde9e3),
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
                      t(
                        'Remove this habit from your routine? Past check-ins are kept.',
                        'ഈ ശീലം നീക്കണോ? മുൻ രേഖകൾ നിലനിൽക്കും.',
                        'إزالة العادة مع حفظ السجل السابق؟',
                      ),
                    )) {
                      await log.archive(id);
                      refresh();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 0,
                      child: Text(t('Rename', 'പേര് മാറ്റുക', 'تغيير الاسم')),
                    ),
                    PopupMenuItem(
                      value: 1,
                      child: Text(t('Remove', 'നീക്കുക', 'إزالة')),
                    ),
                  ],
                ),
        ),
    ]);
  }

  Widget? addHabitButton(bool today) => today
      ? IconButton.filledTonal(
          tooltip: t('Add habit', 'ശീലം ചേർക്കുക', 'إضافة عادة'),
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
        await confirm(
          t('Remove this reflection?', 'ഈ കുറിപ്പ് നീക്കണോ?', 'حذف التأمل؟'),
        )) {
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
      title(t('Reading & remembrance', 'വായനയും ദിക്റും', 'القراءة والذكر')),
      for (final (name, n, total, icon) in [
        (
          t('Morning Adhkar', 'പ്രഭാത ദിക്റുകൾ', 'أذكار الصباح'),
          adhkar(0),
          7,
          Icons.wb_sunny_outlined,
        ),
        (
          t('Evening Adhkar', 'സായാഹ്ന ദിക്റുകൾ', 'أذكار المساء'),
          adhkar(1),
          7,
          Icons.bedtime_outlined,
        ),
        (
          t('Khatam plan', 'ഖത്മ് പദ്ധതി', 'خطة الختم'),
          ayahs,
          surahStarts.last - 1,
          Icons.auto_stories_outlined,
        ),
      ]) ...[
        gap,
        Row(
          children: [
            Icon(icon, size: 17, color: pine),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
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
          color: pine,
          backgroundColor: const Color(0xffe7f1eb),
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
              avatar: Icon(moodIcons[i], size: 17, color: pine),
              label: Text(moods[i]),
              selected: mood == i,
              backgroundColor: paper,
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
          value.isNotEmpty
              ? value
              : t(
                  'What are you grateful for today?',
                  'ഇന്ന് എന്തിനാണ് നന്ദിയുള്ളത്?',
                  'ما الذي تشعر بالامتنان له اليوم؟',
                ),
          style: TextStyle(color: value.isEmpty ? muted : ink, height: 1.5),
        ),
      ),
      gap,
      Row(
        children: [
          const Icon(Icons.lock_outline, size: 15, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              t(
                'Saved on this device · Excluded from AI',
                'ഫോണിൽ മാത്രം · AI ഉപയോഗിക്കില്ല',
                'محفوظ على الجهاز ولا يرسل إلى الذكاء الاصطناعي',
              ),
              style: const TextStyle(color: muted, fontSize: 12),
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
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search),
        hintText: t('Search', 'തിരയുക', 'بحث'),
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
        card([
          Text(
            t(
              'Your reflections and mood check-ins will appear here.',
              'കുറിപ്പുകളും വികാരങ്ങളും ഇവിടെ കാണാം.',
              'ستظهر تأملاتك ومشاعرك هنا.',
            ),
          ),
        ]),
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
              style: const TextStyle(height: 1.55, color: ink),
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
      t('All', 'എല്ലാം', 'الكل'),
      t('Quran', 'ഖുർആൻ', 'القرآن'),
      t('Hadith', 'ഹദീസ്', 'الحديث'),
      t('Notes', 'കുറിപ്പുകൾ', 'ملاحظات'),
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
        card([
          Text(
            t(
              'Bookmark an ayah or save a Hadith to find it here.',
              'ആയത്തോ ഹദീസോ സൂക്ഷിച്ചാൽ ഇവിടെ കാണാം.',
              'احفظ آية أو حديثا لتجده هنا.',
            ),
          ),
        ])
      else if (widget.daily.corpus == null)
        Text(t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'))
      else
        FutureBuilder<List<(Passage, String)>>(
          future: resolve(matches),
          builder: (c, snap) {
            if (snap.hasError) {
              return Text(
                t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'),
              );
            }
            if (snap.connectionState != ConnectionState.done || !snap.hasData) {
              return const LinearProgressIndicator();
            }
            final shown = snap.data!
                .where(
                  (e) =>
                      '${e.$1.label} ${e.$1.quran ? chapters.split(" ")[e.$1.chapter - 1] : ''} ${e.$1.text(lang)} ${e.$1.text(2)} ${e.$2}'
                          .toLowerCase()
                          .contains(query),
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (shown.isEmpty) Text(t('No matches', 'ഫലമില്ല', 'لا نتائج')),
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
                            style: const TextStyle(
                              color: pine,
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
                    child: Text(t('Show more', 'കൂടുതൽ', 'المزيد')),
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
    final labels = [t('Daily', 'ദിവസം', 'يومي'), journal, library];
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
                      color: i == tab ? Colors.white : pine,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: pine,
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
