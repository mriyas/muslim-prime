part of 'daily.dart';

const _subjects = [
  Icons.child_care_rounded,
  Icons.translate_rounded,
  Icons.graphic_eq_rounded,
  Icons.route_rounded,
];
const _tints = [
  Color(0xffffe7c2),
  Color(0xffd2efe5),
  Color(0xffe6e3ff),
  Color(0xffd9eaf9),
];
const _inks = [Color(0xff8f4e0d), pine, Color(0xff554798), Color(0xff265a85)];

class _BookArt extends CustomPainter {
  const _BookArt();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 112, size.height / 94);
    void draw(Path path, Color color) =>
        c.drawPath(path, Paint()..color = color);
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.translate(56, 0);
      c.scale(sign, 1);
      draw(
        Path()
          ..moveTo(0, 54)
          ..lineTo(43, 37)
          ..lineTo(51, 67)
          ..quadraticBezierTo(23, 68, 0, 84)
          ..close(),
        const Color(0xffb88740),
      );
      draw(
        Path()
          ..moveTo(0, 51)
          ..lineTo(42, 36)
          ..lineTo(49, 63)
          ..quadraticBezierTo(22, 65, 0, 80)
          ..close(),
        gold,
      );
      draw(
        Path()
          ..moveTo(0, 47)
          ..quadraticBezierTo(19, 30, 39, 30)
          ..lineTo(46, 59)
          ..quadraticBezierTo(22, 60, 0, 76)
          ..close(),
        sign < 0 ? const Color(0xfffff8e8) : const Color(0xffffedc9),
      );
      for (int j = 0; j < 3; j++) {
        c.drawPath(
          Path()
            ..moveTo(7, 48 + 6.0 * j)
            ..quadraticBezierTo(20, 40 + 6.0 * j, 34, 38 + 6.0 * j),
          Paint()
            ..color = const Color(0xffd1aa70)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
      }
      c.restore();
    }
    draw(
      Path()
        ..moveTo(75, 60)
        ..lineTo(84, 57)
        ..lineTo(89, 82)
        ..lineTo(83, 78)
        ..lineTo(79, 85)
        ..close(),
      const Color(0xffec997a),
    );
    for (final (x, y, r) in [
      (57.0, 18.0, 12.0),
      (32.0, 12.0, 4.0),
      (82.0, 18.0, 5.0),
    ]) {
      draw(
        Path()..addPolygon([
          for (int i = 0; i < 8; i++)
            Offset(x, y) +
                Offset.fromDirection(i * math.pi / 4, i.isEven ? r : r * .32),
        ], true),
        gold,
      );
    }
  }

  @override
  bool shouldRepaint(_BookArt old) => false;
}

extension _LearningEntry on _DailyState {
  String get academy => t('Learn', 'പഠനം', 'تعلّم');
  Widget learningLink() => panel(
    PatternBanner(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 13, 13, 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          academy,
                          style: titleStyle.copyWith(
                            color: Colors.white,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: gold),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t(
                      'Children · Arabic · Tajweed · Seerah',
                      'കുട്ടികൾ · അറബി · തജ്‌വീദ് · സീറ',
                      'الأطفال · العربية · التجويد · السيرة',
                    ),
                    style: const TextStyle(
                      color: Color(0xffe0f5eb),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const CustomPaint(size: Size(80, 67), painter: _BookArt()),
          ],
        ),
      ),
    ),
    tap: () async {
      final store = prefs ?? await SharedPreferences.getInstance();
      if (mounted) await page(academy, (_) => _Academy(this, store));
    },
  );
}

class _Academy extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences prefs;
  final int? recitation;
  final PhoneSession? session;
  const _Academy(this.home, this.prefs, {this.recitation, this.session});
  @override
  State<_Academy> createState() => _AcademyState();
}

typedef _QuestionData = ({
  String prompt,
  List<String> choices,
  String explanation,
  String? sample,
  Lesson? lesson,
});

