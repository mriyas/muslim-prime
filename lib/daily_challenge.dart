part of 'daily.dart';

extension _ChallengeEntry on _DailyState {
  Widget challengeLink() {
    final answers = ChallengeRound.savedAnswers(prefs, challengeDay(now));
    final complete = answers.length == challengeLength;
    final subtitle = complete
        ? strings.challengeScore('${answers.where((a) => a == 0).length}')
        : answers.isEmpty
        ? strings.challengeIntro
        : strings.challengeResume('${answers.length}');
    return panel(
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        leading: CircleAvatar(
          backgroundColor: gold,
          foregroundColor: const Color(0xff805112),
          child: Icon(
            complete ? Icons.check_rounded : Icons.emoji_events_outlined,
          ),
        ),
        title: Text(strings.dailyChallenge, style: titleStyle),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
        trailing: Icon(Icons.chevron_right, color: context.colors.primary),
      ),
      color: context.colors.goldSurface,
      tap: () async {
        final store = prefs ?? await SharedPreferences.getInstance();
        if (mounted) {
          await page(
            strings.dailyChallenge,
            (_) => _DailyChallenge(this, store),
          );
        }
      },
    );
  }
}

class _DailyChallenge extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences store;
  const _DailyChallenge(this.home, this.store);

  @override
  State<_DailyChallenge> createState() => _DailyChallengeState();
}

