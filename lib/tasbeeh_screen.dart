part of 'daily.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen(this.preferences, {super.key, this.voiceModel});
  final SharedPreferences preferences;
  final Future<String?> Function()? voiceModel;

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  late final counter = Tasbeeh(widget.preferences);
  AppLocalizations get s => AppLocalizations.of(context)!;
  final shortcuts = ScrollController();
  TasbeehVoice? voice;
  int awaitingReview = 0;
  final level = ValueNotifier<double>(0);
  bool focus = false, saveFailed = false;
  late final AppLifecycleListener lifecycle;
  Timer? midnight;

  @override
  void initState() {
    super.initState();
    scheduleDay();
    lifecycle = AppLifecycleListener(
      onResume: () => setState(scheduleDay),
      onInactive: () {
        // The Android permission dialog itself can make the app inactive.
        if (voice?.status != VoiceStatus.permission) stopVoice();
      },
      onHide: stopVoice,
      onPause: stopVoice,
      onDetach: stopVoice,
    );
  }

  void scheduleDay() {
    midnight?.cancel();
    final now = clock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    midnight = Timer(next.difference(now), () => setState(scheduleDay));
  }

  void keepAwake(bool value) {
    if (Platform.isAndroid) bridge.invokeMethod<void>('reading', value);
  }

  @override
  void dispose() {
    voice?.stop();
    if (focus || voice != null) keepAwake(false);
    level.dispose();
    lifecycle.dispose();
    midnight?.cancel();
    shortcuts.dispose();
    super.dispose();
  }

  void toggleFocus() {
    setState(() => focus = !focus);
    keepAwake(focus || voice != null);
  }

  void stopVoice() {
    if (awaitingReview != 0) setState(() => awaitingReview = 0);
    final session = voice;
    if (session == null) return;
    session.stop();
    setState(() => voice = null);
    level.value = 0;
    keepAwake(focus);
  }

  void startVoice() {
    final model = widget.voiceModel;
    if (voice != null || model == null || counter.finished) return;
    if (!DhikrMatcher.supports(counter)) {
      notice(s.tasVoiceArabic);
      return;
    }
    final session = TasbeehVoice(
      counter,
      onCounts: saveCounts,
      onFinished: () {
        final pending = voice?.pending ?? 0;
        stopVoice();
        if (pending > 0) setState(() => awaitingReview = pending);
      },
      onStatus: (_) => setState(() {}),
      onLevel: (value) => level.value = value,
      onFailure: (failure) {
        stopVoice();
        notice(switch (failure) {
          VoiceFailure.model => s.tasVoiceUnavailable,
          VoiceFailure.permission => s.mainMicrophonePermissionNeeded,
          VoiceFailure.microphone => s.studyCheckMicrophoneAccessAndTryAgain,
        });
      },
    );
    setState(() {
      awaitingReview = 0;
      voice = session;
    });
    keepAwake(true);
    unawaited(session.start(model));
  }

  void notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void change(VoidCallback action) {
    setState(action);
    unawaited(persist());
  }

  Future<void> persist() async {
    bool saved;
    try {
      saved = await counter.save();
    } on PlatformException {
      saved = false;
    }
    if (mounted && saveFailed != !saved) setState(() => saveFailed = !saved);
  }

  void count() {
    if (voice == null) increment(1);
  }

  void increment(int times) {
    if (counter.finished) return;
    final wasBelow = counter.dailyProgress < counter.dailyGoal;
    final phrase = counter.phrase;
    bool boundary = false;
    for (
      int i = 0;
      i < times && !counter.finished && counter.phrase == phrase;
      i++
    ) {
      if (counter.increment()) boundary = true;
    }
    awaitingReview = 0;
    saveCounts(
      boundary || wasBelow && counter.dailyProgress >= counter.dailyGoal,
    );
  }

  // A batch of several recitations gets one save, one click and one haptic.
  void saveCounts(bool boundary) {
    setState(() {});
    unawaited(persist());
    if (counter.sound) SystemSound.play(SystemSoundType.click);
    if (counter.vibration) {
      if (boundary) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    if (counter.finished) stopVoice();
  }

  void undo() {
    stopVoice();
    if (counter.count > 0) change(counter.undo);
  }

  void select(String id) {
    stopVoice();
    change(() => counter.selected = id);
    if (shortcuts.hasClients) shortcuts.jumpTo(0);
  }

  String name(String id) {
    if (id == Tasbeeh.free) return s.tasFree;
    if (counter.custom.containsKey(id)) return counter.custom[id]!;
    final seq = TasbeehSequence.values.where((v) => v.name == id).firstOrNull;
    if (seq != null) return seq.title(s);
    final phrase = Dhikr.values.byName(id);
    final arabic = Directionality.of(context) == TextDirection.rtl;
    return switch (phrase) {
      Dhikr.istighfar => arabic ? 'استغفار' : 'Istighfar',
      Dhikr.salawat => arabic ? 'الصلاة على النبي' : 'Salawat',
      Dhikr.oneness =>
        arabic ? 'لا إله إلا الله وحده…' : 'Lā ilāha illallāhu waḥdahu…',
      _ => arabic ? phrase.arabic : phrase.latin,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = counter;
    return PopScope(
      canPop: !focus,
      onPopInvokedWithResult: (popped, _) {
        if (popped) stopVoice();
        if (!popped && focus) toggleFocus();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(
            LogicalKeyboardKey.space,
            includeRepeats: false,
          ): count,
          const SingleActivator(
            LogicalKeyboardKey.enter,
            includeRepeats: false,
          ): count,
          const SingleActivator(
            LogicalKeyboardKey.backspace,
            includeRepeats: false,
          ): undo,
          const SingleActivator(LogicalKeyboardKey.keyF, includeRepeats: false):
              toggleFocus,
          if (focus)
            const SingleActivator(LogicalKeyboardKey.escape): toggleFocus,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: focus
                ? null
                : AppBar(
                    title: Text(s.tasbeeh, style: titleStyle),
                    actions: [
                      IconButton(
                        tooltip: s.tasSound,
                        isSelected: c.sound,
                        onPressed: () => change(() => c.sound = !c.sound),
                        icon: const Icon(Icons.volume_off_outlined),
                        selectedIcon: const Icon(Icons.volume_up_rounded),
                      ),
                      IconButton(
                        tooltip: s.tasVibrate,
                        isSelected: c.vibration,
                        onPressed: () =>
                            change(() => c.vibration = !c.vibration),
                        color: c.vibration
                            ? context.colors.primary
                            : context.colors.onSurfaceVariant,
                        icon: const Icon(Icons.smartphone_outlined),
                        selectedIcon: const Icon(Icons.vibration_rounded),
                      ),
                      IconButton(
                        tooltip: s.tasFocus,
                        onPressed: toggleFocus,
                        icon: const Icon(Icons.fullscreen_rounded),
                      ),
                      const SizedBox(width: 5),
                    ],
                  ),
            body: SafeArea(
              child: GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTap: focus && voice == null ? count : null,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final compact = box.maxHeight < 670;
                    final width = math.min(box.maxWidth, 540.0);
                    final diameter = math.min(
                      width - 40,
                      (box.maxHeight *
                              (focus
                                  ? .51
                                  : widget.voiceModel == null
                                  ? .39
                                  : .36))
                          .clamp(232.0, focus ? 400.0 : 328.0),
                    );
                    final spacing = SizedBox(height: compact ? 8 : 15);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Center(
                        child: SizedBox(
                          width: width - 32,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!focus)
                                quickChoices()
                              else
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: toggleFocus,
                                      tooltip: s.tasExit,
                                      icon: const Icon(
                                        Icons.fullscreen_exit_rounded,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        name(c.selected),
                                        textAlign: TextAlign.center,
                                        style: titleStyle,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: c.count == 0 ? null : undo,
                                      tooltip: s.devotionsUndo,
                                      icon: const Icon(Icons.undo_rounded),
                                    ),
                                  ],
                                ),
                              if (widget.voiceModel != null && !c.finished)
                                voiceControls(),
                              SizedBox(height: compact ? 6 : 12),
                              recitation(),
                              spacing,
                              Center(
                                child: _BeadCounter(
                                  c,
                                  diameter,
                                  c.finished
                                      ? () => change(c.reset)
                                      : voice == null
                                      ? count
                                      : voice!.finish,
                                  listening: voice != null,
                                ),
                              ),
                              if (saveFailed)
                                Text(
                                  s.tasError,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: context.colors.error),
                                ),
                              if (!focus) ...[
                                const SizedBox(height: 6),
                                controls(),
                                spacing,
                                summary(),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget voiceControls() {
    final status = voice?.status;
    final active = status != null;
    // Keep listening while a later repetition can identify an earlier one.
    // Only offer the unresolved remainder after an explicit stop.
    final pending = awaitingReview;
    final offered = counter.sequence == null
        ? pending
        : math.min(pending, counter.goal - counter.progress);
    Widget mode(bool mic, String text, IconData icon) {
      final selected = mic == active;
      final foreground = selected
          ? context.colors.onPrimary
          : context.colors.primary;
      return Expanded(
        child: Semantics(
          selected: selected,
          child: TextButton.icon(
            key: Key(mic ? 'tasbeeh.voice' : 'tasbeeh.manual'),
            onPressed: !mic
                ? stopVoice
                : active
                ? voice!.finish
                : startVoice,
            icon: Icon(icon, size: 19, color: foreground),
            label: Text(text, textAlign: TextAlign.center),
            style: TextButton.styleFrom(
              backgroundColor: selected
                  ? context.colors.primary
                  : Colors.transparent,
              foregroundColor: foreground,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              minimumSize: const Size(0, 42),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(27),
          ),
          child: Row(
            children: [
              mode(false, s.tasManual, Icons.touch_app_outlined),
              mode(
                true,
                active ? s.quranStopListening : s.tasVoice,
                active ? Icons.stop_circle_outlined : Icons.mic_none_rounded,
              ),
            ],
          ),
        ),
        if (offered > 0)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: TextButton.icon(
                  key: const Key('tasbeeh.confirm'),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    s.tasVoiceConfirm(offered),
                    textAlign: TextAlign.center,
                  ),
                  onPressed: () {
                    // Only accept the number actually displayed to the user.
                    if (voice != null || pending != awaitingReview) return;
                    increment(offered);
                  },
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => awaitingReview = 0),
              ),
            ],
          ),
        if (active && offered == 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 22,
                  child: ValueListenableBuilder<double>(
                    valueListenable: level,
                    builder: (_, amplitude, _) => Row(
                      children: [
                        for (final factor in [.4, .8, 1, .65, .4])
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 85),
                            width: 3,
                            height: 4 + factor * (3 + 15 * amplitude),
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: context.colors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  // Keep the beads steady even if one message wraps.
                  child: IndexedStack(
                    index: status.index,
                    alignment: Alignment.center,
                    children: [
                      for (final state in VoiceStatus.values)
                        Text(
                          switch (state) {
                            VoiceStatus.preparing => s.tasVoicePreparing,
                            VoiceStatus.permission =>
                              s.coachWaitingForMicrophone,
                            VoiceStatus.listening => s.tasVoiceListening,
                            VoiceStatus.decoding => s.tasVoiceMatching,
                            VoiceStatus.missed => s.tasVoiceMissed,
                            VoiceStatus.finishing => s.tasVoiceFinishing,
                          },
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.colors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget quickChoices() {
    final ids = {
      counter.selected,
      TasbeehSequence.salah.name,
      ...Dhikr.values.take(5).map((d) => d.name),
      Tasbeeh.free,
    };
    return Row(
      children: [
        Expanded(
          child: Stack(
            children: [
              SingleChildScrollView(
                controller: shortcuts,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final id in ids)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 7),
                        child: ChoiceChip(
                          key: ValueKey('tasbeeh.choice.$id'),
                          showCheckmark: false,
                          selectedColor: context.colors.primary,
                          label: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width * .44,
                            ),
                            child: Text(
                              name(id),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: counter.selected == id
                                    ? context.colors.onPrimary
                                    : context.colors.onSurface,
                              ),
                            ),
                          ),
                          selected: counter.selected == id,
                          onSelected: (_) => select(id),
                        ),
                      ),
                  ],
                ),
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: 20,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [
                          context.colors.surface.withValues(alpha: 0),
                          context.colors.surface,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: choose,
          icon: const Icon(Icons.list_rounded, size: 22),
          label: Text(s.tasAll),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
        ),
      ],
    );
  }

  Widget recitation() {
    final c = counter;
    final seq = c.sequence;
    final phrase = c.phrase;
    final long = (phrase?.arabic.length ?? 0) > 64;
    final caption = seq != null
        ? s.tasStep(c.step + 1, seq.steps.length)
        : c.goal == 0
        ? s.tasUnlimited
        : s.tasRound(c.round);
    const labelStyle = TextStyle(
      color: gold,
      fontWeight: FontWeight.w700,
      fontSize: 14,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: PatternBanner(
        child: ColoredBox(
          color: const Color(0x2604322c),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(caption, style: labelStyle)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        seq == null
                            ? '${s.today} · ${c.dayCount(c.today, c.selected)}'
                            : '${c.count} / ${seq.total}',
                        textAlign:
                            Directionality.of(context) == TextDirection.rtl
                            ? TextAlign.left
                            : TextAlign.right,
                        textDirection: seq == null ? null : TextDirection.ltr,
                        style: labelStyle,
                      ),
                    ),
                  ],
                ),
                if (c.goal > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (int i = 0; i < (seq?.steps.length ?? 1); i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: i == 0 ? 0 : 6,
                            ),
                            child: LinearProgressIndicator(
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(8),
                              backgroundColor: i == c.step
                                  ? const Color(0x67ffe1a4)
                                  : Colors.white24,
                              color: gold,
                              value: i < c.step
                                  ? 1
                                  : i > c.step
                                  ? 0
                                  : c.progress / c.goal,
                              stopIndicatorRadius: 0,
                              trackGap: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Column(
                    key: ValueKey(phrase?.name ?? c.selected),
                    children: [
                      if (phrase != null) ...[
                        DefaultTextStyle.merge(
                          textAlign: TextAlign.center,
                          child: ArabicPassage(
                            phrase.arabic,
                            selectable: false,
                            style: TextStyle(
                              color: gold,
                              fontSize: long
                                  ? 24
                                  : phrase.arabic.length > 30
                                  ? 30
                                  : 39,
                              height: 1.58,
                            ),
                          ),
                        ),
                        Text(
                          phrase.latin,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: long ? 15 : 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          phrase.meaning(s),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xffddf0e8),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ] else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            name(c.selected),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: gold,
                              fontSize: 26,
                              height: 1.45,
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
    );
  }

  Widget controls() {
    final c = counter;
    final seq = c.sequence;
    final goal = c.goal == 0 ? s.tasUnlimited : '${s.tasGoal} · ${c.goal}';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: s.devotionsUndo,
          onPressed: c.count == 0 ? null : undo,
          icon: const Icon(Icons.undo_rounded),
        ),
        Flexible(
          child: TextButton(
            onPressed: seq == null ? () => editGoal() : choose,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: seq == null
                      ? Text(goal, textAlign: TextAlign.center)
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final (i, part) in seq.steps.indexed)
                                Container(
                                  alignment: Alignment.center,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                    horizontal: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i < c.step || c.finished
                                        ? pine
                                        : i == c.step
                                        ? gold
                                        : context.colors.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '×${part.$2}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: i < c.step || c.finished
                                          ? Colors.white
                                          : i == c.step
                                          ? pine
                                          : context.colors.onSurface,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
                const Icon(Icons.expand_more_rounded, size: 20),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: s.devotionsReset,
          onPressed: c.count == 0
              ? null
              : () async {
                  stopVoice();
                  if (await confirm(s.tasReset, s.devotionsReset) && mounted) {
                    change(c.reset);
                  }
                },
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
