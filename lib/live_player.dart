part of 'live.dart';

String _title(bool radio, int i) =>
    radio ? stations[i].$1 : '${i + 1}. ${surahTitles[i]}';

/// The session belongs to the app, independent of the Live route.
class LiveSession extends ChangeNotifier {
  LiveSession({AudioPlayer Function()? create})
    : _create = create ?? AudioPlayer.new;
  final AudioPlayer Function() _create;
  AudioPlayer? _audio;
  bool radio = false, failed = false;
  int index = 0;
  bool get visible => _audio != null || failed;
  bool get playing =>
      _audio?.playing == true &&
      _audio?.processingState != ProcessingState.completed;
  bool get loading =>
      _audio != null &&
      const [
        ProcessingState.loading,
        ProcessingState.buffering,
        ProcessingState.idle,
      ].contains(_audio?.processingState);
  int get length => radio ? stations.length : surahTitles.length;
  String get title => _title(radio, index);
  final _interruptions = <VoidCallback>{};
  void register(VoidCallback pause) => _interruptions.add(pause);
  void unregister(VoidCallback pause) => _interruptions.remove(pause);
  void _takeFocus() {
    for (final pause in _interruptions.toList()) {
      pause();
    }
  }

  void _release() {
    final old = _audio;
    _audio = null;
    old?.dispose();
  }

  void dismiss() {
    _release();
    failed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _release();
    _interruptions.clear();
    super.dispose();
  }

  void _error(AudioPlayer p) {
    if (_audio != p) return;
    _release();
    failed = true;
    notifyListeners();
  }

  Future<void> start(bool station, int i) async {
    _takeFocus();
    _release();
    radio = station;
    index = i;
    failed = false;
    final p = _audio = _create();
    notifyListeners();
    p.errorStream.listen((_) => _error(p));
    p.playerStateStream.listen((state) {
      if (p != _audio) return;
      if (!radio &&
          state.playing &&
          state.processingState == ProcessingState.completed &&
          index + 1 < length) {
        start(false, index + 1);
      } else {
        notifyListeners();
      }
    });
    final url = radio
        ? 'https://backup.qurango.net/radio/${stations[i].$2}'
        : 'https://server8.mp3quran.net/afs/${(i + 1).toString().padLeft(3, "0")}.mp3';
    try {
      // Set the play intent immediately so a pause during loading is respected.
      final ready = p.setUrl(url).timeout(const Duration(seconds: 25));
      if (p == _audio) unawaited(p.play().catchError((Object _) => _error(p)));
      await ready;
    } catch (_) {
      _error(p);
    }
  }

  Future<void> pause() async {
    final p = _audio;
    if (p == null || !playing) return;
    try {
      await p.pause();
    } catch (_) {
      _error(p);
    }
  }

  Future<void> toggle() async {
    final p = _audio;
    if (playing) return pause();
    // Reconnect radio at the live edge instead of replaying a stale buffer.
    if (radio || p == null || p.processingState == ProcessingState.completed) {
      return start(radio, index);
    }
    _takeFocus();
    try {
      await p.play();
    } catch (_) {
      _error(p);
    }
  }

  Future<void> seek(Duration position) async {
    final p = _audio;
    if (p == null || radio) return;
    try {
      await p.seek(position);
    } catch (_) {
      _error(p);
    }
  }
}

class LiveHost extends StatefulWidget {
  const LiveHost({super.key, required this.child, this.create});
  final Widget child;
  final AudioPlayer Function()? create;
  static LiveSession? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<_LiveHostState>()?.session;
  @override
  State<LiveHost> createState() => _LiveHostState();
}

class _LiveHostState extends State<LiveHost> {
  late final session = LiveSession(create: widget.create);
  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    child: widget.child,
    builder: (context, child) {
      final media = MediaQuery.of(context);
      final pinned = session.visible && media.viewInsets.bottom == 0;
      return Column(
        children: [
          Expanded(
            child: MediaQuery(
              data: pinned ? media.removePadding(removeBottom: true) : media,
              child: child!,
            ),
          ),
          if (pinned)
            Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: SafeArea(
                top: false,
                child: Overlay.wrap(
                  alwaysSizeToContent: true,
                  child: _Dock(session),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Dock extends StatelessWidget {
  const _Dock(this.session);
  final LiveSession session;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final m = session;
    final audio = m._audio;
    final compact = MediaQuery.sizeOf(context).height < 420;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
          child: Material(
            key: const ValueKey('live-dock'),
            color: ocean,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (m.failed)
                      Text(
                        s.liveError,
                        style: const TextStyle(color: gold, fontSize: 12),
                      ),
                    if (!compact && !m.radio && audio != null)
                      _Timeline(audio, m.seek, key: ObjectKey(audio)),
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 5),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  m.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Row(
                                  children: [
                                    if (m.radio) ...[
                                      Icon(
                                        Icons.sensors,
                                        size: 16,
                                        color: m.playing
                                            ? gold
                                            : Colors.white54,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Expanded(
                                      child: Text(
                                        m.radio
                                            ? s.liveRadio
                                            : 'Mishary Alafasy',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xffbee4d7),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: s.coachPrevious,
                          visualDensity: VisualDensity.compact,
                          color: Colors.white,
                          disabledColor: Colors.white30,
                          onPressed: m.index == 0
                              ? null
                              : () => m.start(m.radio, m.index - 1),
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        IconButton.filled(
                          tooltip: m.failed
                              ? s.coachRetry
                              : m.playing
                              ? s.quranPause
                              : s.quranPlay,
                          style: IconButton.styleFrom(
                            backgroundColor: gold,
                            foregroundColor: ocean,
                          ),
                          onPressed: m.toggle,
                          icon: Icon(
                            m.failed
                                ? Icons.refresh
                                : m.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                        IconButton(
                          tooltip: s.coachNext,
                          visualDensity: VisualDensity.compact,
                          color: Colors.white,
                          disabledColor: Colors.white30,
                          onPressed: m.index + 1 >= m.length
                              ? null
                              : () => m.start(m.radio, m.index + 1),
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          visualDensity: VisualDensity.compact,
                          color: Colors.white70,
                          onPressed: m.dismiss,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                    if (m.loading)
                      const LinearProgressIndicator(
                        minHeight: 2,
                        color: gold,
                        backgroundColor: Colors.white12,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.audio, this.seek, {super.key});
  final AudioPlayer audio;
  final ValueChanged<Duration> seek;
  String time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, "0")}';
  @override
  Widget build(BuildContext context) => StreamBuilder<Duration>(
    stream: audio.positionStream,
    builder: (context, snap) {
      final length = audio.duration ?? Duration.zero;
      final pos = snap.data ?? Duration.zero;
      const style = TextStyle(color: Colors.white70, fontSize: 11);
      return SizedBox(
        height: 29,
        child: Row(
          children: [
            Text(time(pos), style: style),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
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
                  value: length.inMilliseconds == 0
                      ? 0
                      : (pos.inMilliseconds / length.inMilliseconds).clamp(
                          0,
                          1,
                        ),
                  onChanged: length.inMilliseconds == 0
                      ? null
                      : (v) => seek(length * v),
                ),
              ),
            ),
            Text(time(length), style: style),
          ],
        ),
      );
    },
  );
}
