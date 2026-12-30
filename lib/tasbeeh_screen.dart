part of 'daily.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen(this.preferences, {super.key});
  final SharedPreferences preferences;

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  late final counter = Tasbeeh(widget.preferences);
  AppLocalizations get s => AppLocalizations.of(context)!;
  final shortcuts = ScrollController();
  bool focus = false, saveFailed = false;
  late final AppLifecycleListener lifecycle;
  Timer? midnight;

  @override
  void initState() {
    super.initState();
    scheduleDay();
    lifecycle = AppLifecycleListener(onResume: () => setState(scheduleDay));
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
    if (focus) keepAwake(false);
    lifecycle.dispose();
    midnight?.cancel();
    shortcuts.dispose();
    super.dispose();
  }

  void toggleFocus() {
    setState(() => focus = !focus);
    keepAwake(focus);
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
    if (counter.finished) return;
    final wasBelow = counter.dailyProgress < counter.dailyGoal;
    change(() {
      final boundary = counter.increment();
      if (counter.sound) SystemSound.play(SystemSoundType.click);
      if (counter.vibration) {
        if (boundary ||
            wasBelow && counter.dailyProgress == counter.dailyGoal) {
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.selectionClick();
        }
      }
    });
  }

  void undo() {
    if (counter.count > 0) change(counter.undo);
  }

  void select(String id) {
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
                        color: c.vibration ? pine : muted,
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
                onTap: focus ? count : null,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final compact = box.maxHeight < 670;
                    final width = math.min(box.maxWidth, 540.0);
                    final diameter = math.min(
                      width - 40,
                      (box.maxHeight * (focus ? .51 : .39)).clamp(
                        232.0,
                        focus ? 400.0 : 328.0,
                      ),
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
                              SizedBox(height: compact ? 6 : 12),
                              recitation(),
                              spacing,
                              Center(
                                child: _BeadCounter(
                                  c,
                                  diameter,
                                  c.finished ? () => change(c.reset) : count,
                                ),
                              ),
                              if (saveFailed)
                                Text(
                                  s.tasError,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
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
                          selectedColor: pine,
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
                                    ? Colors.white
                                    : ink,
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
                        colors: [paper.withValues(alpha: 0), paper],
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
                                        : const Color(0xffe5ede7),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '×${part.$2}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: i < c.step || c.finished
                                          ? Colors.white
                                          : ink,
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
