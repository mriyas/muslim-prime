part of 'quran.dart';

// Keep the reader's grades independent of the shared Recitation Check model.
// Only rewrite ayahs whose grades changed in the latest audio window.
class _RecitationHistory {
  static const prefix = 'q.recitation.v1.';
  static const cursor = '${prefix}cursor';
  static const dismissed = '${prefix}dismissed';
  final SharedPreferences prefs;
  bool get isDismissed => prefs.getBool(dismissed) ?? false;
  int get total => _words.values.fold(0, (sum, words) => sum + words.length);
  List<FlowPoint> get orderedWords => [
    for (final id in _words.keys.toList()..sort())
      for (final word in _words[id]!.toList()..sort()) (id, word),
  ];
  final scores = <FlowPoint, int>{};
  final attempts = <FlowPoint, int>{};
  final _words = <int, Set<int>>{};
  FlowPoint? last;

  static FlowPoint? position(SharedPreferences prefs) {
    final raw = prefs.get(cursor);
    if (raw is! String) return null;
    final parts = raw.split('.');
    if (parts.length != 2) return null;
    final id = int.tryParse(parts.first), word = int.tryParse(parts.last);
    if (id == null ||
        id < 1 ||
        id > 6236 ||
        word == null ||
        word < 0 ||
        word > 255) {
      return null;
    }
    return (id, word);
  }

  _RecitationHistory(this.prefs) : last = position(prefs) {
    for (final key in prefs.getKeys().where((k) => k.startsWith(prefix))) {
      final id = int.tryParse(key.substring(prefix.length));
      final raw = prefs.get(key);
      if (id == null || id < 1 || id > 6236 || raw is! String) continue;
      try {
        final rows = jsonDecode(raw);
        if (rows is! List) continue;
        for (final row in rows) {
          if (row case [int word, var grade, var attempt]
              when word >= 0 &&
                  word <= 255 &&
                  (grade == null ||
                      (grade is int && grade >= 0 && grade <= 100))) {
            _words.putIfAbsent(id, () => {}).add(word);
            if (grade is int) scores[(id, word)] = grade;
            if (attempt is int && attempt >= 0 && attempt <= 100) {
              attempts[(id, word)] = attempt;
            }
          }
        }
      } on FormatException {
        // An unreadable ayah should not prevent restoring the others.
      }
    }
  }

  void _save(int id) {
    prefs.setString(
      '$prefix$id',
      jsonEncode([
        for (final word in _words[id]!)
          [word, scores[(id, word)], attempts[(id, word)]],
      ]),
    );
  }

  void record(
    FlowPoint previous,
    FlowPoint point,
    Map<FlowPoint, int> grades,
    List<Passage> verses,
  ) {
    final changed = <int>{};
    // Only span forward movement inside this capture. Starting a different
    // passage or repeating an earlier line must not create artificial gaps.
    for (int id = previous.$1; id <= point.$1; id++) {
      if (id != point.$1 && (id < verses.first.id || id > verses.last.id)) {
        continue;
      }
      final first = id == previous.$1 ? previous.$2 : 0;
      final last = id == point.$1
          ? point.$2
          : spokenWords(verses[id - verses.first.id].text(2)).length - 1;
      for (int word = first; word <= last; word++) {
        if (_words.putIfAbsent(id, () => {}).add(word)) changed.add(id);
      }
    }
    grades.forEach((key, grade) {
      if (scores[key] == grade) return;
      scores[key] = grade;
      _words.putIfAbsent(key.$1, () => {}).add(key.$2);
      changed.add(key.$1);
    });
    changed.forEach(_save);
    if (changed.isNotEmpty && isDismissed) prefs.remove(dismissed);
    if (last != point) {
      last = point;
      prefs.setString(cursor, '${point.$1}.${point.$2}');
    }
  }

  void practice(FlowPoint point, int grade) {
    attempts[point] = grade;
    _save(point.$1);
  }
}

