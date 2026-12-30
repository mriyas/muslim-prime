import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:line_icons/line_icons.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'app_language.dart';
import 'app_theme.dart';
import 'corpus.dart';
import 'daily.dart' show gap, titleStyle;
import 'name_catalog.dart';
import 'ornament.dart';
import 'recitation.dart';
import 'stickers.dart';
import 'verse_card.dart';

bool get _supportsStickers =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

class NamesLibrary extends StatefulWidget {
  const NamesLibrary({
    super.key,
    required this.language,
    required this.readVerse,
    this.voice = 0,
    this.createPlayer = AudioPlayer.new,
  });

  final AppLanguage language;
  final Future<Passage> Function(int) readVerse;
  final int voice;
  final AudioPlayer Function() createPlayer;

  @override
  State<NamesLibrary> createState() => _NamesLibraryState();
}

class _NamesLibraryState extends State<NamesLibrary> {
  final catalog = loadNames();
  final search = TextEditingController();
  final scroll = ItemScrollController();
  final positions = ItemPositionsListener.create();
  late final AppLifecycleListener lifecycle;
  AudioPlayer? player;
  StreamSubscription<int?>? tracking;
  StreamSubscription<PlayerState>? playback;
  StreamSubscription<PlayerException>? errors;
  int index = 0;
  bool loading = false;
  bool paused = false;
  String query = '';

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onInactive: pause);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    release();
    search.dispose();
    super.dispose();
  }

  void release() {
    tracking?.cancel();
    playback?.cancel();
    errors?.cancel();
    player?.dispose();
    player = null;
  }

  void stop() => setState(release);

  void unavailable(AudioPlayer source) {
    if (!mounted || player != source) return;
    stop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.language.strings.mainVoiceUnavailable)),
    );
  }

  // The header is item zero. Wait for any change to the filter or controls
  // to take effect before checking which name cards are fully visible.
  void follow() {
    final target = index + 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          player == null ||
          query.isNotEmpty ||
          index + 1 != target ||
          !scroll.isAttached) {
        return;
      }
      final visible = positions.itemPositions.value.any(
        (item) =>
            item.index == target &&
            item.itemLeadingEdge >= 0 &&
            item.itemTrailingEdge <= 1,
      );
      if (!visible) {
        scroll.scrollTo(
          index: target,
          alignment: .2,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void showAll() {
    FocusScope.of(context).unfocus();
    search.clear();
    query = '';
    follow();
  }

  Future<void> playAll(List<DivineName> names) async {
    if (player != null) return;
    final next = widget.createPlayer();
    setState(() {
      player = next;
      index = 0;
      paused = false;
      loading = true;
      showAll();
    });
    try {
      errors = next.errorStream.listen((_) => unavailable(next));
      tracking = next.currentIndexStream.listen((i) {
        if (player != next || i == null || i == index) return;
        setState(() => index = i);
        follow();
      });
      playback = next.playerStateStream.listen((state) {
        if (player != next || loading) return;
        if (state.processingState == ProcessingState.completed) {
          stop();
        } else {
          final isPaused = !state.playing;
          if (paused != isPaused) setState(() => paused = isPaused);
        }
      });
      await next.setAudioSources([
        for (final name in names) AudioSource.asset(name.audio),
      ]);
      if (player != next) return;
      setState(() => loading = false);
      // play() also finishes on pause. Only a completed playlist should reset.
      if (!paused) await next.play();
    } catch (_) {
      unavailable(next);
    }
  }

  void pause() {
    if (player != null && !paused) togglePlayback();
  }

  Future<void> togglePlayback() async {
    final current = player;
    if (current == null) return;
    setState(() {
      paused = !paused;
      if (!paused) showAll();
    });
    if (loading) return;
    try {
      if (paused) {
        await current.pause();
      } else {
        await current.play();
      }
    } catch (_) {
      unavailable(current);
    }
  }

  void filter(String value) {
    pause();
    if (scroll.isAttached) scroll.jumpTo(index: 0);
    setState(() => query = value);
  }

  Widget controls(List<DivineName> all) {
    final strings = widget.language.strings;
    final name = all[index];
    return Material(
      color: pine,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.latin,
                        textDirection: TextDirection.ltr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${name.number} / ${all.length}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: gold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    heightFactor: 1,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: pine,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: togglePlayback,
                      icon: Icon(
                        paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      ),
                      label: Text(
                        paused ? strings.namesResume : strings.quranPause,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: stop,
                  tooltip: strings.stopAudio,
                  color: Colors.white,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ],
            ),
          ),
          LinearProgressIndicator(
            value: loading ? null : name.number / all.length,
            backgroundColor: Colors.white24,
            color: gold,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language.strings;
    return FutureBuilder(
      future: catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(strings.libraryUnavailable));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snapshot.requireData;
        final names = query.isEmpty
            ? all
            : all.where((n) => n.matches(query)).toList();
        return Column(
          children: [
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                ),
                child: ScrollablePositionedList.builder(
                  itemScrollController: scroll,
                  itemPositionsListener: positions,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: names.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) return header(all, names.isEmpty);
                    final name = names[i - 1];
                    return _NameTile(
                      name,
                      widget.language,
                      () {
                        pause();
                        FocusScope.of(context).unfocus();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                _NameDetail(all, name.number - 1, widget),
                          ),
                        );
                      },
                      active: player != null && name == all[index],
                      paused: paused,
                    );
                  },
                ),
              ),
            ),
            if (player != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: controls(all),
              ),
          ],
        );
      },
    );
  }

  Widget header(List<DivineName> all, bool empty) {
    final strings = widget.language.strings;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: PatternBanner(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'أَسْمَاءُ اللَّهِ الْحُسْنَىٰ',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'NotoNaskh',
                      color: gold,
                      fontSize: 32,
                      height: 1.65,
                    ),
                  ),
                  if (player == null) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: pine,
                      ),
                      onPressed: () => playAll(all),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(strings.namesPlayAll),
                    ),
                  ],
                  if (_supportsStickers) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: pine,
                      ),
                      onPressed: () {
                        pause();
                        FocusScope.of(context).unfocus();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: Text(
                                  strings.namesStickers,
                                  style: titleStyle,
                                ),
                              ),
                              body: SafeArea(
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 620,
                                    ),
                                    child: const StickerLibrary(
                                      namesOnly: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(LineIcons.whatSApp),
                      label: Text(strings.namesStickers),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        gap,
        TextField(
          controller: search,
          onTap: pause,
          onChanged: filter,
          decoration: InputDecoration(
            fillColor: context.colors.surfaceContainer,
            hintText: strings.namesSearch,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .deleteButtonTooltip,
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      search.clear();
                      filter('');
                    },
                  ),
          ),
        ),
        gap,
        if (empty) Center(child: Text(strings.growthNoMatches)),
      ],
    );
  }
}