class _DailyChallengeState extends State<_DailyChallenge> {
  _DailyState get home => widget.home;
  AppLocalizations get strings => home.strings;
  late ChallengeRound round;
  late int index;
  late final Timer ticker;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    start();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!refreshDay() && index == challengeLength) setState(() {});
    });
  }

  void start({bool practice = false}) {
    round = ChallengeRound(
      challengeDay(clock.now()),
      home.selectedLanguage,
      practice ? null : widget.store,
    );
    index = round.answered;
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  // Also check taps in case the app resumed from the background after 00:00 UTC.
  bool refreshDay() {
    if (round.day == challengeDay(clock.now())) return false;
    setState(start);
    return true;
  }

  @override
  void dispose() {
    ticker.cancel();
    scroll.dispose();
    super.dispose();
  }

  void answer(int value) {
    if (refreshDay() || round.answerAt(index) != null) return;
    setState(() => round.answer(index, value));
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

  void advance() {
    if (refreshDay() || index >= round.answered) return;
    scroll.jumpTo(0);
    setState(() => index++);
  }

  Widget progress() => Row(
    children: [
      for (int i = 0; i < challengeLength; i++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: switch (round.answerAt(i)) {
                  0 => const Color(0xff8be4b8),
                  null => i == index ? gold : Colors.white24,
                  _ => const Color(0xffffae92),
                },
              ),
            ),
          ),
        ),
    ],
  );

  Widget banner(Widget child) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: PatternBanner(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child, gap, progress()],
        ),
      ),
    ),
  );

  Widget sample(String text) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.goldSurface,
      borderRadius: BorderRadius.circular(18),
    ),
    padding: const EdgeInsets.all(12),
    margin: const EdgeInsets.only(top: 14),
    child: ArabicPassage(
      text,
      selectable: false,
      style: TextStyle(
        color: context.colors.onSurface,
        fontSize: 28,
        height: 1.8,
      ),
    ),
  );

  Widget source(ChallengeQuestion q) {
    final label = Text(
      q.citation,
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: context.colors.primary,
      ),
    );
    if (home.widget.corpus == null) {
      return Padding(padding: const EdgeInsets.only(top: 8), child: label);
    }
    return TextButton.icon(
      onPressed: () => home.detail(
        q.source.$1 == 0 ? strings.hadith : strings.quran,
        q.source,
        0,
        '',
        end: q.end,
      ),
      icon: const Icon(Icons.menu_book_rounded, size: 19),
      label: label,
    );
  }

  Widget choiceText(ChallengeQuestion q, int value) => q.arabicChoices
      ? ArabicPassage(
          q.choices[value],
          selectable: false,
          style: TextStyle(
            fontSize: 22,
            height: 1.65,
            color: context.colors.onSurface,
          ),
        )
      : Text(
          q.choices[value],
          style: TextStyle(
            fontSize: 16,
            color: context.colors.onSurface,
            fontWeight: FontWeight.w600,
            height: 1.45,
          ),
        );

  Widget option(ChallengeQuestion q, int value, int position) {
    final chosen = round.answerAt(index);
    final right = chosen != null && value == 0;
    final wrong = chosen == value && !right;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: chosen == value,
        child: home.panel(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            child: Row(
              children: [
                if (right)
                  Icon(
                    Icons.check_circle_rounded,
                    color: context.colors.primary,
                    size: 32,
                  )
                else if (wrong)
                  Icon(
                    Icons.cancel_rounded,
                    color: context.colors.error,
                    size: 32,
                  )
                else
                  CircleAvatar(
                    radius: 16,
                    foregroundColor: context.colors.primary,
                    backgroundColor: context.colors.surfaceContainerHigh,
                    child: Text(
                      'ABCD'[position],
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(width: 13),
                Expanded(child: choiceText(q, value)),
              ],
            ),
          ),
          color: right
              ? context.colors.primaryContainer
              : wrong
              ? context.colors.errorContainer
              : context.colors.surfaceContainer,
          tap: chosen == null ? () => answer(value) : null,
        ),
      ),
    );
  }

  List<Widget> question() {
    final q = round.question(index);
    final chosen = round.answerAt(index);
    final order = round.order(index);
    return [
      banner(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.challengeQuestion('${index + 1}'),
                    style: const TextStyle(
                      color: gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.emoji_events_outlined, size: 20, color: gold),
                const SizedBox(width: 5),
                Text(
                  '${round.score}',
                  style: titleStyle.copyWith(color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              q.topic,
              style: titleStyle.copyWith(color: Colors.white, fontSize: 22),
            ),
          ],
        ),
      ),
      if (round.practice) ...[
        const SizedBox(height: 10),
        Text(
          strings.challengePracticeNote,
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
      ],
      gap,
      Text(q.prompt, style: titleStyle.copyWith(fontSize: 21, height: 1.35)),
      if (q.sample != null) sample(q.sample!),
      if (q.voice != null && chosen == null) ...[
        gap,
        _VoiceQuestion(
          key: ValueKey(round.day),
          question: q,
          home: home,
          useText: () {
            if (!refreshDay()) setState(() => round.useTextQuestion(index));
          },
        ),
      ],
      gap,
      for (final (position, value) in order.indexed) option(q, value, position),
      if (chosen == null && round.hintAvailable && q.choices.length == 4)
        Align(
          child: Tooltip(
            message: strings.challengeHalf,
            child: OutlinedButton.icon(
              onPressed: () {
                if (!refreshDay()) setState(() => round.useHint(index));
              },
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 19),
              label: const Text('50/50'),
            ),
          ),
        ),
      if (chosen != null) ...[
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Column(
            children: [
              Text(
                chosen == 0 ? strings.learningCorrect : strings.challengeAnswer,
                style: titleStyle.copyWith(
                  fontSize: 17,
                  color: context.colors.primary,
                ),
              ),
              if (chosen != 0) choiceText(q, 0),
              source(q),
            ],
          ),
        ),
        gap,
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: advance,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(
            index == challengeLength - 1
                ? strings.learningSeeResults
                : strings.coachNext,
          ),
        ),
      ],
    ];
  }

  String get countdown {
    final reset = DateTime.fromMillisecondsSinceEpoch(
      (round.day + 1) * Duration.millisecondsPerDay,
      isUtc: true,
    );
    final left = reset.difference(clock.now());
    return '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}';
  }

  Future<void> copyScore() async {
    final line = [
      for (int i = 0; i < challengeLength; i++)
        round.answerAt(i) == 0 ? '🟩' : '🟧',
    ];
    final date = DateTime.fromMillisecondsSinceEpoch(
      round.day * Duration.millisecondsPerDay,
      isUtc: true,
    );
    await Clipboard.setData(
      ClipboardData(
        text:
            'Muslim Prime · ${strings.dailyChallenge} · ${home.dateLabel(date)} UTC\n'
            '${round.score}/$challengeLength\n${line.take(5).join()}\n${line.skip(5).join()}',
      ),
    );
    if (mounted) home.message(strings.challengeCopied);
  }

  Widget review(int i) {
    final q = round.question(i);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: home.panel(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(q.prompt, style: titleStyle.copyWith(fontSize: 17)),
              if (q.sample != null) sample(q.sample!),
              for (final value in [round.answerAt(i)!, 0]) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      value == 0
                          ? Icons.check_circle_rounded
                          : Icons.cancel_outlined,
                      color: value == 0
                          ? context.colors.primary
                          : context.colors.error,
                      size: 21,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: choiceText(q, value)),
                  ],
                ),
              ],
              source(q),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> result() => [
    banner(
      Column(
        children: [
          const Icon(Icons.emoji_events_rounded, color: gold, size: 52),
          const SizedBox(height: 8),
          Text(
            round.practice ? strings.quranPractice : strings.learningYourResult,
            style: titleStyle.copyWith(color: gold),
          ),
          Text(
            '${round.score} / $challengeLength',
            textDirection: TextDirection.ltr,
            style: titleStyle.copyWith(color: Colors.white, fontSize: 40),
          ),
          if (!round.practice)
            Text(
              strings.challengeStreak('${round.streak}'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    ),
    gap,
    if (round.score == challengeLength) ...[
      Text(
        strings.learningEveryAnswerWasCorrect,
        textAlign: TextAlign.center,
        style: titleStyle,
      ),
      gap,
    ],
    Text(
      round.practice
          ? strings.challengePracticeNote
          : strings.challengeCountdown(countdown),
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.onSurfaceVariant, fontSize: 16),
    ),
    gap,
    FilledButton.icon(
      onPressed: () {
        if (!refreshDay()) setState(() => start(practice: true));
      },
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
      icon: const Icon(Icons.replay_rounded),
      label: Text(strings.challengePractice, textAlign: TextAlign.center),
    ),
    Wrap(
      alignment: WrapAlignment.center,
      children: [
        if (!round.practice)
          TextButton.icon(
            onPressed: copyScore,
            icon: const Icon(Icons.copy_rounded),
            label: Text(strings.challengeCopy),
          ),
        TextButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.check),
          label: Text(strings.learningDone),
        ),
      ],
    ),
    if (round.score < challengeLength) ...[
      gap,
      Text(strings.challengeReview, style: titleStyle),
      for (int i = 0; i < challengeLength; i++)
        if (round.answerAt(i) != 0) review(i),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(16, 6, 16, 30);
    if (index == challengeLength) {
      return ListView(controller: scroll, padding: padding, children: result());
    }
    // Lay out all four options before scrolling to the feedback. Arabic
    // verses and translated prompts can have very different heights.
    return SingleChildScrollView(
      controller: scroll,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: question(),
      ),
    );
  }
}