class _AcademyState extends State<_Academy> {
  _DailyState get home => widget.home;
  SharedPreferences get prefs => widget.prefs;
  int get lang => home.lang;
  String t(String en, String ml, String ar) => home.t(en, ml, ar);
  String path(int track) => learningPaths[track][lang];
  List<Lesson> units(int track) =>
      lessons.where((e) => e.track == track).toList();
  Set<String> get done =>
      (prefs.getStringList('learn.completed') ?? []).toSet();
  String get quizzes => t('Quizzes', 'ക്വിസുകൾ', 'الاختبارات');
  String get alphabetTitle =>
      t('Arabic alphabet', 'അറബി അക്ഷരമാല', 'الحروف العربية');
  String get next => t('Next', 'അടുത്തത്', 'التالي');
  String get complete => t('completed', 'പൂർത്തിയായി', 'مكتملة');
  String get tryAgain => t('Try again', 'വീണ്ടും ശ്രമിക്കൂ', 'حاول مجددا');
  void refresh() {
    if (mounted) setState(() {});
  }

  Widget art(int track, {double size = 48}) => Container(
    height: size,
    width: size,
    decoration: BoxDecoration(
      color: _tints[track],
      borderRadius: BorderRadius.circular(17),
    ),
    child: Icon(_subjects[track], color: _inks[track], size: size * .53),
  );
  Widget text(String value) => Text(
    value,
    style: const TextStyle(fontSize: 16, height: 1.55, color: ink),
  );
  Widget meter(double value, {bool dark = false}) => LinearProgressIndicator(
    value: value,
    borderRadius: BorderRadius.circular(12),
    minHeight: 6,
    color: dark ? gold : pine,
    backgroundColor: dark ? Colors.white24 : const Color(0xffe1eee8),
  );
  Widget panel(List<Widget> items) => home.panel(
    Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    ),
  );
  Widget heading(String value) =>
      Text(value, style: titleStyle.copyWith(fontSize: 21));
  Widget sample(String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
    margin: const EdgeInsets.only(bottom: 16),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xfffff5df),
      borderRadius: BorderRadius.circular(20),
    ),
    child: ArabicPassage(
      value,
      selectable: false,
      style: const TextStyle(fontSize: 34, height: 2, color: ink),
    ),
  );
  Widget action(String title, IconData icon, VoidCallback onTap) =>
      FilledButton.icon(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(title, textAlign: TextAlign.center),
      );
  Widget banner(String title, String line, {double? progress, Widget? child}) =>
      ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: PatternBanner(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line,
                            style: const TextStyle(
                              color: gold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const CustomPaint(size: Size(84, 71), painter: _BookArt()),
                  ],
                ),
                if (progress != null) ...[gap, meter(progress, dark: true)],
                if (child != null) ...[gap, child],
              ],
            ),
          ),
        ),
      );
  Widget tile(int i) {
    final collection = units(i);
    final n = collection.where((e) => done.contains(e.id)).length;
    final subtitle = [
      t('Everyday kindness', 'നല്ല ശീലങ്ങൾ', 'أخلاق يومية'),
      t('Letters & words', 'അക്ഷരങ്ങളും വാക്കുകളും', 'حروف وكلمات'),
      t('Listen & practise', 'കേട്ട് പഠിക്കാം', 'استمع وتدرب'),
      t('Life of the Prophet ﷺ', 'നബിചരിത്രം', 'حياة النبي ﷺ'),
    ][i];
    return home.panel(
      Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                art(i, size: 40),
                const Spacer(),
                Text(
                  '$n / ${collection.length}',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            gap,
            Text(path(i), style: titleStyle),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: muted, height: 1.45)),
            gap,
            meter(n / collection.length),
          ],
        ),
      ),
      tap: () => openPath(i),
    );
  }

  Widget get quizTile => home.panel(
    ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: const Seal(child: Icon(Icons.quiz_outlined)),
      title: Text(quizzes, style: titleStyle),
      subtitle: Text(
        t('Mixed practice & review', 'പരിശീലനവും ആവർത്തനവും', 'تدريب ومراجعة'),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: openQuizzes,
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (widget.recitation != null) {
      return _Rehearsal(this, widget.recitation, session: widget.session);
    }
    final finished = done;
    final remaining = lessons.where((e) => !finished.contains(e.id));
    final resume =
        remaining
            .where((e) => e.id == prefs.getString('learn.last'))
            .firstOrNull ??
        remaining.firstOrNull;
    final n = lessons.length - remaining.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
      children: [
        banner(
          resume?.title[lang] ??
              t(
                'All lessons complete',
                'എല്ലാ പാഠങ്ങളും പൂർത്തിയായി',
                'أتممت جميع الدروس',
              ),
          '$n / ${lessons.length}  ·  $complete',
          progress: n / lessons.length,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: ink,
            ),
            onPressed: () => resume == null ? openQuizzes() : study(resume),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              resume == null
                  ? quizzes
                  : n == 0
                  ? t('Start learning', 'പഠനം തുടങ്ങാം', 'ابدأ التعلم')
                  : t('Continue learning', 'പഠനം തുടരുക', 'تابع التعلم'),
            ),
          ),
        ),
        gap,
        worshipEntry(),
        gap,
        quizTile,
        gap,
        mentorEntry(),
        gap,
        heading(t('Learning paths', 'പഠന വഴികൾ', 'مسارات التعلم')),
        gap,
        for (final i in [0, 2]) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(i)),
                const SizedBox(width: 12),
                Expanded(child: tile(i + 1)),
              ],
            ),
          ),
          gap,
        ],
      ],
    );
  }

  Future<void> openPath(int i) async {
    final collection = units(i);
    await home.page(
      path(i),
      (_) => StatefulBuilder(
        builder: (c, update) {
          final n = collection.where((e) => done.contains(e.id)).length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              banner(
                path(i),
                '$n / ${collection.length}  ·  $complete',
                progress: n / collection.length,
              ),
              gap,
              if (i == 1) ...[
                home.panel(
                  ListTile(
                    leading: art(i),
                    title: Text(alphabetTitle),
                    subtitle: Text(t('28 letters', '28 അക്ഷരങ്ങൾ', '٢٨ حرفا')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: letters,
                  ),
                ),
                gap,
              ],
              for (final (j, e) in collection.indexed) ...[
                home.panel(
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 6,
                    ),
                    leading: Seal(
                      child: done.contains(e.id)
                          ? const Icon(Icons.check_rounded)
                          : Text(
                              two(j + 1),
                              style: const TextStyle(
                                color: pine,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    title: Text(
                      e.title[lang],
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${i == 3 && e.example.isNotEmpty ? "${e.example}  ·  " : ""}${t("Quran", "ഖുർആൻ", "القرآن")} ${e.chapter}:${e.verse}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await study(e);
                      if (c.mounted) update(() {});
                    },
                  ),
                ),
                const SizedBox(height: 9),
              ],
              action(quizzes, Icons.quiz_outlined, () => runQuiz(i)),
            ],
          );
        },
      ),
    );
    refresh();
  }

  Future<void> study(Lesson lesson) async {
    prefs.setString('learn.last', lesson.id);
    await home.page(path(lesson.track), (_) => _LessonView(this, lesson));
    refresh();
  }

  Future<void> mark(Lesson e) async {
    final ids = done..add(e.id);
    await prefs.setStringList('learn.completed', ids.toList());
    final remaining = units(e.track).where((u) => !ids.contains(u.id));
    if (remaining.isNotEmpty) {
      await prefs.setString('learn.last', remaining.first.id);
    }
    refresh();
  }

  String letter(int i) => lang == 2 ? arabicLetterNames[i] : letterNames[i];
  Future<void> letters() async {
    int selected = 0;
    await home.page(
      alphabetTitle,
      (_) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            panel([
              sample(alphabet[selected]),
              Center(
                child: heading(
                  '${letterNames[selected]}  ·  ${arabicLetterNames[selected]}',
                ),
              ),
              gap,
              hint(
                t(
                  'Read from right to left. Tap a letter to see its name.',
                  'വലത്തുനിന്ന് ഇടത്തേക്ക് വായിക്കൂ. പേര് കാണാൻ അക്ഷരം അമർത്തൂ.',
                  'اقرأ من اليمين إلى اليسار واضغط على الحرف لعرض اسمه.',
                ),
              ),
            ]),
            gap,
            Directionality(
              textDirection: TextDirection.rtl,
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: MediaQuery.sizeOf(c).width < 365 ? 5 : 6,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [
                  for (int i = 0; i < alphabet.length; i++)
                    Semantics(
                      button: true,
                      selected: i == selected,
                      label: letter(i),
                      child: Material(
                        borderRadius: BorderRadius.circular(15),
                        color: selected == i ? pine : Colors.white,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () => update(() => selected = i),
                          child: Center(
                            child: FittedBox(
                              child: ArabicPassage(
                                alphabet[i],
                                selectable: false,
                                style: TextStyle(
                                  fontSize: 27,
                                  height: 1.6,
                                  color: selected == i ? gold : ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            gap,
            action(quizzes, Icons.quiz_rounded, () => runQuiz(4)),
          ],
        ),
      ),
    );
  }

  Widget hint(String s) =>
      Text(s, style: const TextStyle(color: muted, height: 1.5));
  String quizName(int i) => i < 4
      ? path(i)
      : i == 4
      ? alphabetTitle
      : t('Mixed quiz', 'മിശ്ര ക്വിസ്', 'اختبار متنوع');
  Future<void> openQuizzes() async {
    await home.page(
      quizzes,
      (_) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            banner(
              t('Test your recall', 'ഓർമ്മ പരിശോധിക്കാം', 'اختبر ما تعلمت'),
              t(
                'Practise at your own pace',
                'സ്വന്തം വേഗത്തിൽ പഠിക്കാം',
                'تدرب على مهلك',
              ),
            ),
            gap,
            for (final i in [5, 0, 1, 2, 3, 4]) ...[
              home.panel(
                ListTile(
                  leading: art(
                    i < 4
                        ? i
                        : i == 4
                        ? 1
                        : 0,
                  ),
                  title: Text(
                    quizName(i),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${t("Best", "മികച്ചത്", "الأفضل")}  ·  ${prefs.getInt("learn.best.$i") ?? "—"} / ${i == 5
                        ? 12
                        : i == 4
                        ? 10
                        : units(i).length}',
                  ),
                  trailing: const Icon(Icons.play_arrow_rounded),
                  onTap: () async {
                    await runQuiz(i);
                    if (c.mounted) update(() {});
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  _QuestionData question(Lesson e) => (
    prompt: e.question[lang],
    choices: e.options[lang],
    explanation: e.body[lang],
    sample: e.track == 1 || e.track == 2 ? e.example : null,
    lesson: e,
  );
  _QuestionData alphabetQuestion(int i) {
    final rest = List.generate(28, (n) => n)
      ..remove(i)
      ..shuffle();
    return (
      prompt: t(
        'Which letter is this?',
        'ഇത് ഏത് അക്ഷരം?',
        'ما اسم هذا الحرف؟',
      ),
      choices: [letter(i), letter(rest.first), letter(rest[1])],
      explanation:
          '${alphabet[i]}   ·   ${letterNames[i]}   ·   ${arabicLetterNames[i]}',
      sample: alphabet[i],
      lesson: null,
    );
  }

  Future<void> runQuiz(int i) async {
    final items = <_QuestionData>[
      if (i < 4)
        ...units(i).map(question)
      else if (i == 4)
        ...(List.generate(
          28,
          (i) => i,
        )..shuffle()).take(10).map(alphabetQuestion)
      else
        for (int track = 0; track < 4; track++)
          ...(units(track)..shuffle()).take(3).map(question),
    ]..shuffle();
    await home.page(quizName(i), (_) => _Quiz(this, i, items));
  }

  Widget options(
    _QuestionData q,
    List<int> order,
    int? choice,
    ValueChanged<int> answer,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(q.prompt, style: titleStyle),
        gap,
        for (final index in order) ...[
          Semantics(
            button: true,
            selected: index == choice,
            child: home.panel(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(
                      choice != null && index == 0
                          ? Icons.check_circle_rounded
                          : choice == index
                          ? Icons.cancel_outlined
                          : Icons.radio_button_unchecked,
                      color: choice == index && index != 0
                          ? const Color(0xffa64129)
                          : pine,
                      size: 21,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child:
                          q.lesson?.track == 1 &&
                              RegExp('[ء-ي]').hasMatch(q.choices[index])
                          ? ArabicPassage(
                              q.choices[index],
                              selectable: false,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 22,
                                height: 1.6,
                              ),
                            )
                          : text(q.choices[index]),
                    ),
                  ],
                ),
              ),
              color: choice != null && index == 0
                  ? const Color(0xffd2efde)
                  : choice == index
                  ? const Color(0xffffe4da)
                  : Colors.white,
              tap: choice == null ? () => answer(index) : null,
            ),
          ),
          const SizedBox(height: 9),
        ],
        if (choice != null)
          Text(
            choice == 0
                ? t('Correct!', 'ശരിയാണ്!', 'أحسنت!')
                : t(
                    'Review the highlighted answer.',
                    'ശരിയുത്തരം ശ്രദ്ധിക്കൂ.',
                    'راجع الإجابة المحددة.',
                  ),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: pine,
            ),
          ),
      ],
    );
  }
}

class _LessonView extends StatefulWidget {
  final _AcademyState hub;
  final Lesson lesson;
  const _LessonView(this.hub, this.lesson);
  @override
  State<_LessonView> createState() => _LessonViewState();
}

class _LessonViewState extends State<_LessonView> {
  _AcademyState get hub => widget.hub;
  late Lesson lesson = widget.lesson;
  List<int> order = [0, 1, 2]..shuffle();
  int? choice;
  final scroll = ScrollController();
  AudioPlayer? player;
  final audio = Recitations();
  late final Future<void> ready = audio.init();
  bool playing = false;
  int session = 0;
  void stop() {
    session++;
    player?.stop();
    if (mounted) setState(() => playing = false);
  }

  Future<void> listen() async {
    if (playing) {
      stop();
      return;
    }
    final current = ++session;
    setState(() => playing = true);
    try {
      hub.home.widget.stop();
      await ready;
      if (!mounted || current != session) return;
      final selected = hub.prefs.getInt('q.voice') ?? 0;
      final id = surahStarts[lesson.chapter - 1] + lesson.verse - 1;
      final a = player ??= AudioPlayer();
      await a
          .setAudioSource(AudioSource.uri(audio.source(selected, id)))
          .timeout(const Duration(seconds: 18));
      if (!mounted || current != session) return;
      await a.play();
    } catch (_) {
      if (mounted && current == session) {
        hub.home.message(
          hub.t(
            'Audio unavailable. Download this surah in Quran or connect to play.',
            'ഖുർആനിൽ സൂറ ഡൗൺലോഡ് ചെയ്യുക അല്ലെങ്കിൽ ഇന്റർനെറ്റ് ഉപയോഗിക്കുക.',
            'نزّل السورة في القرآن أو اتصل بالإنترنت للاستماع.',
          ),
        );
      }
    } finally {
      if (mounted && current == session) setState(() => playing = false);
    }
  }

  @override
  void dispose() {
    session++;
    player?.dispose();
    audio.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = hub.t;
    final lang = hub.lang;
    final e = lesson;
    final track = hub.units(e.track);
    final index = track.indexOf(e);
    final last = index == track.length - 1;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
      children: [
        Row(
          children: [
            hub.art(e.track),
            const SizedBox(width: 12),
            Expanded(child: hub.heading(e.title[lang])),
            Text(
              '${index + 1} / ${track.length}',
              style: const TextStyle(color: muted),
            ),
          ],
        ),
        gap,
        hub.meter((index + 1) / track.length),
        gap,
        hub.panel([
          if (e.track == 1 || e.track == 2) hub.sample(e.example),
          if (e.track == 3 && e.example.isNotEmpty)
            Text(
              '${e.example} ${t("CE", "ക്രി.വ.", "م")}',
              style: const TextStyle(
                color: pine,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          hub.text(e.body[lang]),
          gap,
          Wrap(
            spacing: 7,
            children: [
              FilledButton.tonalIcon(
                onPressed: () async {
                  stop();
                  await hub.home.detail(
                    e.title[lang],
                    (e.chapter, e.verse),
                    0,
                    '',
                    end: e.chapter == 110 ? 3 : null,
                  );
                },
                icon: const Icon(Icons.menu_book_rounded, size: 17),
                label: Text(
                  '${t("Quran", "ഖുർആൻ", "القرآن")} ${e.chapter}:${e.verse}',
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  stop();
                  hub.recite(surahStarts[e.chapter - 1] + e.verse - 1);
                },
                icon: const Icon(Icons.mic_outlined),
                label: Text(hub.reciteTitle),
              ),
              TextButton.icon(
                onPressed: listen,
                icon: Icon(
                  playing
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                ),
                label: Text(
                  playing
                      ? t('Stop', 'നിർത്തുക', 'إيقاف')
                      : t('Listen', 'കേൾക്കുക', 'استمع'),
                ),
              ),
            ],
          ),
          if (e.track == 2)
            hub.hint(
              t(
                'Follow the reciter. Check your pronunciation with a teacher.',
                'ഖാരിയെ പിന്തുടരുക. ഉച്ചാരണം അധ്യാപകനോട് പരിശോധിക്കുക.',
                'تابع القارئ وراجع نطقك مع معلم.',
              ),
            ),
        ]),
        gap,
        hub.options(hub.question(e), order, choice, (v) {
          setState(() => choice = v);
          hub.remember(e, v == 0);
          if (v == 0) hub.mark(e);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && scroll.hasClients) {
              scroll.animateTo(
                scroll.position.maxScrollExtent,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
              );
            }
          });
        }),
        if (choice != null) ...[
          gap,
          hub.action(
            choice != 0
                ? hub.tryAgain
                : last
                ? t('Finish', 'പൂർത്തിയാക്കുക', 'إنهاء')
                : hub.next,
            choice != 0 ? Icons.refresh : Icons.arrow_forward_rounded,
            () {
              if (choice == 0 && last) {
                Navigator.pop(context);
                return;
              }
              stop();
              if (choice == 0) {
                lesson = track[index + 1];
                hub.prefs.setString('learn.last', lesson.id);
              }
              setState(() {
                choice = null;
                order.shuffle();
              });
              scroll.jumpTo(0);
            },
          ),
        ],
      ],
    );
  }
}

class _Quiz extends StatefulWidget {
  final _AcademyState hub;
  final int track;
  final List<_QuestionData> items;
  const _Quiz(this.hub, this.track, this.items);
  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  _AcademyState get hub => widget.hub;
  late List<_QuestionData> items = widget.items;
  int index = 0;
  int? choice;
  final missed = <_QuestionData>[];
  final order = [0, 1, 2]..shuffle();
  final scroll = ScrollController();
  bool review = false;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void answer(int v) {
    if (choice != null) return;
    setState(() {
      choice = v;
      if (v != 0) missed.add(items[index]);
    });
    final lesson = items[index].lesson;
    if (lesson != null) hub.remember(lesson, v == 0);
    if (!review && index + 1 == items.length) {
      final key = 'learn.best.${widget.track}';
      hub.prefs.setInt(
        key,
        math.max(hub.prefs.getInt(key) ?? 0, items.length - missed.length),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = hub.t;
    final finished = index == items.length;
    final q = finished ? null : items[index];
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (q == null) ...[
          hub.banner(
            '${items.length - missed.length} / ${items.length}',
            t('Your result', 'ഫലം', 'نتيجتك'),
            progress: (items.length - missed.length) / items.length,
          ),
          gap,
          if (missed.isNotEmpty) ...[
            hub.action(
              t(
                'Retry missed questions',
                'തെറ്റിയവ വീണ്ടും ചെയ്യുക',
                'أعد الأسئلة الخاطئة',
              ),
              Icons.refresh,
              () {
                setState(() {
                  items = missed.toList()..shuffle();
                  missed.clear();
                  index = 0;
                  choice = null;
                  order.shuffle();
                  review = true;
                });
                scroll.jumpTo(0);
              },
            ),
            gap,
            for (final item in missed) ...[
              hub.panel([
                hub.heading(item.prompt),
                gap,
                hub.text(item.choices.first),
                hub.hint(item.explanation),
              ]),
              gap,
            ],
          ] else
            hub.text(
              t(
                'Every answer was correct!',
                'എല്ലാ ഉത്തരങ്ങളും ശരിയാണ്!',
                'كل الإجابات صحيحة!',
              ),
            ),
          gap,
          hub.action(
            t('Done', 'കഴിഞ്ഞു', 'تم'),
            Icons.check,
            () => Navigator.pop(context),
          ),
        ] else ...[
          Text(
            '${index + 1} / ${items.length}  ·  ${q.lesson == null ? hub.alphabetTitle : hub.path(q.lesson!.track)}',
            style: titleStyle,
          ),
          gap,
          hub.meter((index + 1) / items.length),
          gap,
          if (q.sample != null) hub.sample(q.sample!),
          hub.options(q, order, choice, answer),
          if (choice != null) ...[
            gap,
            hub.panel([hub.text(q.explanation)]),
            gap,
            hub.action(
              index + 1 == items.length
                  ? t('See results', 'ഫലം കാണുക', 'النتائج')
                  : hub.next,
              Icons.arrow_forward_rounded,
              () {
                setState(() {
                  index++;
                  choice = null;
                  order.shuffle();
                });
                scroll.jumpTo(0);
              },
            ),
          ],
        ],
      ],
    );
  }
}
