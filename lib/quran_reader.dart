part of 'quran.dart';

Future<List<dynamic>> _words() async {
  final data = await rootBundle.load('assets/glosses.gz');
  return jsonDecode(utf8.decode(gzip.decode(Uint8List.sublistView(data))))
      as List;
}

final _glosses = _words();

List<String> arabicWords(Passage v) {
  final words = v.text(2).trim().split(RegExp(r'\s+'));
  final join = const {188: 2, 1166: 3, 1744: 7, 3918: 2}[v.id];
  if (join != null) words[join] = '${words[join]} ${words.removeAt(join + 1)}';
  return words;
}

class _Reading extends StatefulWidget {
  final _Library library;
  final int id;
  final bool play, practice, showReview;
  final int? planner;
  final bool? mushaf;
  const _Reading(
    this.library,
    this.id,
    this.play,
    this.mushaf,
    this.practice,
    this.planner,
    this.showReview,
  );
  @override
  State<_Reading> createState() => _ReadingState();
}

class _ReadingState extends State<_Reading> {
  late final phones = lib.widget.makeSession?.call() ?? PhoneSession();
  _Library get lib => widget.library;
  SharedPreferences get p => lib.p;
  AppLocalizations get strings => lib.strings;
  int get lang => lib.lang;
  late int current = widget.id;
  late bool mushaf = widget.practice
      ? false
      : widget.planner != null ||
            (widget.mushaf ?? p.getBool('q.mushaf') ?? false);

  late double size = p.getDouble('q.size') ?? 29;
  late int translation = p.getInt('q.translation.$lang') ?? lang;
  late bool hidden = widget.practice;
  bool repeat = false;
  int? track;
  int? queue;
  int? practice;
  bool loading = false;
  late Future<List<Passage>> data;
  int start = 1, end = 1, position = 1;
  final positions = ItemPositionsListener.create();
  ItemScrollController controller = ItemScrollController();
  AudioPlayer? player;
  final subscriptions = <StreamSubscription<dynamic>>[];
  int generation = 0;
  late String font = savedReadingFont(p);
  late double speed = p.getDouble('q.speed') ?? 22;
  bool scrolling = false;
  int scrollSession = 0;
  ScrollOffsetController offsetController = ScrollOffsetController();
  late final AppLifecycleListener lifecycle;
  String get autoLabel => strings.quranAutoScroll;
  void awake(bool on) {
    if (Platform.isAndroid) {
      const MethodChannel('prime/daily').invokeMethod<void>('reading', on);
    }
  }

  void halt() {
    if (!scrolling) return;
    scrollSession++;
    awake(false);
    setState(() => scrolling = false);
  }