/// The quiz never fetches a clip in the background. The reader's local copy
/// is preferred and a text question is available even before pressing Play.
class _VoiceQuestion extends StatefulWidget {
  final ChallengeQuestion question;
  final _DailyState home;
  final VoidCallback useText;
  const _VoiceQuestion({
    required super.key,
    required this.question,
    required this.home,
    required this.useText,
  });

  @override
  State<_VoiceQuestion> createState() => _VoiceQuestionState();
}

class _VoiceQuestionState extends State<_VoiceQuestion> {
  final audio = Recitations();
  late final ready = audio.init();
  AudioPlayer? player;
  bool playing = false, loading = false, failed = false;

  Future<void> listen() async {
    if (playing) {
      await player?.stop();
      return;
    }
    widget.home.widget.stop();
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      await ready.timeout(const Duration(seconds: 10));
      if (!mounted) return;
      final q = widget.question;
      final id = surahStarts[q.source.$1 - 1] + q.source.$2 - 1;
      final current = player ??= AudioPlayer();
      await current
          .setAudioSource(AudioSource.uri(audio.source(q.voice!, id)))
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        loading = false;
        playing = true;
      });
      await current.play();
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          playing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    player?.dispose();
    audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.home.strings;
    return Column(
      children: [
        FilledButton.icon(
          icon: loading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(playing ? Icons.stop_rounded : Icons.headphones_rounded),
          onPressed: loading ? null : listen,
          label: Text(playing ? strings.stop : strings.coachListen),
        ),
        if (failed)
          Text(
            strings.learningAudioUnavailableDownloadThisSurahInQuran,
            style: TextStyle(color: context.colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        TextButton(
          onPressed: widget.useText,
          child: Text(strings.challengeText),
        ),
      ],
    );
  }
}
