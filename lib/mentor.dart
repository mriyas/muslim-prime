part of 'daily.dart';

extension _Mentor on _AcademyState {
  String get studioTitle => strings.mentorStudyStudio;
  String get reciteTitle => strings.dailyRecitationCheck;
  String get libraryTitle => strings.mentorScholarlyLibrary;
  String get tutorTitle => strings.mentorPersonalTutor;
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
      subtitle: Text(strings.mentorReciteTutorTafsir),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await home.page(studioTitle, (_) => _MentorPage(this));
        refresh();
      },
    ),
  );
  void recite([int? start]) => home.page(
    reciteTitle,
    (_) => _Rehearsal(this, start),
    settings: const WithoutAppBanner(),
  );
  void library([int? start]) => home.page(
    libraryTitle,
    (_) => _Shelves(this, start),
    settings: const WithoutAppBanner(),
  );
  Future<void> askVerse(int id) async {
    final rows = await home.widget.corpus?.ref(surah(id), ayah(id));
    if (!mounted) return;
    if (rows == null || rows.isEmpty) {
      home.message(strings.libraryUnavailable);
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
    final strings = h.strings;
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
    ) {
      final (background, foreground) = _trackColors(context.colors, i);
      return h.home.panel(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: foreground),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: titleStyle),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: TextStyle(
                        color: context.colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.colors.onSurfaceVariant),
            ],
          ),
        ),
        tap: go,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        h.home._banner(
          h.tutorTitle,
          strings.contentLabel(current.title[h.lang]),
          missed.contains(current.id)
              ? strings.mentorYouMissedThisQuestionRevisitItsExample
              : count == queue.length
              ? strings.mentorARefresherFromYourLeastRecentPractice
              : strings.mentorNextUnfinishedLessonInYourChosenSubject,
          emblem: Icons.auto_awesome_rounded,
          button: h.home._button(
            missed.contains(current.id)
                ? h.tryAgain
                : strings.mentorStudyThisLesson,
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
              Expanded(child: Text(strings.mentorYourFocus, style: titleStyle)),
              Text(
                '$count / ${queue.length}',
                style: TextStyle(
                  color: context.colors.primary,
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
            '${strings.quran} ${reference(id)}  ·  ${h.path(track)}',
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: () => h.askVerse(id),
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(strings.coachAskAboutAyah),
              ),
              TextButton.icon(
                onPressed: () => h.library(id),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: Text(strings.mentorCompareTafsir),
              ),
            ],
          ),
        ]),
        gap,
        portal(
          2,
          Icons.graphic_eq_rounded,
          h.reciteTitle,
          '${reference(retry ?? last)}  ·  ${retry == null ? strings.mentorListenAndRecite : strings.mentorReviewThisAyah}',
          () async {
            await h.home.page(
              h.reciteTitle,
              (_) => _Rehearsal(h, retry ?? last),
              settings: const WithoutAppBanner(),
            );
            if (mounted) setState(() {});
          },
        ),
        gap,
        portal(
          0,
          Icons.local_library_outlined,
          h.libraryTitle,
          strings.mentorCompareTafsirAndExploreHadithExplanations,
          () => h.library(),
        ),
      ],
    );
  }
}