  Future<void> runScroll() async {
    if (scrolling) {
      halt();
      return;
    }
    final height = MediaQuery.sizeOf(context).height;
    stop();
    practice = null;
    hidden = false;
    final session = ++scrollSession;
    setState(() => scrolling = true);
    awake(true);
    while (mounted && session == scrollSession) {
      if (mushaf
          ? !flow.hasClients
          : !controller.isAttached || positions.itemPositions.value.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        continue;
      }
      final atEnd = mushaf
          ? flow.position.extentAfter < .5
          : positions.itemPositions.value.any(
              (v) => v.index == end - start - 1 && v.itemTrailingEdge <= 1.001,
            );
      if (atEnd) {
        // Give the final screen time to be read, even when a page fits in full.
        double remaining = height * .58;
        while (remaining > 0) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          if (!mounted || session != scrollSession) return;
          remaining -= speed / 4;
        }
        if (end > 6236) {
          halt();
          return;
        }
        setState(() => load(end));
        await WidgetsBinding.instance.endOfFrame;
      } else if (mushaf) {
        await flow.animateTo(
          math.min(flow.position.maxScrollExtent, flow.offset + speed * .35),
          duration: const Duration(milliseconds: 350),
          curve: Curves.linear,
        );
      } else {
        await offsetController.animateScroll(
          offset: speed * .35,
          duration: const Duration(milliseconds: 350),
        );
      }
    }
  }

  Widget paceBar() => Material(
    color: context.colors.surfaceContainerHigh,
    child: Row(
      children: [
        IconButton(
          tooltip: strings.quranPauseScrolling,
          onPressed: halt,
          icon: Icon(Icons.pause_circle_filled, color: context.colors.primary),
        ),
        const Icon(Icons.remove, size: 16),
        Expanded(
          child: Slider(
            value: speed,
            min: 6,
            max: 70,
            divisions: 32,
            onChanged: (v) => setState(() => speed = v),
            onChangeEnd: (v) => p.setDouble('q.speed', v),
          ),
        ),
        const Icon(Icons.add, size: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            '${speed.round()} px/s',
            style: TextStyle(color: context.colors.primary, fontSize: 12),
          ),
        ),
      ],
    ),
  );
  int get chapter => surah(current);
  int get page => pageOf(current);
  String get practiceTitle => strings.quranMemorize;
  String get studyTitle => strings.quranStudy;
  String get wordsTitle => strings.quranWordByWord;
  String get markTitle => strings.quranBookmark;
  String get playTitle => strings.quranPlay;
  String get pauseTitle => strings.quranPause;
  LiveSession? liveSession;
  void pauseReading(){
    if (loading) {
      stop();
    } else {
      player?.pause();
    }
  }

  @override
  void initState() {
    super.initState();
    liveSession = LiveHost.maybeOf(context);
    liveSession?.register(pauseReading);
    lifecycle = AppLifecycleListener(
      onInactive: () {
        halt();
        if (listening) endListening(interrupted: true);
      },
      onHide: () {
        if (listening || starting) endListening(interrupted: true);
      },
    );
    if (widget.practice) practice = current;
    load(current);
    final saved = _RecitationHistory.position(p);
    if (saved != null &&
        saved.$1 == current &&
        !widget.play &&
        !widget.practice &&
        widget.planner == null) {
      liveWord = saved.$2;
      reviewing = widget.showReview || !history.isDismissed;
    }
    positions.itemPositions.addListener(visible);
    if (widget.play) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) play(current);
      });
    }
  }

  @override
  void dispose() {
    liveSession?.unregister(pauseReading);
    listenToken++;
    if (listening) speech.invokeMethod('stop');
    phones.dispose();
    flow.dispose();
    lifecycle.dispose();
    if (scrolling) awake(false);
    positions.itemPositions.removeListener(visible);
    generation++;
    for (final sub in subscriptions) {
      sub.cancel();
    }
    player?.dispose();
    lib.widget.stop();
    super.dispose();
  }

  final paragraphKey = GlobalKey();
  late final flow = ScrollController(keepScrollOffset: false)
    ..addListener(flowVisible);
  (String, double, int?, double, TextScaler, ColorScheme)? layout;
  late Widget passage;
  final offsets = <int>[];

  RenderParagraph? get paragraph =>
      paragraphKey.currentContext?.findRenderObject() as RenderParagraph?;

  void reveal(int id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !mushaf || current != id || !flow.hasClients) return;
      final text = paragraph;
      if (text == null) return;
      final y = text
          .getOffsetForCaret(
            TextPosition(offset: offsets[id - start]),
            Rect.zero,
          )
          .dy;
      final top = text
          .localToGlobal(
            Offset.zero,
            ancestor: flow.position.context.storageContext.findRenderObject(),
          )
          .dy;
      flow.jumpTo(
        id == start
            ? 0
            : (flow.offset + top + y).clamp(0.0, flow.position.maxScrollExtent),
      );
    });
  }

  int indexAt(RenderParagraph text, Offset point) {
    final offset = text.getPositionForOffset(point).offset;
    return section(offsets, offset) - 1;
  }

  void flowVisible() {
    if (!mounted ||
        !mushaf ||
        track != null ||
        !flow.position.isScrollingNotifier.value) {
      return;
    }
    final text = paragraph;
    if (text == null) return;
    final top = text
        .localToGlobal(
          Offset.zero,
          ancestor: flow.position.context.storageContext.findRenderObject(),
        )
        .dy;
    final id =
        start +
        indexAt(
          text,
          Offset(
            text.size.width - 1,
            flow.position.viewportDimension * .12 - top,
          ),
        );
    if (current != id) {
      setState(() => current = id);
      p.setInt('q.last', id);
    }
  }

  Widget continuous(List<Passage> verses) => LayoutBuilder(
    builder: (context, constraints) {
      final key = (
        font,
        size,
        track,
        constraints.maxWidth,
        MediaQuery.textScalerOf(context),
        context.colors,
      );
      if (layout != key) {
        if (layout == null ||
            layout!.$1 != font ||
            layout!.$2 != size ||
            layout!.$4 != key.$4 ||
            layout!.$5 != key.$5) {
          reveal(current);
        }
        layout = key;
        offsets.clear();
        final spans = <TextSpan>[];
        int offset = 0;
        for (final v in verses) {
          offsets.add(offset);
          final (_, body) = splitOpening(v);
          final span = TextSpan(
            style: track == v.id
                ? TextStyle(backgroundColor: context.colors.primaryContainer)
                : widget.planner == v.id
                ? TextStyle(backgroundColor: context.colors.goldSurface)
                : null,
            children: [
              if (quarterStarts.contains(v.id) && v.id != 1)
                TextSpan(
                  text: '۞ ',
                  style: TextStyle(
                    fontFamily: 'QPCHafs',
                    color: context.colors.brass,
                  ),
                ),
              ..._ayahSpans(
                context,
                v,
                body.isEmpty ? v.text(2) : body,
                font,
                size,
              ),
              if (v != verses.last) const TextSpan(text: ' '),
            ],
          );
          spans.add(span);
          offset += span.toPlainText(includeSemanticsLabels: false).length;
        }
        offsets.add(offset);
        final (intro, body) = splitOpening(verses.first);
        Passage at(Offset point) => verses[indexAt(paragraph!, point)];
        passage = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            surahBand(context, verses.first.chapter, true),
            if (intro.isNotEmpty && body.isNotEmpty)
              Center(child: _opening(context, intro, true, size)),
            GestureDetector(
              onTapUp: (d) => options(at(d.localPosition)),
              onLongPressStart: (d) => study(at(d.localPosition), words: true),
              child: Text.rich(
                TextSpan(children: spans),
                key: paragraphKey,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.justify,
                style: amiri.copyWith(
                  fontFamily: font,
                  fontSize: size,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        );
      }
      return SingleChildScrollView(
        controller: flow,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [passage, bottom()],
        ),
      );
    },
  );

  void visible() {
    if (!mounted ||
        sessionOpen ||
        mushaf ||
        player?.playing == true ||
        practice != null) {
      return;
    }
    final visible = positions.itemPositions.value.where(
      (e) => e.itemTrailingEdge > .12 && e.itemLeadingEdge < 1,
    );
    if (visible.isEmpty) return;
    final first = visible.map((e) => e.index).reduce(math.min);
    if (start + first != current && start + first < end) {
      setState(() => current = start + first);
      p.setInt('q.last', current);
    }
  }

  void load(int id) {
    final offsets = surahStarts;
    final n = section(offsets, id);
    start = offsets[n - 1];
    end = offsets[n];
    position = id - start;
    layout = null;
    controller = ItemScrollController();
    offsetController = ScrollOffsetController();
    data = lib.widget.corpus.db
        .query(
          'docs',
          where: 'id >= ? AND id < ?',
          whereArgs: [start, end],
          orderBy: 'id',
        )
        .then((rows) => rows.map(Passage.new).toList());
    current = id;
    p.setInt('q.last', id);
  }

  void focus(int id) {
    if (!mounted || id < 1 || id > 6236) return;
    setState(() {
      if (id < start || id >= end) {
        load(id);
      } else {
        current = id;
        p.setInt('q.last', id);
        if (mushaf) {
          reveal(id);
        } else if (controller.isAttached) {
          controller.jumpTo(index: id - start);
        }
      }
    });
  }

  void error() {
    if (!mounted) return;
    queue = null;
    player?.pause();
    setState(() {
      loading = false;
      track = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            strings.quranAudioUnavailableCheckYourConnectionOrDownload,
          ),
        ),
      );
  }

  AudioPlayer createPlayer() {
    final a = AudioPlayer();
    subscriptions.add(
      a.currentIndexStream.listen((index) {
        if (!mounted || index == null || queue == null || loading) return;
        final id = surahStarts[queue! - 1] + index;
        if (id == track) return;
        track = id;
        focus(id);
      }),
    );
    subscriptions.add(
      a.errorStream.listen((_) {
        if (!loading) error();
      }),
    );
    subscriptions.add(
      a.playerStateStream.listen((state) {
        if (!mounted || loading) return;
        if (state.processingState == ProcessingState.completed &&
            state.playing) {
          a.pause();
          queue = null;
        }
        setState(() {});
      }),
    );
    return a;
  }

  Future<void> play(int id) async {
    halt();
    final gen = ++generation;
    lib.widget.stop();
    final a = player ??= createPlayer();
    setState(() {
      loading = true;
      track = id;
    });
    focus(id);
    final s = surah(id);
    try {
      await a.pause();
      if (!mounted || gen != generation) return;
      if (queue != s) {
        queue = null;
        await a
            .setAudioSources([
              for (int n = surahStarts[s - 1]; n < surahStarts[s]; n++)
                AudioSource.uri(lib.audio.source(lib.voice, n)),
            ], initialIndex: ayah(id) - 1)
            .timeout(const Duration(seconds: 35));
        if (!mounted || gen != generation) return;
        queue = s;
      } else {
        await a.seek(Duration.zero, index: ayah(id) - 1);
      }
      if (!mounted || gen != generation) return;
      await a.setLoopMode(
        repeat || practice != null ? LoopMode.one : LoopMode.off,
      );
      if (!mounted || gen != generation) return;
      setState(() => loading = false);
      liveSession?.pause();
      await a.play();
    } catch (_) {
      if (gen == generation) error();
    }
  }

  void stop() {
    generation++;
    player?.stop();
    queue = null;
    setState(() {
      track = null;
      loading = false;
    });
  }

  void toggle(int id) {
    halt();
    if (loading) {
      stop();
      return;
    }
    if (track == id && queue != null) {
      if (player!.playing) {
        player!.pause();
      } else {
        focus(id);
        liveSession?.pause();
        player!.play().catchError((_) {
          error();
        });
      }
    } else {
      play(id);
    }
  }

  void change(int id) {
    halt();
    stop();
    practice = null;
    hidden = false;
    focus(id);
  }

  void mark(int id) {
    final marks = lib.ids('q.bookmarks');
    if (!marks.remove(id)) {
      marks.add(id);
    }
    p.setStringList('q.bookmarks', marks.map((n) => '$n').toList());
    setState(() {});
  }

  Future<void> note(int id) async {
    var value = p.getString('q.note.$id') ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(labelOf(id, lang)),
        content: TextFormField(
          initialValue: value,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          maxLength: 1200,
          onChanged: (v) => value = v,
          decoration: InputDecoration(hintText: strings.quranPrivateReflection),
        ),
        actions: [
          const CloseButton(),
          FilledButton(
            onPressed: () => Navigator.pop(c, value.trim()),
            child: Text(strings.growthSave),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (result.isEmpty) {
      p.remove('q.note.$id');
    } else {
      p.setString('q.note.$id', result);
      if (!lib.ids('q.bookmarks').contains(id)) mark(id);
    }
    setState(() {});
  }

  void rehearse(int id) {
    halt();
    stop();
    if (mushaf) {
      mushaf = false;
      load(id);
    } else {
      focus(id);
    }
    setState(() {
      practice = id;
      hidden = true;
    });
  }

  void grade(int id, bool good) {
    final list = lib.ids('q.review');
    if (!list.contains(id)) list.add(id);
    const days = [1, 3, 7, 14, 30];
    final level = good ? math.min(4, (p.getInt('q.level.$id') ?? -1) + 1) : 0;
    final when = DateTime.now().add(
      good ? Duration(days: days[level]) : const Duration(minutes: 10),
    );
    p.setStringList('q.review', list.map((v) => '$v').toList());
    p.setInt('q.level.$id', good ? level : -1);
    p.setInt('q.due.$id', when.millisecondsSinceEpoch);
    stop();
    setState(() {
      practice = null;
      hidden = false;
    });
    final dates = MaterialLocalizations.of(context);
    final due = good
        ? dates.formatMediumDate(when)
        : dates.formatTimeOfDay(TimeOfDay.fromDateTime(when));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${strings.quranNextReview} · $due')),
    );
  }

  Future<void> sheet(WidgetBuilder builder) async {
    halt();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: lib.direction,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(c).height * .79,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                22 + MediaQuery.viewInsetsOf(c).bottom,
              ),
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  }

  void moveToWord(int id, int word) {
    if (id != current) {
      if (id < start || id >= end) {
        load(id);
      } else {
        current = id;
      }
      p.setInt('q.last', id);
      p.setInt('mentor.verse', id);
    }
    liveWord = word;
  }

  bool listening = false, starting = false;
  int listenToken = 0, liveWord = 0;
  final livePage = GlobalKey<_RecitationPageState>();
  String? notice;
  bool reviewing = false;
  late bool showCorrections = p.getBool('q.showCorrections') ?? false;
  late final history = _RecitationHistory(p);
  Map<FlowPoint, int> get attempts => history.attempts;
  bool get inPractice => listening || starting;
  bool get sessionOpen => inPractice || reviewing;
  void closeReview() {
    p.setBool(_RecitationHistory.dismissed, true);
    setState(() {
      reviewing = false;
      notice = null;
      position = current - start;
      layout = null;
    });
  }

  String get micTitle => strings.quranListenAsIRecite;
  void endListening({bool interrupted = false, bool changingChapter = false}) {
    listenToken++;
    if (listening) speech.invokeMethod('stop');
    if (!mounted) return;
    setState(() {
      reviewing =
          (reviewing || (listening && !history.isDismissed)) &&
          !changingChapter;
      listening = starting = false;
      notice = interrupted ? strings.quranAppInactive : null;
      layout = null;
      position = current - start;
    });
  }

  Future<void> listenAlong({bool changingChapter = false}) async {
    halt();
    stop();
    lib.widget.stop();
    final token = ++listenToken;
    bool active() =>
        mounted &&
        token == listenToken &&
        (ModalRoute.of(context)?.isCurrent ?? false);
    setState(() {
      final saved = history.last;
      liveWord = !changingChapter && saved != null && saved.$1 == current
          ? saved.$2
          : 0;
      starting = true;
      notice = null;
      phones.scores.clear();
    });
    try {
      if (!await phones.prepare()) {
        if (!mounted || !active()) return;
        final download = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(strings.studyTajweedPronunciation),
            content: Text(strings.quranDownloadTheOfflineRecitationModel390Mb),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(strings.quranDownload),
              ),
            ],
          ),
        );
        if (!active() || download != true) return;
        if (!await phones.prepare(download: true)) {
          throw const FormatException();
        }
      }
      if (!active()) return;
      final permission = await speech.invokeMethod<bool>('permission');
      if (!active()) return;
      if (permission != true) {
        notice = strings.quranMicrophonePermissionNeeded;
        return;
      }
      final verses = await data;
      if (!active()) return;
      if (liveWord >= spokenWords(verses[current - start].text(2)).length) {
        liveWord = 0;
      }
      setState(() {
        reviewing = false;
        starting = false;
        listening = true;
      });
      // The model scores the resume word again. Keep its original color.
      final origin = (current, liveWord);
      final preserveOrigin =
          history.last == origin && history.scores.containsKey(origin);
      phones.visibleWords = () => livePage.currentState?.visibleWords() ?? [];
      await phones.streamRecitation(origin, active, (point, _, done) async {
        if (!active()) return;
        final chapter = await data;
        if (!active()) return;
        setState(() {
          if (preserveOrigin) phones.scores.remove(origin);
          history.record((current, liveWord), point, phones.scores, chapter);
          moveToWord(point.$1, point.$2);
          if (done) {
            notice = strings.coachFinalAyahComplete;
          }
        });
      });
    } catch (e) {
      if (active()) {
        notice = starting
            ? strings.studyUnableToPrepareTheModelOrMicrophone
            : e is PlatformException && e.code == 'inferPhones'
            ? strings.studyModelErrorRestartListening
            : strings.studyCheckMicrophoneAccessAndTryAgain;
      }
    } finally {
      if (mounted && token == listenToken) {
        setState(() {
          reviewing = reviewing || (listening && !history.isDismissed);
          starting = listening = false;
          position = current - start;
          layout = null;
        });
      }
    }
  }

  void listenChapter(int target) {
    if (!listening || target < 1 || target >= surahStarts.length) return;
    // Invalidate the old audio window before changing the passage. The
    // verified phoneme model stays owned by the reader.
    endListening(changingChapter: true);
    load(surahStarts[target - 1]);
    unawaited(listenAlong(changingChapter: true));
  }

  Widget listeningNavigation() => Material(
    color: context.colors.surfaceContainerHigh,
    child: Row(
      children: [
        for (final delta in [-1, 1])
          Expanded(
            child: TextButton(
              key: ValueKey(delta == 1 ? 'next-chapter' : 'previous-chapter'),
              onPressed:
                  !listening ||
                      chapter + delta < 1 ||
                      chapter + delta >= surahStarts.length
                  ? null
                  : () => listenChapter(chapter + delta),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (delta < 0) const Icon(Icons.chevron_left),
                  Flexible(
                    child: Text(
                      delta < 0
                          ? strings.quranPreviousChapter
                          : strings.quranNextChapter,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (delta > 0) const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget listeningBar() => Material(
    color: context.colors.surfaceContainerHigh,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 5, 14, 8),
      child: Column(
        children: [
          if (starting) ...[
            Text(strings.coachPreparingOfflineModel),
            ValueListenableBuilder<double>(
              valueListenable: phones.progress,
              builder: (_, v, child) =>
                  LinearProgressIndicator(value: v > 0 && v < 1 ? v : null),
            ),
          ],
          if (listening) ...[
            Row(
              children: [
                Expanded(child: VoiceMeter(lang)),
                const SizedBox(width: 6),
                Text(
                  reference(current),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: context.colors.primary,
                  ),
                ),
              ],
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(strings.quranShowCorrections),
              value: showCorrections,
              onChanged: (value) {
                setState(() => showCorrections = value);
                p.setBool('q.showCorrections', value);
              },
            ),
            if (showCorrections)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    for (final band in MatchBand.values)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 2,
                          ),
                          decoration: BoxDecoration(
                            color: band.fill,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              band.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: band.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
          if (notice != null)
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(Icons.mic_off_rounded, color: context.colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${strings.quranListeningStopped} · $notice',
                      style: TextStyle(
                        color: context.colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => notice = null),
                    icon: const Icon(Icons.close),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  void coach(Passage v) {
    halt();
    stop();
    lib.widget.stop();
    lib.widget.onRecite?.call(v.id, phones);
  }

  bool get canShareVideo =>
      Theme.of(context).platform == TargetPlatform.android;

  void shareVideo(Passage v) {
    halt();
    stop();
    lib.widget.stop();
    final editor = VerseStory(
      verse: v,
      corpus: lib.widget.corpus,
      initialFont: font,
      language: translation == 2 ? lang : translation,
      voice: lib.voice,
    );
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => editor));
  }

  void askVerse(Passage v) {
    halt();
    player?.pause();
    lib.widget.ask?.call(v);
  }

  String get askTitle => strings.quranAskAboutAyah;

  Future<void> study(Passage v, {bool words = false}) async {
    player?.pause();
    await sheet(
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(labelOf(v.id, lang), style: titleStyle),
          gap,
          if (words)
            FutureBuilder(
              future: _glosses,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Text(strings.studyWordDataUnavailable);
                }
                if (!snap.hasData) return const LinearProgressIndicator();
                final gloss = snap.data![v.id - 1] as List;
                final arabic = arabicWords(v);
                return Column(
                  children: [
                    Wrap(
                      textDirection: TextDirection.rtl,
                      spacing: 7,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (int i = 0; i < arabic.length; i++)
                          lib.tile(
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    arabic[i],
                                    style: amiri.copyWith(
                                      fontFamily: readingFont(font, arabic[i]),
                                    ),
                                    textDirection: TextDirection.rtl,
                                  ),
                                  Text(
                                    gloss[i] as String,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    gap,
                    Text(
                      '${strings.studyEnglish} · QuranWBW via tezcane/data-quran',
                    ),
                    TextButton(
                      onPressed: () => launchUrl(
                        Uri.https('corpus.quran.com', '/wordbyword.jsp', {
                          'chapter': '${v.chapter}',
                          'verse': '${v.number}',
                        }),
                      ),
                      child: const Text('Quranic Arabic Corpus ↗'),
                    ),
                  ],
                );
              },
            )
          else
            PassageView(
              v,
              lang,
              lib.widget.speak,
              ask: lib.widget.ask == null ? null : askVerse,
              expanded: true,
            ),
          if (!words)
            IconButton(
              onPressed: lib.widget.stop,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
        ],
      ),
    );
    lib.widget.stop();
  }

  Future<void> settings() async {
    await sheet(
      (c) => StatefulBuilder(
        builder: (c, update) {
          void apply(VoidCallback f) {
            setState(f);
            update(() {});
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.quranReadingPreferences, style: titleStyle),
              gap,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.quranMushaf),
                subtitle: Text(strings.quranOneContinuousScrollPerSurah),
                value: mushaf,
                onChanged: (v) => apply(() {
                  if (v) {
                    practice = null;
                    hidden = false;
                  }
                  mushaf = v;
                  p.setBool('q.mushaf', v);
                  load(current);
                }),
              ),
              Text(strings.quranQuranFont, style: titleStyle),
              const SizedBox(height: 10),
              for (final entry in readingFonts.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: lib.tile(
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            font == entry.key
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: c.colors.primary,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.colors.onSurface,
                              ),
                            ),
                          ),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'ٱلْحَمْدُ لِلَّهِ',
                                style: amiri.copyWith(
                                  fontFamily: entry.key,
                                  height: 1.85,
                                  fontSize: size,
                                ),
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    color: font == entry.key
                        ? c.colors.secondaryContainer
                        : c.colors.surfaceContainer,
                    tap: () => apply(() {
                      font = entry.key;
                      ArabicFontScope.select(context, p, font);
                    }),
                  ),
                ),
              Slider(
                value: size,
                min: 22,
                max: 44,
                divisions: 11,
                label: size.round().toString(),
                onChanged: (v) => apply(() {
                  size = v;
                  p.setDouble('q.size', size);
                }),
              ),
              if (!mushaf) ...[
                Text(strings.quranTranslation, style: titleStyle),
                gap,
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (i, label) in [
                      'English',
                      'മലയാളം',
                      'العربية',
                      'English + മലയാളം',
                    ].indexed)
                      ChoiceChip(
                        label: Text(label),
                        selected: translation == i,
                        onSelected: (_) => apply(() {
                          translation = i;
                          p.setInt('q.translation.$lang', i);
                        }),
                      ),
                  ],
                ),
                gap,
              ],
              Text(strings.quranReciter, style: titleStyle),
              lib.voices((v) {
                stop();
                apply(() => p.setInt('q.voice', v));
              }),
              Text(
                'EveryAyah.com · ${lib.audio.saved(lib.voice, chapter)} / ${count(chapter)}',
                style: TextStyle(color: c.colors.onSurfaceVariant),
              ),
              gap,
              Center(
                child: FilledButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(strings.quranDone),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void jump() {
    int target = ayah(current);
    final max = count(chapter);
    sheet(
      (c) => Column(
        children: [
          Text(title(chapter, lang), style: titleStyle),
          gap,
          TextFormField(
            initialValue: '$target',
            keyboardType: TextInputType.number,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (s) {
              final n = int.tryParse(s ?? '') ?? 0;
              return n < 1 || n > max ? '1 – $max' : null;
            },
            onChanged: (v) => target = int.tryParse(v) ?? 0,
            decoration: InputDecoration(labelText: '1 – $max'),
          ),
          gap,
          FilledButton(
            onPressed: () {
              if (target > 0 && target <= max) {
                Navigator.pop(c);
                change(surahStarts[chapter - 1] + target - 1);
              }
            },
            child: Text(strings.quranGo),
          ),
        ],
      ),
    );
  }

  Widget translationBlock(Passage v, int l) {
    final text = v.text(l);
    final split = text.indexOf('\n\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectableText(
          split < 0 ? text : text.substring(0, split),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 17,
            height: 1.62,
            color: context.colors.onSurfaceVariant,
          ),
        ),
        if (split >= 0)
          ExpansionTile(
            key: ValueKey((v.id, l)),
            tilePadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              l == 0 ? 'Translator’s notes' : 'വിവർത്തകന്റെ കുറിപ്പുകൾ',
              style: TextStyle(
                fontSize: 13,
                color: context.colors.onSurfaceVariant,
              ),
            ),
            children: [
              SelectableText(
                text.substring(split + 2),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  height: 1.6,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget verse(Passage v) {
    final id = v.id;
    final active = track == id;
    final practiceHere = practice == id;
    final marked = lib.ids('q.bookmarks').contains(id);
    final noteText = p.getString('q.note.$id');
    final show = !(practiceHere && hidden);
    final playing = active && player?.playing == true;
    Widget button(IconData icon, String label, VoidCallback f) => IconButton(
      tooltip: label,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 21, color: context.colors.primary),
      onPressed: f,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.number == 1) surahBand(context, v.chapter, false),
        if (quarterStarts.contains(id) && id != 1)
          divisionMark(context, quarterStarts.indexOf(id)),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: active
                ? context.colors.primaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? context.colors.primary
                          : context.colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      reference(id),
                      style: TextStyle(
                        color: active
                            ? context.colors.onPrimary
                            : context.colors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  button(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    playing ? pauseTitle : playTitle,
                    () => toggle(id),
                  ),
                  button(
                    Icons.translate_rounded,
                    wordsTitle,
                    () => study(v, words: true),
                  ),
                  button(
                    Icons.school_outlined,
                    practiceTitle,
                    () => rehearse(id),
                  ),
                  button(
                    marked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    markTitle,
                    () => mark(id),
                  ),
                  button(Icons.more_horiz, studyTitle, () => options(v)),
                ],
              ),
              if (show) ...[
                GestureDetector(
                  onTap: () => options(v),
                  onLongPress: () => study(v, words: true),
                  child: verseArt(context, v, font, size, false),
                ),
                for (final l in [0, 1])
                  if (translation == l || translation == 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: translationBlock(v, l),
                    ),
                if (noteText != null)
                  TextButton.icon(
                    onPressed: () => note(id),
                    icon: const Icon(Icons.edit_note),
                    label: Text(noteText),
                  ),
                if (!practiceHere)
                  Row(
                    children: [
                      verseAction(
                        Icons.menu_book_rounded,
                        strings.shelvesTafsir,
                        strings.quranTranslationTafsir,
                        () => study(v),
                      ),
                      if (canShareVideo)
                        verseAction(
                          Icons.share_outlined,
                          strings.quranShare,
                          strings.storyTitle,
                          () => shareVideo(v),
                          key: ValueKey('share-verse-$id'),
                        ),
                      if (lib.widget.ask != null)
                        verseAction(
                          Icons.auto_awesome,
                          strings.quranAsk,
                          askTitle,
                          () => askVerse(v),
                        ),
                    ],
                  ),
              ] else
                TextButton.icon(
                  onPressed: () => setState(() => hidden = false),
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(strings.quranRevealAyah),
                ),
              if (practiceHere)
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    if (show) ...[
                      TextButton(
                        onPressed: () => grade(id, false),
                        child: Text(strings.quranAgain),
                      ),
                      FilledButton(
                        onPressed: () => grade(id, true),
                        child: Text(strings.quranRecalled),
                      ),
                    ],
                    CloseButton(
                      onPressed: () {
                        stop();
                        setState(() => practice = null);
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
        Divider(color: context.colors.outlineVariant, height: 14),
      ],
    );
  }

  Widget verseAction(
    IconData icon,
    String label,
    String tooltip,
    VoidCallback onPressed, {
    Key? key,
  }) => Expanded(
    child: Tooltip(
      message: tooltip,
      child: TextButton(
        key: key,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        onPressed: onPressed,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17),
              const SizedBox(width: 5),
              Text(label, maxLines: 1),
            ],
          ),
        ),
      ),
    ),
  );

  void options(Passage v) {
    final id = v.id;
    sheet((c) {
      Widget action(IconData icon, String label, VoidCallback f) => ListTile(
        leading: Icon(icon, color: c.colors.primary),
        title: Text(label),
        onTap: () {
          Navigator.pop(c);
          f();
        },
      );
      return Column(
        children: [
          Text(labelOf(id, lang), style: titleStyle),
          if (canMark(id))
            action(Icons.check, markLabel(id), () => markThrough(id)),
          action(Icons.play_circle_outline, playTitle, () => play(id)),
          if (canShareVideo)
            action(
              Icons.share_outlined,
              strings.storyTitle,
              () => shareVideo(v),
            ),
          action(
            Icons.mic_rounded,
            strings.studyTajweedPronunciation,
            () => coach(v),
          ),
          if (lib.widget.ask != null)
            action(Icons.auto_awesome, askTitle, () => askVerse(v)),
          action(Icons.menu_book, studyTitle, () => study(v)),
          action(Icons.translate, wordsTitle, () => study(v, words: true)),
          action(
            Icons.bookmark,
            lib.ids('q.bookmarks').contains(id)
                ? strings.quranRemoveBookmark
                : markTitle,
            () => mark(id),
          ),
          action(Icons.edit_note, strings.quranReflection, () => note(id)),
          action(Icons.school, practiceTitle, () => rehearse(id)),
          if (lib.ids('q.review').contains(id))
            action(
              Icons.remove_circle_outline,
              strings.quranRemoveFromRevision,
              () {
                final ids = lib.ids('q.review')..remove(id);
                p.setStringList('q.review', ids.map((n) => '$n').toList());
                p.remove('q.level.$id');
                p.remove('q.due.$id');
              },
            ),
          action(
            Icons.copy,
            strings.quranCopyArabic,
            () => Clipboard.setData(
              ClipboardData(
                text: '${v.text(2)} [${reference(id)}] · Tanzil.net',
              ),
            ),
          ),
        ],
      );
    });
  }

  String time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  Widget playerBar() {
    final id = track ?? current;
    final playing = player?.playing == true;
    final buffering = player?.processingState == ProcessingState.buffering;
    final voice = reciters.keys.elementAt(lib.voice);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: ocean,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (track != null)
                StreamBuilder<Duration>(
                  stream: player?.positionStream,
                  builder: (c, s) {
                    final length = player?.duration ?? Duration.zero;
                    final pos = s.data ?? Duration.zero;
                    const style = TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    );
                    return SizedBox(
                      height: 29,
                      child: Row(
                        children: [
                          Text(time(pos), style: style),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(c).copyWith(
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 5,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 12,
                                ),
                              ),
                              child: Slider(
                                activeColor: gold,
                                inactiveColor: Colors.white24,
                                value:
                                    (pos.inMilliseconds /
                                            math.max(1, length.inMilliseconds))
                                        .clamp(0, 1),
                                onChanged: length == Duration.zero
                                    ? null
                                    : (v) => player?.seek(length * v),
                              ),
                            ),
                          ),
                          Text(time(length), style: style),
                        ],
                      ),
                    );
                  },
                ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: settings,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reference(id),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            voice,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xffbee4d7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: id <= 1 ? null : () => play(id - 1),
                    icon: const Icon(Icons.skip_previous_rounded),
                    color: Colors.white,
                    disabledColor: Colors.white30,
                  ),
                  IconButton.filled(
                    tooltip: playing ? pauseTitle : playTitle,
                    style: IconButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: ocean,
                    ),
                    onPressed: () => toggle(id),
                    icon: loading || buffering
                        ? const SizedBox.square(
                            dimension: 21,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: id >= 6236 ? null : () => play(id + 1),
                    icon: const Icon(Icons.skip_next_rounded),
                    color: Colors.white,
                    disabledColor: Colors.white30,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: strings.quranRepeatAyah,
                    onPressed: practice != null
                        ? null
                        : () {
                            setState(() => repeat = !repeat);
                            player?.setLoopMode(
                              repeat ? LoopMode.one : LoopMode.off,
                            );
                          },
                    icon: Icon(
                      Icons.repeat_one_rounded,
                      color: repeat || practice != null ? gold : Colors.white54,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool canMark(int id) {
    final next = khatamRead(p) + 1;
    return widget.planner != null && start <= next && next <= id;
  }

  String markLabel(int id) =>
      strings.quranMarkThroughReferenceIdRead(reference(id));

  void markThrough(int id) {
    p.setInt('q.ayahs', id);
    if (id >= widget.planner!) {
      Navigator.pop(context);
    } else {
      change(id + 1);
    }
  }

  Widget bottom() {
    final next = chapter + 1;
    final n = chapter;
    final indexes = surahStarts;
    return Column(
      children: [
        if (canMark(end - 1))
          FilledButton.tonalIcon(
            onPressed: () => markThrough(end - 1),
            icon: const Icon(Icons.check),
            label: Text(markLabel(end - 1)),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: n > 1 ? () => change(indexes[n - 2]) : null,
            ),
            Flexible(
              child: TextButton(
                onPressed: jump,
                child: Text(title(chapter, lang)),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: next < indexes.length
                  ? () => change(indexes[next - 1])
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: lib.direction,
    child: Scaffold(
      backgroundColor: context.colors.readingSurface,
      appBar: AppBar(
        backgroundColor: context.colors.readingSurface,
        titleSpacing: 0,
        title: InkWell(
          onTap: sessionOpen ? null : jump,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title(chapter, lang),
                style: titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${lib.page} $page  ·  ${lib.juz} ${juzOf(current)}  ▾',
                style: TextStyle(
                  fontSize: 12,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('listen-along'),
            tooltip: inPractice ? strings.quranStopListening : micTitle,
            isSelected: inPractice,
            onPressed: () => inPractice ? endListening() : listenAlong(),
            icon: Icon(Icons.mic_none_rounded, color: context.colors.primary),
            selectedIcon: Icon(
              Icons.stop_circle_rounded,
              color: context.colors.primary,
            ),
          ),
          IconButton(
            tooltip: autoLabel,
            onPressed: sessionOpen ? null : runScroll,
            icon: Icon(
              scrolling
                  ? Icons.pause_circle_filled
                  : Icons.vertical_align_bottom_rounded,
              color: context.colors.primary,
            ),
          ),
          IconButton(
            tooltip: strings.quranJump,
            onPressed: sessionOpen ? null : jump,
            icon: const Icon(Icons.pin_outlined),
          ),
          IconButton(
            tooltip: strings.quranReadingPreferences,
            onPressed: sessionOpen ? null : settings,
            icon: const Icon(Icons.text_fields_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                if (inPractice || notice != null) listeningBar(),
                if (!sessionOpen && widget.planner != null)
                  TextButton.icon(
                    icon: const Icon(Icons.flag_outlined),
                    label: Text(
                      '${reference(khatamRead(p) + 1)} → ${reference(widget.planner!)}',
                    ),
                    onPressed: () => change(khatamRead(p) + 1),
                  ),
                if (scrolling) paceBar(),
                Expanded(
                  child: FutureBuilder<List<Passage>>(
                    key: ValueKey((start, end, mushaf)),
                    future: data,
                    builder: (c, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: Text(strings.quranReaderUnavailable),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final verses = snap.data!;
                      if (sessionOpen) {
                        return RecitationPage(
                          key: reviewing && !starting ? null : livePage,
                          verses: verses,
                          verse: verses[current - start],
                          word: liveWord,
                          retry: false,
                          continuous: true,
                          scores: (reviewing && !starting) || showCorrections
                              ? history.scores
                              : const {},
                          onPractice: reviewing && !starting
                              ? practiceWord
                              : null,
                          mushaf: mushaf,
                          font: font,
                          size: size,
                          translation: translation,
                        );
                      }

                      return Listener(
                        onPointerDown: (_) => halt(),
                        child: mushaf
                            ? continuous(verses)
                            : ScrollablePositionedList.builder(
                                scrollOffsetController: offsetController,
                                key: ObjectKey(controller),
                                itemScrollController: controller,
                                itemPositionsListener: positions,
                                initialScrollIndex: position,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                ),
                                itemCount: verses.length,
                                itemBuilder: (c, i) => i == verses.length - 1
                                    ? Column(
                                        children: [verse(verses[i]), bottom()],
                                      )
                                    : verse(verses[i]),
                              ),
                      );
                    },
                  ),
                ),
                if (reviewing && !starting)
                  reviewSummary()
                else if (inPractice)
                  listeningNavigation()
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
                    child: playerBar(),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Keep the English/Malayalam translations in list mode and the continuous
// paragraph in Mushaf. Append upcoming verses without shifting the visible text.
class RecitationPage extends StatefulWidget {
  final List<Passage> verses;
  final Passage verse;
  final int word, translation;
  final bool retry, mushaf, continuous;
  final Map<FlowPoint, int> scores;
  final void Function(FlowPoint, String)? onPractice;
  final String font;
  final double size;
  const RecitationPage({
    super.key,
    required this.verses,
    required this.verse,
    required this.word,
    required this.retry,
    this.continuous = false,
    this.scores = const {},
    this.onPractice,
    required this.mushaf,
    required this.font,
    required this.size,
    required this.translation,
  });
  @override
  State<RecitationPage> createState() => _RecitationPageState();
}

class _RecitationPageState extends State<RecitationPage> {
  final scroll = ScrollController(keepScrollOffset: false);
  final activeText = GlobalKey();
  final paragraphs = <int, GlobalKey>{};
  final ranges = <int, List<(int, int, FlowPoint)>>{};

  // Read the actual rendered lines, including manual scrolling and font changes.
  List<FlowPoint> visibleWords() {
    if (!scroll.hasClients) return [];
    final viewport = scroll.position.context.storageContext.findRenderObject();
    final result = <FlowPoint>[];
    for (final entry in ranges.entries) {
      final key = widget.mushaf || entry.key == widget.verse.id
          ? activeText
          : paragraphs[entry.key];
      final text = key?.currentContext?.findRenderObject() as RenderParagraph?;
      if (text == null || !text.hasSize) continue;
      final top = text.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = scroll.position.viewportDimension - top;
      if (bottom <= 0 || top + text.size.height <= 0) continue;
      final first = top >= 0
          ? 0
          : text.getPositionForOffset(Offset(text.size.width, -top)).offset;
      final last = bottom >= text.size.height
          ? text.text.toPlainText().length
          : text.getPositionForOffset(Offset(0, bottom)).offset;
      for (final (start, end, point) in entry.value) {
        if (end > first && start <= last) result.add(point);
      }
    }
    return result;
  }

  final taps = <FlowPoint, TapGestureRecognizer>{};
  int offset = 0;
  (int, int, bool, Size, TextScaler, int)? last;
  @override
  void dispose() {
    for (final tap in taps.values) {
      tap.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  double? lastLine;
  int? windowStart;
  int windowEnd = 0;

  // Keep one line of context above the recited line. Consecutive words on
  // the same line must never interrupt an animation that is already running.
  void follow(bool initial, double lineHeight) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final text =
          activeText.currentContext?.findRenderObject() as RenderParagraph?;
      if (text == null) return;
      final boxes = text.getBoxesForSelection(
        TextSelection(baseOffset: offset, extentOffset: offset + 1),
      );
      final y = boxes.isEmpty
          ? text.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dy +
                lineHeight / 2
          : boxes.first.toRect().center.dy;
      final pos = scroll.position;
      final visibleY = text
          .localToGlobal(
            Offset(0, y),
            ancestor: pos.context.storageContext.findRenderObject(),
          )
          .dy;
      final absoluteY = pos.pixels + visibleY;
      if (!initial &&
          lastLine != null &&
          (absoluteY - lastLine!).abs() < lineHeight * .5) {
        return;
      }
      lastLine = absoluteY;
      final height = pos.viewportDimension;
      final top = 18 + lineHeight * .5;
      // On very short screens scroll earlier so the active word stays in view.
      final threshold = math.min(
        top + lineHeight * 1.65,
        height - lineHeight * .6,
      );
      if (!initial && visibleY >= lineHeight * .42 && visibleY < threshold) {
        return;
      }
      final target = math.min(height * .42, initial ? top : top + lineHeight);
      final goal = (absoluteY - target).clamp(0.0, pos.maxScrollExtent);
      if (initial) {
        scroll.jumpTo(goal);
      } else if ((goal - pos.pixels).abs() > 3) {
        scroll.animateTo(
          goal,
          duration: const Duration(milliseconds: 440),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final id = widget.verse.id;
      final stamp = (
        id,
        widget.word,
        widget.retry,
        box.biggest,
        MediaQuery.textScalerOf(context),
        widget.verses.length,
      );
      if (stamp != last) {
        final initial =
            last == null ||
            last!.$4 != box.biggest ||
            last!.$5 != stamp.$5 ||
            id < last!.$1;
        follow(initial, stamp.$5.scale(widget.size) * amiri.height!);
        last = stamp;
      }
      final spans = <TextSpan>[];
      final rows = <Widget>[];
      final style = amiri.copyWith(
        fontFamily: widget.font,
        fontSize: widget.size,
        letterSpacing: 0,
      );
      int length = 0;
      // Keep the paragraph origin fixed when crossing an eight-ayah block.
      // Extend the lookahead before the reader can reach its bottom.
      windowStart ??= math.max(widget.verses.first.id, id - 2);
      if (id < windowStart!) windowStart = id;
      if (id + 5 >= windowEnd) windowEnd = id + 14;
      final review = widget.onPractice != null;
      ranges.clear();
      final scoredVerses = review
          ? widget.scores.keys.map((p) => p.$1).toSet()
          : const <int>{};
      for (final v in widget.verses) {
        if (review
            ? v.id != id && !scoredVerses.contains(v.id)
            : v.id < windowStart! || v.id > windowEnd) {
          continue;
        }
        final line = v.text(2);
        final parts = <TextSpan>[];
        final active = v.id == id;
        final graded = widget.continuous;
        if (graded) {
          final base = widget.mushaf ? length : 0;
          final offsets = review
              ? null
              : ranges.putIfAbsent(widget.mushaf ? 0 : v.id, () => []);
          int pos = 0, index = 0;
          for (final token in RegExp(r'[^\s،,.؟!]+').allMatches(line)) {
            if (speechKey(token[0]!).isEmpty) continue;
            offsets?.add((base + token.start, base + token.end, (v.id, index)));
            final here = active && widget.word == index;
            final score = widget.scores[(v.id, index)];
            if (here) offset = (widget.mushaf ? length : 0) + token.start;
            if ((here && !review) || score != null) {
              parts.addAll(
                readingSpans(widget.font, line.substring(pos, token.start)),
              );
              final band = score == null ? null : matchBand(score);
              final point = (v.id, index);
              final word = token[0]!;
              final actionable = review && score != null && score < 85;
              final tap = actionable
                  ? (taps.putIfAbsent(point, () => TapGestureRecognizer())
                      ..onTap = () => widget.onPractice?.call(point, word))
                  : null;
              parts.add(
                TextSpan(
                  style: TextStyle(
                    color: band?.text ?? Colors.white,
                    backgroundColor: band?.fill ?? const Color(0xff295b86),
                    fontFamily: readingFont(widget.font, word),
                    decoration: (review ? actionable : here && band != null)
                        ? TextDecoration.underline
                        : null,
                    decorationColor: band?.text,
                  ),
                  text: word,
                  recognizer: tap,
                ),
              );
              pos = token.end;
            }
            index++;
          }
          parts.addAll(readingSpans(widget.font, line.substring(pos)));
        } else if (active) {
          final tokens = RegExp(r'[^\s،,.؟!]+')
              .allMatches(line)
              .where((m) => speechKey(m[0]!).isNotEmpty)
              .toList();
          final index = widget.word.clamp(0, tokens.length - 1);
          final match = tokens[index];
          offset = (widget.mushaf ? length : 0) + match.start;
          final start = tokens[index ~/ 8 * 8].start;
          final end =
              tokens[math.min(index ~/ 8 * 8 + 7, tokens.length - 1)].end;
          TextSpan run(int a, int b, Color color, Color background) => TextSpan(
            style: TextStyle(color: color, backgroundColor: background),
            children: readingSpans(widget.font, line.substring(a, b)),
          );
          final tint = widget.continuous
              ? Colors.transparent
              : context.colors.primaryContainer;
          parts.addAll([
            ...readingSpans(widget.font, line.substring(0, start)),
            run(
              start,
              match.start,
              widget.continuous
                  ? context.colors.onSurface
                  : context.colors.primary,
              tint,
            ),
            run(
              match.start,
              match.end,
              widget.retry ? pine : context.colors.onPrimary,
              widget.retry ? gold : context.colors.primary,
            ),
            run(
              match.end,
              end,
              widget.continuous
                  ? context.colors.onSurface
                  : context.colors.primary,
              tint,
            ),
            ...readingSpans(widget.font, line.substring(end)),
          ]);
        }
        parts.addAll(
          _ayahSpans(
            context,
            v,
            (active || graded) ? '' : line,
            widget.font,
            widget.size,
          ),
        );
        if (widget.mushaf) {
          spans.addAll(parts);
          spans.add(const TextSpan(text: ' '));
          length += parts.fold<int>(
            1,
            (n, span) =>
                n + span.toPlainText(includeSemanticsLabels: false).length,
          );
        } else {
          rows.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  reference(v.id),
                  style: TextStyle(
                    color: context.colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text.rich(
                  TextSpan(children: parts),
                  key: active
                      ? activeText
                      : paragraphs.putIfAbsent(v.id, () => GlobalKey()),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: style,
                ),
                for (final lang in [0, 1])
                  if (widget.translation == lang || widget.translation == 3)
                    Text(
                      v.text(lang).split('\n\n').first,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.62,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                const Divider(height: 28),
              ],
            ),
          );
        }
      }
      if (widget.mushaf) {
        rows.add(
          Text.rich(
            TextSpan(children: spans),
            key: activeText,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
            style: style,
          ),
        );
      }
      return ColoredBox(
        color: context.colors.readingSurface,
        child: SingleChildScrollView(
          key: const ValueKey('live-page'),
          controller: scroll,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          ),
        ),
      );
    },
  );
}
