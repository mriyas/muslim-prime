part of 'daily.dart';

extension _Mentor on _AcademyState {
  String get studioTitle =>
      t('Study studio', 'പഠന സ്റ്റുഡിയോ', 'استوديو الدراسة');
  String get reciteTitle =>
      t('Recitation check', 'പാരായണ പരിശീലനം', 'مراجعة التلاوة');
  String get libraryTitle =>
      t('Scholarly library', 'വ്യാഖ്യാന ഗ്രന്ഥശാല', 'مكتبة الشروح');
  String get tutorTitle => t('Personal tutor', 'വ്യക്തിഗത പഠനം', 'معلّمي');
  List<String> get mistakes => prefs.getStringList('mentor.missed') ?? [];
  void remember(Lesson l, bool correct) {
    final list = mistakes..remove(l.id);
    if (!correct) list.add(l.id);
    prefs.setStringList('mentor.missed', list);
    final recent = prefs.getStringList('mentor.recent') ?? [];
    recent.remove(l.id);
    prefs.setStringList('mentor.recent', [...recent, l.id]);
  }

  Widget mentorEntry() => home.panel(
    ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      leading: const Seal(child: Icon(Icons.auto_awesome_rounded)),
      title: Text(studioTitle, style: titleStyle),
      subtitle: Text(
        t(
          'Recite · Tutor · Tafsir',
          'പാരായണം · പരിശീലനം · തഫ്സീർ',
          'تلاوة · تدريب · تفسير',
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await home.page(studioTitle, (_) => _MentorPage(this));
        refresh();
      },
    ),
  );
  void recite([int? start]) =>
      home.page(reciteTitle, (_) => _Rehearsal(this, start));
  void library([int? start]) =>
      home.page(libraryTitle, (_) => _Shelves(this, start));
  Future<void> askVerse(int id) async {
    final rows = await home.widget.corpus?.ref(surah(id), ayah(id));
    if (!mounted) return;
    if (rows == null || rows.isEmpty) {
      home.message(
        t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'),
      );
      return;
    }
    home.widget.ask?.call(rows.first);
  }
}

class _MentorPage extends StatefulWidget {
  final _AcademyState hub;
  const _MentorPage(this.hub);
  @override
  State<_MentorPage> createState() => _MentorPageState();
}

class _MentorPageState extends State<_MentorPage> {
  _AcademyState get h => widget.hub;
  late int track =
      h.prefs.getInt('mentor.track') ??
      lessons.where((l) => h.mistakes.contains(l.id)).firstOrNull?.track ??
      2;
  @override
  Widget build(BuildContext context) {
    final t = h.t;
    final missed = h.mistakes;
    final queue = tutorPlan(
      track,
      h.done,
      missed,
      h.prefs.getStringList('mentor.recent') ?? [],
    );
    final current = queue.first;
    final count = queue.where((e) => h.done.contains(e.id)).length;
    final id = surahStarts[current.chapter - 1] + current.verse - 1;
    final last = h.prefs.getInt('mentor.verse') ?? 1;
    final retry = h.prefs.getInt('mentor.retry');
    Widget portal(
      int i,
      IconData icon,
      String name,
      String desc,
      VoidCallback go,
    ) => h.home.panel(
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _tints[i],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: _inks[i]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: titleStyle),
                  const SizedBox(height: 4),
                  Text(desc, style: const TextStyle(color: muted, height: 1.4)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: muted),
          ],
        ),
      ),
      tap: go,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        h.home._banner(
          h.tutorTitle,
          current.title[h.lang],
          missed.contains(current.id)
              ? t(
                  'You missed this question. Revisit its example before trying again.',
                  'തെറ്റിയ ചോദ്യത്തിന്റെ ഉദാഹരണം വീണ്ടും പഠിക്കൂ.',
                  'راجع مثال السؤال الذي أخطأت فيه ثم حاول مجددًا.',
                )
              : count == queue.length
              ? t(
                  'A refresher from your least recent practice.',
                  'മുൻപ് പഠിച്ചത് ഓർത്തെടുക്കാം.',
                  'راجع درسًا لم تتدرب عليه مؤخرًا.',
                )
              : t(
                  'Next unfinished lesson in your chosen subject.',
                  'തിരഞ്ഞെടുത്ത വിഷയത്തിലെ അടുത്ത പാഠം.',
                  'الدرس التالي في مسارك المختار.',
                ),
          emblem: Icons.auto_awesome_rounded,
          button: h.home._button(
            missed.contains(current.id)
                ? h.tryAgain
                : t('Study this lesson', 'പാഠം പഠിക്കുക', 'ادرس الدرس'),
            Icons.play_arrow_rounded,
            () async {
              await h.study(current);
              if (mounted) setState(() {});
            },
            light: true,
          ),
        ),
        gap,
        h.panel([
          Row(
            children: [
              Expanded(
                child: Text(
                  t('Your focus', 'പഠന വിഷയം', 'مجال التركيز'),
                  style: titleStyle,
                ),
              ),
              Text(
                '$count / ${queue.length}',
                style: const TextStyle(
                  color: pine,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          gap,
          h.meter(count / queue.length),
          gap,
          Wrap(
            spacing: 7,
            runSpacing: 5,
            children: [
              for (int i = 0; i < 4; i++)
                ChoiceChip(
                  label: Text(h.path(i)),
                  selected: track == i,
                  onSelected: (_) {
                    setState(() => track = i);
                    h.prefs.setInt('mentor.track', i);
                  },
                ),
            ],
          ),
          const Divider(height: 24),
          Text(
            'Quran ${reference(id)}  ·  ${h.path(track)}',
            style: const TextStyle(color: muted),
          ),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: () => h.askVerse(id),
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(
                  t('Ask about ayah', 'ആയത്ത് ചോദിക്കുക', 'اسأل عن الآية'),
                ),
              ),
              TextButton.icon(
                onPressed: () => h.library(id),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: Text(
                  t('Compare tafsir', 'തഫ്സീർ താരതമ്യം', 'قارن التفاسير'),
                ),
              ),
            ],
          ),
        ]),
        gap,
        portal(
          2,
          Icons.graphic_eq_rounded,
          h.reciteTitle,
          '${reference(retry ?? last)}  ·  ${retry == null ? t("Listen and recite", "കേട്ട് ഓതുക", "استمع واتل") : t("Review this ayah", "ആയത്ത് ആവർത്തിക്കുക", "راجع الآية")}',
          () async {
            await h.home.page(
              h.reciteTitle,
              (_) => _Rehearsal(h, retry ?? last),
            );
            if (mounted) setState(() {});
          },
        ),
        gap,
        portal(
          0,
          Icons.local_library_outlined,
          h.libraryTitle,
          t(
            'Compare tafsir and explore Hadith explanations',
            'തഫ്സീറും ഹദീസ് വിശദീകരണങ്ങളും',
            'تفسير القرآن وشروح الحديث',
          ),
          () => h.library(),
        ),
      ],
    );
  }
}