class _NameTile extends StatelessWidget {
  const _NameTile(
    this.name,
    this.language,
    this.open, {
    required this.active,
    required this.paused,
  });
  final DivineName name;
  final AppLanguage language;
  final VoidCallback open;
  final bool active, paused;

  @override
  Widget build(BuildContext context) {
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.latin,
          textDirection: TextDirection.ltr,
          style: titleStyle.copyWith(fontSize: 17),
        ),
        Text(
          name.meaning(language),
          textDirection: language == AppLanguage.arabic
              ? TextDirection.rtl
              : TextDirection.ltr,
          style: TextStyle(color: context.colors.onSurfaceVariant),
        ),
      ],
    );
    final arabic = Text(
      name.arabic,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontFamily: 'NotoNaskh',
        color: context.colors.primary,
        fontSize: 28,
        height: 1.65,
      ),
    );
    return Semantics(
      selected: active,
      child: Card(
        elevation: 0,
        color: active
            ? context.colors.goldSurface
            : context.colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: active
              ? const BorderSide(color: Color(0xffce962e), width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Seal(
                  child: Text(
                    '${name.number}',
                    style: TextStyle(
                      color: context.colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth <
                              MediaQuery.textScalerOf(context).scale(215) ||
                          name.arabic.contains(' ')) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [arabic, label],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: 3, child: label),
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 2,
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: arabic,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                if (active)
                  Icon(
                    paused ? Icons.pause_rounded : Icons.graphic_eq_rounded,
                    color: context.colors.primary,
                    size: 19,
                  )
                else
                  Icon(
                    Icons.chevron_right,
                    color: context.colors.onSurfaceVariant,
                    size: 19,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NameDetail extends StatefulWidget {
  const _NameDetail(this.names, this.initial, this.library);
  final List<DivineName> names;
  final int initial;
  final NamesLibrary library;

  @override
  State<_NameDetail> createState() => _NameDetailState();
}

class _NameDetailState extends State<_NameDetail> {
  late int index = widget.initial;
  late int voice = widget.library.voice.clamp(0, reciters.length - 1);
  DivineName get name => widget.names[index];
  AppLanguage get language => widget.library.language;
  final files = Recitations();
  late final Future<void> downloads = files.init().catchError((_) {});
  late final AppLifecycleListener lifecycle;
  AudioPlayer? player;
  // Zero identifies the pronunciation. Quran IDs start at one.
  int? active;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onInactive: stop);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    player?.dispose();
    files.dispose();
    super.dispose();
  }

  void stop() {
    if (player == null) return;
    player!.dispose();
    setState(() {
      player = null;
      active = null;
      loading = false;
    });
  }

  Future<void> play(int id) async {
    final same = id == active;
    stop();
    if (same) return;
    final next = AudioPlayer();
    setState(() {
      player = next;
      active = id;
      loading = true;
    });
    bool current() => mounted && player == next;
    try {
      if (id == 0) {
        await next.setAsset(name.audio);
      } else {
        await downloads;
        if (!current()) return;
        await next.setAudioSource(AudioSource.uri(files.source(voice, id)));
      }
      if (!current()) return;
      setState(() => loading = false);
      await next.play();
    } catch (_) {
      if (mounted && player == next) {
        final strings = language.strings;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              id == 0
                  ? strings.mainVoiceUnavailable
                  : strings.quranAudioUnavailableCheckYourConnectionOrDownload,
            ),
          ),
        );
      }
    } finally {
      if (current()) stop();
    }
  }

  void change(int delta) {
    stop();
    setState(() => index += delta);
  }

  Widget indicator(int id) => active == id && loading
      ? const SizedBox.square(
          dimension: 19,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(active == id ? Icons.stop_rounded : Icons.play_arrow_rounded);

  Widget banner() {
    final strings = language.strings;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: PatternBanner(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: strings.coachPrevious,
                    onPressed: index == 0 ? null : () => change(-1),
                    color: Colors.white,
                    disabledColor: Colors.white30,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    '${name.number} / ${widget.names.length}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: strings.coachNext,
                    onPressed: index == widget.names.length - 1
                        ? null
                        : () => change(1),
                    color: Colors.white,
                    disabledColor: Colors.white30,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name.arabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: 'NotoNaskh',
                      fontSize: 54,
                      height: 1.65,
                      color: gold,
                    ),
                  ),
                ),
              ),
              Text(
                name.latin,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: titleStyle.copyWith(color: Colors.white, fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                name.meaning(language),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              gap,
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: pine,
                ),
                onPressed: () => play(0),
                icon: indicator(0),
                label: Text(
                  active == 0 ? strings.stopAudio : strings.namesListen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget verseHeading() {
    final strings = language.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_supportsStickers)
          TextButton.icon(
            onPressed: () {
              stop();
              StickerLibrary.openForName(context, name.arabic);
            },
            icon: const Icon(LineIcons.whatSApp),
            label: Text(strings.namesStickerPack),
          ),
        gap,
        Text(
          '${name.related ? strings.namesRelated : strings.namesVerses} · ${name.verses.length}',
          style: titleStyle,
        ),
        if (name.related)
          Text(
            strings.namesRelatedHint,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        Row(
          children: [
            Icon(
              Icons.headphones_outlined,
              size: 19,
              color: context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: voice,
                  isExpanded: true,
                  itemHeight: null,
                  items: [
                    for (int i = 0; i < reciters.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          reciters.keys.elementAt(i),
                          style: TextStyle(color: context.colors.primary),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null || value == voice) return;
                    stop();
                    setState(() => voice = value);
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = language.strings;
    return Scaffold(
      appBar: AppBar(title: Text(strings.namesOfAllah, style: titleStyle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView.builder(
              key: ValueKey(index),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: name.verses.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) return Column(children: [banner(), verseHeading()]);
                final link = name.verses[i - 1];
                return VerseCard(
                  link: link,
                  language: language,
                  read: widget.library.readVerse,
                  playback: IconButton.filledTonal(
                    onPressed: () => play(link.id),
                    tooltip: active == link.id
                        ? strings.stopAudio
                        : '${strings.quranPlay} ${reference(link.id)}',
                    icon: indicator(link.id),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