extension _ReviewActions on _ReadingState {
  Widget reviewSummary() {
    final scores = history.scores;
    final misses = scores.entries.where((e) => e.value < 85).toList();
    final reds = misses.where((e) => e.value < 60).length;
    final orange = misses.length - reds;
    final total = history.total;
    final ungraded = total - scores.length;
    Widget count(int n, String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 5),
        Text(
          '$n $label',
          style: TextStyle(
            fontSize: 13,
            color: context.colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    return Material(
      key: const ValueKey('recitation-review'),
      color: context.colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.quranRecitationSummary,
                    style: titleStyle,
                  ),
                ),
                TextButton(
                  onPressed: closeReview,
                  child: Text(strings.quranDone2),
                ),
              ],
            ),
            if (total == 0)
              Text(strings.quranNoWordsScoredThisTime)
            else ...[
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  count(
                    scores.length - misses.length,
                    strings.quranGreen,
                    MatchBand.veryGreen.fill,
                  ),
                  count(orange, strings.quranOrange, MatchBand.orange.fill),
                  count(reds, strings.quranRed, MatchBand.red.fill),
                  if (ungraded > 0)
                    count(
                      ungraded,
                      strings.quranAiMissed,
                      context.colors.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (misses.isNotEmpty)
                Text(
                  strings.quranTapARedOrOrangeWordTo,
                  style: TextStyle(fontSize: 13, color: context.colors.primary),
                ),
              FilledButton.icon(
                key: const ValueKey('review-list'),
                onPressed: reviewList,
                icon: const Icon(Icons.playlist_play_rounded),
                label: Text('${strings.quranAllWords} · $total'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> reviewList() async {
    final rows = history.orderedWords;
    final cache = <int, Future<List<String>>>{};
    Future<List<String>> words(int id) async {
      final passage = (await lib.widget.corpus.ref(surah(id), ayah(id))).first;
      return spokenWords(passage.text(2));
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (_, refresh) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(strings.quranAllWords, style: titleStyle),
                      ),
                      TextButton(
                        key: const ValueKey('review-done'),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          closeReview();
                        },
                        child: Text(strings.quranDone2),
                      ),
                    ],
                  ),
                ),
                gap,
                Expanded(
                  child: ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final point = rows[i];
                      final grade = history.scores[point];
                      final (id, index) = point;
                      final band = grade == null ? null : matchBand(grade);
                      final last = attempts[point];
                      return FutureBuilder<List<String>>(
                        future: cache.putIfAbsent(id, () => words(id)),
                        builder: (context, snap) {
                          final line = snap.data;
                          final word = line != null && index < line.length
                              ? line[index]
                              : null;
                          return ListTile(
                            key: ValueKey(('review', point)),
                            leading: CircleAvatar(
                              backgroundColor:
                                  band?.fill ??
                                  context.colors.surfaceContainerHigh,
                              foregroundColor:
                                  band?.text ?? context.colors.onSurfaceVariant,
                              child: grade == null
                                  ? const Icon(Icons.hearing_disabled_rounded)
                                  : FittedBox(child: Text('$grade%')),
                            ),
                            title: Text(
                              word ?? '…',
                              textDirection: TextDirection.rtl,
                              style: amiri.copyWith(
                                fontFamily: readingFont(font, word ?? ''),
                                fontSize: 25,
                              ),
                            ),
                            subtitle: Text(
                              '${grade == null ? "${strings.quranAiMissed}  ·  " : ""}${reference(id)}  ·  ${strings.quranWord2} ${index + 1}${last == null ? "" : "    ↻ $last%"}',
                            ),
                            trailing: Icon(
                              Icons.volume_up_rounded,
                              color: context.colors.primary,
                            ),
                            onTap: word == null
                                ? null
                                : () async {
                                    await practiceWord(point, word);
                                    if (sheetContext.mounted) refresh(() {});
                                  },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> practiceWord(FlowPoint point, String word) async {
    final score = history.scores[point];
    if (!reviewing) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _WordPractice(reader: this, point: point, word: word, score: score),
    );
  }
}

enum _Attempt { ready, playing, recording, checking }

class _WordPractice extends StatefulWidget {
  final _ReadingState reader;
  final FlowPoint point;
  final String word;
  final int? score;
  const _WordPractice({
    required this.reader,
    required this.point,
    required this.word,
    required this.score,
  });
  @override
  State<_WordPractice> createState() => _WordPracticeState();
}

class _WordPracticeState extends State<_WordPractice> {
  final prompt = WordPrompt();
  _ReadingState get reader => widget.reader;
  _Attempt state = _Attempt.ready;
  String? message;
  late final AppLifecycleListener lifecycle;
  int generation = 0;
  bool active(int token) =>
      mounted &&
      token == generation &&
      (ModalRoute.of(context)?.isCurrent ?? false);
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onInactive: cancel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == 0) play();
    });
  }

