import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:line_icons/line_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'arabic_font.dart';
import 'corpus.dart';
import 'l10n/generated/app_localizations.dart';
import 'quran_data.dart' show surahStarts;
import 'recitation.dart';
import 'verse_choices.dart';
import 'verse_frames.dart';

const _scenes = ['moon', 'sea', 'lights'];
final _fonts = readingFonts.keys.toList();
const _colors = [
  Colors.white,
  Color(0xffffdc90),
  Color(0xffa2ffda),
  Color(0xffb4e6ff),
  Color(0xffffc3d1),
];
const _logo = AssetImage('assets/prime_launcher.png');
const _accent = Color(0xff92ebcd);
const _channel = MethodChannel('prime/stories');

typedef _Track = ({Passage verse, String path, int duration, List timings});
String _clock(int ms) {
  final seconds = ms ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class VerseStory extends StatefulWidget {
  const VerseStory({
    super.key,
    required this.verse,
    required this.corpus,
    this.initialFont = 'QPCHafs',
    required this.language,
    required this.voice,
  });
  final Passage verse;
  final Corpus corpus;
  final String initialFont;
  final int language, voice;
  @override
  State<VerseStory> createState() => _VerseStoryState();
}

class _VerseStoryState extends State<VerseStory> with WidgetsBindingObserver {
  final boundary = GlobalKey();
  int? rendering;
  int durationMs = 0;
  late List<int> ids = [id];
  late final translations = StoryTranslations(client);
  late List<StoryEdition> editions = switch (widget.language) {
    1 => [StoryEdition.malayalam],
    3 => [StoryEdition.english, StoryEdition.malayalam],
    _ => [StoryEdition.english],
  };
  final tracks = <_Track>[];
  final offsets = <int>[];
  List<List<String>> captions = [];
  bool preparing = true, translationError = false;
  int get positionMs {
    final index = player.currentIndex ?? 0;
    if (preparing || index >= offsets.length) return 0;
    if (player.processingState == ProcessingState.completed) return durationMs;
    return (offsets[index] + player.position.inMilliseconds).clamp(
      0,
      durationMs,
    );
  }

  VerseTimeline? exportPlan;
  VerseTimeline timeline() {
    if (exportPlan != null) return exportPlan!;
    if (tracks.isEmpty || captions.length != tracks.length) {
      return VerseTimeline.build(
        verse: widget.verse,
        language: widget.language,
        font: _fonts[fonts[0]],
        size: sizes[0],
        durationMs: 1000,
      );
    }
    return VerseTimeline.join([
      for (final (i, t) in tracks.indexed)
        VerseTimeline.build(
          verse: t.verse,
          language: widget.language,
          font: _fonts[fonts[0]],
          size: sizes[0],
          durationMs: t.duration,
          timings: t.timings,
          translations: captions[i],
        ),
    ]);
  }

  final player = AudioPlayer();
  late final audioClock = player.createPositionStream(
    steps: 2000,
    minPeriod: const Duration(milliseconds: 40),
    maxPeriod: const Duration(milliseconds: 80),
  );
  final client = http.Client();
  VideoPlayerController? video;
  StreamSubscription<ProcessingState>? completion;
  bool busy = false, audioError = false, videoError = false;
  int scene = 0, tab = 0;
  int layer = 0;

  final sizes = [30.0, 17.0];
  final colors = [Colors.white, Colors.white];
  late final fonts = [math.max(0, _fonts.indexOf(widget.initialFont)), 0];
  AppLocalizations get strings => AppLocalizations.of(context)!;
  String get asset => 'assets/stories/${_scenes[scene]}';
  int get id => surahStarts[widget.verse.chapter - 1] + widget.verse.number - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    completion = player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed && mounted) pause();
    });
    loadAudio();
    loadVideo(0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    completion?.cancel();
    client.close();
    video?.dispose();
    player.dispose();
    super.dispose();
  }

  Future<_Track> prepareTrack(int number, List clips) async {
    final v = number == id
        ? widget.verse
        : (await widget.corpus.ref(surah(number), ayah(number))).first;
    final voice = widget.voice;
    final root = await getApplicationSupportDirectory();
    var file = File(
      '${root.path}/recitations/${reciters.values.elementAt(voice)}/${mp3(number)}',
    );
    final temporary = !await file.exists();
    if (temporary) {
      final cache = await getTemporaryDirectory();
      file = File('${cache.path}/verse-$voice-${mp3(number)}');
      if (!await file.exists()) {
        final bytes = await downloadRecitation(client, voice, number);
        final part = await File('${file.path}.part')
            .writeAsBytes(bytes, flush: true);
        await part.rename(file.path);
      }
    }
    if (!mounted) throw StateError('Editor closed');
    try {
      final duration = await player.setFilePath(
        file.path,
        initialPosition: Duration.zero,
      );
      if (duration == null || duration.inMilliseconds <= 0) {
        throw const FormatException();
      }
      return (
        verse: v,
        path: file.path,
        duration: duration.inMilliseconds,
        timings: clips[number - 1] as List,
      );
    } catch (_) {
      if (mounted && temporary && await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> loadAudio() async {
    pause();
    setState(() {
      preparing = true;
      audioError = false;
      translationError = false;
      tracks.clear();
      offsets.clear();
      durationMs = 0;
      captions = [];
    });
    try {
      final clips = await (widget.voice == 0
          ? alafasyClipTimes
          : husaryClipTimes);
      if (!mounted) return;
      await player.setSpeed(1);
      await player.setSkipSilenceEnabled(false);
      await player.setLoopMode(LoopMode.off);
      for (final number in ids) {
        if (!mounted) return;
        final track = await prepareTrack(number, clips);
        if (!mounted) return;
        offsets.add(durationMs);
        durationMs += track.duration;
        tracks.add(track);
      }
      if (tracks.length > 1) {
        await player.setAudioSources(
          [for (final track in tracks) AudioSource.file(track.path)],
          initialIndex: 0,
          initialPosition: Duration.zero,
        );
      }
      if (mounted) await loadTranslations();
    } catch (_) {
      if (mounted) {
        setState(() {
          audioError = true;
          preparing = false;
        });
      }
    }
  }

  Future<void> loadTranslations() async {
    setState(() {
      preparing = true;
      translationError = false;
    });
    try {
      final next = <List<String>>[];
      for (final track in tracks) {
        if (!mounted) return;
        next.add([
          for (final e in editions) await translations.text(e, track.verse),
        ]);
      }
      if (mounted) setState(() => captions = next);
    } catch (_) {
      if (mounted) setState(() => translationError = true);
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  Future<void> chooseAyahs(BuildContext c) async {
    pause();
    final next = await showDialog<List<int>>(
      context: c,
      builder: (_) => AyahPicker(ids),
    );
    if (next == null || !mounted) return;
    ids = next;
    await loadAudio();
  }

  Future<void> chooseEditions(BuildContext c) async {
    pause();
    final next = await showModalBottomSheet<List<StoryEdition>>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: EditionPicker(translations, editions),
      ),
    );
    if (next == null || !mounted) return;
    editions = next;
    await loadTranslations();
  }

  Future<void> loadVideo(int index) async {
    final previous = video;
    player.pause();
    scene = index;

    final next = VideoPlayerController.asset(
      '$asset.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    setState(() {
      video = next;
      videoError = false;
    });

    await previous?.dispose();
    if (!mounted || video != next) return;
    try {
      await next.initialize();
      if (mounted && video == next) {
        await next.setLooping(true);
        if (!mounted || video != next) return;
        setState(() {});
      }
    } catch (_) {
      if (mounted && video == next) setState(() => videoError = true);
    }
  }

  void pause() {
    video?.pause();
    player.pause();
  }

  Future<void> toggle() async {
    final v = video!;
    if (player.playing) return pause();
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero, index: 0);
    }
    if (!mounted || video != v) return;
    await v.seekTo(
      Duration(milliseconds: positionMs % v.value.duration.inMilliseconds),
    );
    if (!mounted || video != v || busy) return;
    unawaited(player.play());
    await v.play();
  }

  Future<void> generate() async {
    pause();
    // Keep the editor painted until the caption boundaries are captured.
    await Navigator.of(context).push<void>(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (_, animation, secondaryAnimation) =>
            VideoGenerationScreen(renderVideo: renderVideo),
      ),
    );
  }

  Future<String> renderVideo(ValueChanged<double> report) async {
    setState(() => busy = true);
    Timer? poll;
    Directory? temp;
    try {
      await precacheImage(_logo, context);
      if (!mounted) throw StateError('Editor closed');
      final plan = timeline();
      exportPlan = plan;
      final lines = plan.frames;
      final overlays = <String>[];
      temp = await (await getTemporaryDirectory()).createTemp('verse-frames-');
      if (!mounted) throw StateError('Editor closed');
      for (var i = 0; i < lines.length; i++) {
        setState(() => rendering = i);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) throw StateError('Editor closed');
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (!mounted) throw StateError('Editor closed');
        final file = await File('${temp.path}/$i.png')
            .writeAsBytes(Uint8List.sublistView(png!));
        if (!mounted) throw StateError('Editor closed');
        overlays.add(file.path);
        report(.1 * (i + 1) / lines.length);
      }
      setState(() => rendering = null);
      poll = Timer.periodic(const Duration(milliseconds: 250), (timer) async {
        try {
          final percent = await _channel.invokeMethod<int>('progress');
          if (timer.isActive && percent != null) report(.1 + .009 * percent);
        } on PlatformException {
          // The export result remains authoritative.
          timer.cancel();
        }
      });
      final output = await _channel.invokeMethod<String>('export', {
        'overlays': overlays,
        'starts': lines.map((line) => line.startMs).toList(),
        'durationMs': durationMs,
        'audio': tracks.map((t) => t.path).toList(),
        'asset': '$asset.mp4',
      });
      return output!;
    } finally {
      poll?.cancel();
      if (temp != null) {
        try {
          await temp.delete(recursive: true);
        } on FileSystemException {
          // The cache may have been evicted during export.
        }
      }
      if (mounted) {
        setState(() {
          busy = false;
          exportPlan = null;
          rendering = null;
        });
      }
    }
  }

  Widget preview() {
    final plan = timeline();
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 9 / 16,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('$asset.jpg', fit: BoxFit.cover),
            if (video!.value.isInitialized) VideoPlayer(video!),
            StreamBuilder<Duration>(
              stream: audioClock,
              builder: (context, snapshot) {
                final index =
                    rendering ??
                    plan.indexAt(Duration(milliseconds: positionMs));
                return FittedBox(
                  child: RepaintBoundary(
                    key: boundary,
                    child: VerseOverlay(
                      verse: plan.frames[index].verse!,
                      rtl: editions.first.rtl,
                      secondRtl: editions.last.rtl,
                      frame: plan.frames[index],
                      voice: widget.voice,
                      arabicFont: _fonts[fonts[0]],
                      translationFont: [
                        'sans-serif',
                        'serif',
                        'monospace',
                      ][fonts[1]],
                      arabicColor: colors[0],
                      translationColor: colors[1],
                      arabicSize: sizes[0],
                      translationSize: sizes[1],
                    ),
                  ),
                );
              },
            ),
            if (rendering != null)
              ColoredBox(
                color: const Color(0xff0c1517),
                child: Center(
                  child: Text('${rendering! + 1} / ${plan.frames.length}'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget controls() {
    final labels = [strings.storyMoon, strings.storySea, strings.storyLights];
    if (tab == 0) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (int i = 0; i < _scenes.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => loadVideo(i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 66,
                      height: 84,
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: scene == i ? _accent : Colors.transparent,
                          width: 2,
                        ),
                        image: DecorationImage(
                          image: AssetImage('assets/stories/${_scenes[i]}.jpg'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scene == i ? _accent : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    if (tab == 2) {
      return Builder(
        builder: (c) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: Text(strings.quranAyahs),
              subtitle: Text(
                ayahSummary(ids),
                textDirection: TextDirection.ltr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: preparing ? null : () => chooseAyahs(c),
            ),
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(strings.quranTranslation),
              subtitle: Text(
                editions.map((e) => e.title).join(' + '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: preparing ? null : () => chooseEditions(c),
            ),
          ],
        ),
      );
    }
    final names = layer == 0
        ? _fonts.map((f) => readingFonts[f]!).toList()
        : ['Sans', 'Serif', 'Mono'];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (int i = 0; i < 2; i++)
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() => layer = i),
                  child: Text(
                    i == 0 ? strings.studyArabic : strings.quranTranslation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: layer == i ? _accent : Colors.white60,
                    ),
                  ),
                ),
              ),
          ],
        ),
        DropdownButtonFormField<int>(
          key: ValueKey(layer),
          decoration: InputDecoration(
            labelText: layer == 0
                ? strings.quranQuranFont
                : strings.quranTranslation,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          initialValue: fonts[layer],
          isExpanded: true,
          menuMaxHeight: 360,
          items: [
            for (int i = 0; i < names.length; i++)
              DropdownMenuItem(
                value: i,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(names[i], overflow: TextOverflow.ellipsis),
                    ),
                    if (layer == 0)
                      Text(
                        'ٱلْحَمْدُ لِلَّهِ',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: _fonts[i],
                          fontSize: 18,
                          height: 1.3,
                        ),
                      ),
                  ],
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => fonts[layer] = v);
          },
        ),
        Row(
          children: [
            const Icon(Icons.format_size),
            Expanded(
              child: Slider(
                value: sizes[layer],
                min: layer == 0 ? 20 : 13,
                max: layer == 0 ? 46 : 28,
                onChanged: (v) => setState(() => sizes[layer] = v),
              ),
            ),
            Text(sizes[layer].round().toString()),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final color in _colors)
              IconButton(
                onPressed: () => setState(() => colors[layer] = color),
                icon: CircleAvatar(
                  radius: 15,
                  backgroundColor: color,
                  child: colors[layer] == color
                      ? const Icon(Icons.check, size: 18, color: Colors.black)
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        !preparing &&
        !audioError &&
        !translationError &&
        !videoError &&
        video!.value.isInitialized;
    final tabs = [
      strings.storyBackground,
      strings.storyText,
      strings.storyAdvanced,
    ];
    return Theme(
      data: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(primary: _accent),
      ),
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          backgroundColor: const Color(0xff0c1517),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(
              strings.storyTitle,
              style: const TextStyle(fontSize: 18),
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black87,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: ready && !busy ? generate : null,
              icon: const Icon(Icons.movie_creation_outlined),
              label: Text(strings.storyGenerate),
            ),
          ),
          body: SafeArea(
            child: IgnorePointer(
              ignoring: busy,
              child: LayoutBuilder(
                builder: (context, c) {
                  final height = (c.maxHeight - (tab == 1 ? 296 : 248)).clamp(
                    230.0,
                    math.max(230.0, (c.maxWidth - 32) * 16 / 9),
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        SizedBox(height: height.toDouble(), child: preview()),
                        if (audioError || translationError || videoError)
                          TextButton(
                            onPressed: () {
                              if (audioError) {
                                loadAudio();
                              } else if (translationError) {
                                loadTranslations();
                              }
                              if (videoError) loadVideo(scene);
                            },
                            child: Text(
                              '${audioError
                                  ? strings.storyAudioError
                                  : translationError
                                  ? strings.storyTranslationError
                                  : strings.storyError}  ${strings.coachRetry}',
                            ),
                          )
                        else
                          StreamBuilder<Duration>(
                            stream: audioClock,
                            builder: (context, _) => Row(
                              children: [
                                StreamBuilder<bool>(
                                  stream: player.playingStream,
                                  builder: (context, _) => IconButton(
                                    onPressed: ready ? toggle : null,
                                    icon: Icon(
                                      player.playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: ready
                                        ? positionMs / durationMs
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${_clock(positionMs)} / ${_clock(durationMs)}',
                                  textDirection: TextDirection.ltr,
                                ),
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            for (int i = 0; i < 3; i++)
                              Expanded(
                                child: TextButton(
                                  onPressed: () => setState(() => tab = i),
                                  child: Text(
                                    tabs[i],
                                    style: TextStyle(
                                      color: tab == i
                                          ? _accent
                                          : Colors.white60,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 144),
                          child: controls(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VerseOverlay extends StatelessWidget {
  const VerseOverlay({
    super.key,
    required this.verse,
    required this.frame,
    this.rtl = false,
    this.secondRtl = false,
    required this.voice,
    required this.arabicFont,
    required this.translationFont,
    required this.arabicColor,
    required this.translationColor,
    required this.arabicSize,
    required this.translationSize,
  });
  final Passage verse;
  final VerseFrame frame;
  final bool rtl, secondRtl;
  final int voice;
  final String arabicFont, translationFont;
  final Color arabicColor, translationColor;
  final double arabicSize, translationSize;
  @override
  Widget build(BuildContext context) {
    final arabic = TextSpan(
      children: readingSpans(arabicFont, frame.arabic),
      style: TextStyle(
        fontFamily: arabicFont,
        fontSize: arabicSize,
        height: 1.85,
        color: arabicColor,
        shadows: const [Shadow(color: Colors.black87, blurRadius: 5)],
      ),
    );
    final translationStyle = TextStyle(
      fontFamily: translationFont,
      fontSize: translationSize,
      height: 1.45,
      color: translationColor,
    );
    return MediaQuery.withNoTextScaling(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          width: 360,
          height: 640,
          color: const Color(0x52030c17),
          padding: const EdgeInsets.fromLTRB(25, 80, 25, 58),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 310,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          arabic,
                          softWrap: false,
                          maxLines: 1,
                          textDirection: TextDirection.rtl,
                        ),
                      ),
                    ),
                    SizedBox(height: frame.second == null ? 18 : 10),
                    Container(
                      height: 1,
                      width: 45,
                      color: const Color(0xffecd095),
                    ),
                    SizedBox(height: frame.second == null ? 18 : 10),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 310,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                frame.translation,
                                textAlign: TextAlign.center,
                                textDirection: rtl
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                style: translationStyle,
                              ),
                              if (frame.second != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  frame.second!,
                                  textAlign: TextAlign.center,
                                  textDirection: secondRtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  style: translationStyle.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    quranHeading(
                      surahListFont,
                      verse.chapter,
                      'سورة ${arabicNames.split(' ')[verse.chapter - 1]}',
                      32,
                      175,
                      Colors.white,
                    ),
                    Text(
                      'QURAN - ${verse.chapter} : ${verse.number}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        letterSpacing: .8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
              Text(
                reciters.keys.elementAt(voice),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: const Image(image: _logo, width: 27, height: 27),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Muslim Prime',
                    style: TextStyle(
                      color: Color(0xfff8e6bb),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .5,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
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
}

class VideoGenerationScreen extends StatefulWidget {
  const VideoGenerationScreen({super.key, required this.renderVideo});
  final Future<String> Function(ValueChanged<double>) renderVideo;

  @override
  State<VideoGenerationScreen> createState() => _VideoGenerationScreenState();
}

class _VideoGenerationScreenState extends State<VideoGenerationScreen> {
  double progress = 0;
  bool failed = false;
  String? path;
  VideoPlayerController? playback;
  bool previewFailed = false, saving = false, saved = false;

  @override
  void dispose() {
    playback?.dispose();
    super.dispose();
  }

  Future<void> preparePreview(String file) async {
    try {
      if (!File(file).existsSync()) throw StateError('Missing export');
      final controller = VideoPlayerController.file(File(file));
      playback = controller;
      await controller.initialize();
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() => previewFailed = true);
    }
  }

  Future<void> save() async {
    if (saving || saved || path == null) return;
    setState(() => saving = true);
    try {
      await _channel.invokeMethod<void>('save', {'path': path});
      if (mounted) setState(() => saved = true);
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.storySaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget preview(AppLocalizations s) {
    final controller = playback;
    if (previewFailed) return Text(s.storyPreviewError);
    if (controller == null || !controller.value.isInitialized) {
      return const CircularProgressIndicator();
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.hasError) return Text(s.storyPreviewError);
        final playing = value.isPlaying;
        final ended = value.position >= value.duration;
        Future<void> toggle() async {
          if (playing) return controller.pause();
          if (ended) await controller.seekTo(Duration.zero);
          if (mounted) await controller.play();
        }

        return Column(
          children: [
            GestureDetector(
              onTap: toggle,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .43).clamp(
                    220.0,
                    480.0,
                  ),
                  child: AspectRatio(
                    aspectRatio: value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: playing
                      ? s.quranPause
                      : ended
                      ? s.quranReplay
                      : s.quranPlay,
                  onPressed: toggle,
                  icon: Icon(
                    playing
                        ? Icons.pause
                        : ended
                        ? Icons.replay
                        : Icons.play_arrow,
                  ),
                ),
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Slider(
                      activeColor: _accent,
                      value: value.position.inMilliseconds
                          .clamp(0, value.duration.inMilliseconds)
                          .toDouble(),
                      max: value.duration.inMilliseconds.toDouble(),
                      onChanged: (ms) =>
                          controller.seekTo(Duration(milliseconds: ms.round())),
                    ),
                  ),
                ),
                Text(
                  '${_clock(value.position.inMilliseconds)} / ${_clock(value.duration.inMilliseconds)}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  int countdown = 0;
  bool get rendering => !failed && path == null && countdown == 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) start();
    });
  }

  Future<void> start() async {
    setState(() {
      failed = false;
      progress = 0;
    });
    try {
      final elapsed = clock.stopwatch()..start();
      final file = await widget.renderVideo((value) {
        if (mounted && value > progress) setState(() => progress = value);
      });
      elapsed.stop();
      if (!mounted) return;
      if (elapsed.elapsed < const Duration(seconds: 10)) {
        setState(() {
          progress = 1;
          countdown = 5;
        });
        final ticks = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (mounted && timer.tick < 5) {
            setState(() => countdown = 5 - timer.tick);
          }
        });
        await Future<void>.delayed(const Duration(seconds: 5));
        ticks.cancel();
      }
      if (mounted) {
        setState(() {
          countdown = 0;
          path = file;
          progress = 1;
        });
        unawaited(preparePreview(file));
      }
    } catch (error) {
      debugPrint('Verse video export failed: $error');
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> share([String? target]) async {
    try {
      if (playback?.value.isPlaying ?? false) await playback!.pause();
      await _channel.invokeMethod<void>('share', {
        'path': path,
        'target': target,
      });
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.storyError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    const surface = Color(0xff0c1517);
    return PopScope(
      canPop: !rendering,
      child: Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: _accent),
        ),
        child: Scaffold(
          backgroundColor: surface,
          appBar: AppBar(
            backgroundColor: surface,
            automaticallyImplyLeading: !rendering,
            title: Text(s.storyGenerate, style: const TextStyle(fontSize: 18)),
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (path == null) ...[
                        Container(
                          width: 300,
                          height: 250,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xff162225),
                            border: Border.all(color: Colors.white12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            s.storyAd,
                            style: const TextStyle(color: Colors.white54),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Icon(
                          failed
                              ? Icons.error_outline
                              : rendering
                              ? Icons.movie_outlined
                              : Icons.check_circle_outline,
                          color: failed ? Colors.orangeAccent : _accent,
                          size: 38,
                        ),
                        const SizedBox(height: 10),
                      ],
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          failed
                              ? s.storyError
                              : rendering
                              ? s.storyGenerating
                              : s.storyReady,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (path != null) ...[
                        preview(s),
                        OutlinedButton.icon(
                          onPressed: saving || saved ? null : save,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            disabledForegroundColor: _accent,
                          ),
                          icon: saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  saved
                                      ? Icons.check_circle_outline
                                      : Icons.download_outlined,
                                ),
                          label: Text(saved ? s.storySaved : s.storySave),
                        ),
                      ] else if (failed)
                        FilledButton(
                          onPressed: start,
                          child: Text(s.coachRetry),
                        )
                      else ...[
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          color: _accent,
                          backgroundColor: Colors.white12,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          countdown > 0
                              ? '${s.preview} · ${_clock(countdown * 1000)}'
                              : '${(progress * 100).floor()}%',
                          style: const TextStyle(color: _accent),
                        ),
                      ],
                      if (path != null) ...[
                        const SizedBox(height: 20),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 18,
                          runSpacing: 12,
                          children: [
                            for (final app in const [
                              (
                                'whatsapp',
                                'WhatsApp',
                                LineIcons.whatSApp,
                                [Color(0xff25d366), Color(0xff128c60)],
                              ),
                              (
                                'facebook',
                                'Facebook',
                                LineIcons.facebookF,
                                [Color(0xff1877f2), Color(0xff0866ff)],
                              ),
                              (
                                'instagram',
                                'Instagram',
                                LineIcons.instagram,
                                [
                                  Color(0xffffbc42),
                                  Color(0xfffd245e),
                                  Color(0xff8737d9),
                                ],
                              ),
                            ])
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomLeft,
                                        end: Alignment.topRight,
                                        colors: app.$4,
                                      ),
                                    ),
                                    child: IconButton(
                                      tooltip: app.$2,
                                      iconSize: 34,
                                      padding: const EdgeInsets.all(11),
                                      color: Colors.white,
                                      onPressed: () => share(app.$1),
                                      icon: Icon(app.$3),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    app.$2,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: Colors.black87,
                            minimumSize: const Size.fromHeight(50),
                          ),
                          onPressed: () => share(),
                          icon: const Icon(Icons.share_outlined),
                          label: Text(s.storyShare),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