  void cancel() {
    generation++;
    if (state == _Attempt.recording || state == _Attempt.playing) {
      prompt.stop();
      speech.invokeMethod('stop');
    }
    if (mounted) setState(() => state = _Attempt.ready);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    generation++;
    if (state == _Attempt.recording || state == _Attempt.playing) {
      speech.invokeMethod('stop');
    }
    prompt.dispose();
    super.dispose();
  }

  Future<void> play() async {
    if (state != _Attempt.ready) return;
    final token = ++generation;
    setState(() {
      state = _Attempt.playing;
      message = null;
    });
    final played = await prompt.pronounce(
      reader.lib.audio,
      widget.point.$1,
      widget.point.$2,
      widget.word,
      () => active(token),
    );
    if (!active(token)) return;
    setState(() {
      state = _Attempt.ready;
      if (!played) {
        message = reader.strings.quranDownloadTheAlafasySurahOrInstallAn;
      }
    });
  }

  Future<void> practice() async {
    if (state != _Attempt.ready) return;
    final token = ++generation;
    final strings = reader.strings;
    setState(() {
      state = _Attempt.checking;
      message = null;
    });
    try {
      final permitted = await speech.invokeMethod<bool>('permission');
      if (!active(token)) return;
      if (permitted != true) {
        message = strings.quranMicrophoneAccessNeeded;
        return;
      }
      setState(() => state = _Attempt.recording);
      final pcm = await speech.invokeMethod<Uint8List>(
        'capturePhones',
        'repeat',
      );
      if (!active(token)) return;
      setState(() => state = _Attempt.checking);
      if (pcm == null || pcm.length < 10000) throw const FormatException();
      final (id, index) = widget.point;
      final report = await reader.phones.evaluate(
        pcm,
        id,
        index ~/ 8,
        index % 8,
        () => active(token),
      );
      if (!active(token)) return;
      final value = report?.pronunciation;
      if (value == null) throw const FormatException();
      reader.history.practice(widget.point, value);
    } catch (_) {
      if (active(token)) {
        message = strings.quranNoClearMatchTryTheWordAgain;
      }
    } finally {
      if (mounted && token == generation) {
        setState(() => state = _Attempt.ready);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = reader.strings;
    final last = reader.attempts[widget.point];
    final ready = state == _Attempt.ready;
    Widget badge(String label, int score) {
      final band = matchBand(score);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: band.fill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            '$label  $score%',
            style: TextStyle(color: band.text, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${reference(widget.point.$1)}   ·   ${strings.quranWord2} ${widget.point.$2 + 1}',
              style: titleStyle,
            ),
            Text(
              widget.word,
              textDirection: TextDirection.rtl,
              style: amiri.copyWith(
                fontSize: 40,
                fontFamily: readingFont(reader.font, widget.word),
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                if (widget.score case final int score)
                  badge(strings.quranOriginal, score)
                else
                  Text(
                    strings.quranAiMissed,
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (last != null) badge(strings.quranPractice, last),
              ],
            ),
            gap,
            if (state == _Attempt.recording) VoiceMeter(reader.lang),
            if (state == _Attempt.playing) Text(strings.quranPlayingExample),
            if (state == _Attempt.checking) const LinearProgressIndicator(),
            if (message != null) Text(message!, textAlign: TextAlign.center),
            gap,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: ready ? play : null,
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(strings.quranReplay),
                ),
                FilledButton.icon(
                  key: const ValueKey('practice-word'),
                  onPressed: ready ? practice : cancel,
                  icon: Icon(ready ? Icons.mic : Icons.stop),
                  label: Text(
                    ready ? strings.quranPractice2 : strings.quranStop,
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.quranDone2),
            ),
          ],
        ),
      ),
    );
  }
}
