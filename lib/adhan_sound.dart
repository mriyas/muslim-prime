import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'adhan_library.dart';
import 'daily.dart' show gold, titleStyle;
import 'l10n/generated/app_localizations.dart';
import 'main.dart' show pine;
import 'ornament.dart';

class AdhanSound extends StatelessWidget {
  const AdhanSound({super.key, this.initialSound = true, this.onSoundChanged});

  final bool initialSound;
  final ValueChanged<bool>? onSoundChanged;

  @override
  Widget build(BuildContext context) {
    final page = _SoundPage(initialSound, onSoundChanged);
    // The rest of Daily currently supplies a light theme. Keep the system
    // dark palette local to this route when the host has no dark theme.
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.light &&
        MediaQuery.platformBrightnessOf(context) == Brightness.dark) {
      return Theme(
        data: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: pine,
            brightness: Brightness.dark,
          ),
        ),
        child: page,
      );
    }
    return page;
  }
}

class _SoundPage extends StatefulWidget {
  const _SoundPage(this.initialSound, this.onSoundChanged);

  final bool initialSound;
  final ValueChanged<bool>? onSoundChanged;

  @override
  State<_SoundPage> createState() => _SoundPageState();
}

class _SoundPageState extends State<_SoundPage> {
  late bool sound = widget.initialSound;
  final library = AdhanLibrary();
  final search = TextEditingController();
  final scroll = ScrollController();
  final banner = GlobalKey();
  final expanded = <String>{};
  final collapsedMatches = <String>{};
  AdhanFilter filter = AdhanFilter.all;
  AppLocalizations get strings => AppLocalizations.of(context)!;
  ColorScheme get colors => Theme.of(context).colorScheme;
  Color get surface => colors.brightness == Brightness.light
      ? Colors.white
      : colors.surfaceContainer;
  bool ready = false, loadError = false, loadingAudio = false, playing = false;
  AudioPlayer? player;
  StreamSubscription<PlayerState>? playback;
  StreamSubscription<PlayerException>? errors;
  AdhanRecording? preview;
  late final AppLifecycleListener lifecycle;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onPause: _stop);
    library.addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    loadError = false;
    _changed();
    try {
      await library.load();
      expanded.add(library.selected.country);
      ready = true;
    } catch (_) {
      loadError = true;
    }
    _changed();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    search.dispose();
    scroll.dispose();
    library.dispose();
    generation++;
    playback?.cancel();
    errors?.cancel();
    player?.dispose();
    super.dispose();
  }

  void _message(Object error) {
    if (!mounted) return;
    final label = switch (error) {
      AdhanError.space => strings.adhanSpace,
      AdhanError.invalid => strings.adhanInvalid,
      AdhanError.preview => strings.adhanPreviewError,
      AdhanError.network => strings.adhanNetwork,
      _ => strings.adhanFileError,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(label)));
  }

  Future<void> _act(Future<void> operation) async {
    try {
      await operation;
    } catch (error) {
      _message(error);
    }
  }

  Future<void> _stop() async {
    generation++;
    preview = null;
    playing = loadingAudio = false;
    _changed();
    await player?.stop();
  }

  AudioPlayer _createPlayer() {
    // just_audio requests audio focus and handles interruptions and unplugging.
    final audio = AudioPlayer();
    playback = audio.playerStateStream.listen((state) {
      if (!mounted || loadingAudio || preview == null) return;
      if (state.processingState == ProcessingState.completed) {
        _stop();
      } else if (playing != state.playing) {
        setState(() => playing = state.playing);
      }
    });
    errors = audio.errorStream.listen((_) {
      if (!mounted || preview == null || loadingAudio) return;
      _stop();
      _message(AdhanError.preview);
    });
    return audio;
  }

  Future<void> _toggle(AdhanRecording item) async {
    final ticket = ++generation;
    try {
      final audio = player ??= _createPlayer();
      if (preview == item) {
        if (loadingAudio) {
          await _stop();
          return;
        }
        if (audio.playing) {
          await audio.pause();
        } else {
          await audio.play();
        }
        return;
      }
      setState(() {
        preview = item;
        playing = false;
        loadingAudio = true;
      });
      await audio.stop();
      if (generation != ticket) return;
      if (item.builtIn) {
        await audio.setAsset(AdhanRecording.asset);
      } else {
        final path = await library.previewPath(item);
        if (generation != ticket) return;
        if (path != null) {
          await audio.setFilePath(path);
        } else {
          await audio
              .setUrl(item.url.toString())
              .timeout(const Duration(seconds: 25));
        }
      }
      if (generation != ticket) return;
      setState(() => loadingAudio = false);
      await audio.play();
    } catch (error) {
      if (generation != ticket) return;
      _stop();
      _message(error is AdhanError ? error : AdhanError.preview);
    }
  }

  Future<void> _remove([AdhanRecording? item]) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          item == null
              ? strings.adhanCleanup
              : strings.quranRemoveDownloadedAudio,
        ),
        content: Text(
          item == null ? strings.adhanConfirm : item.title(strings),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.quranCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.quranRemove),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    if (preview != null &&
        preview != library.selected &&
        (item == null || item == preview)) {
      await _stop();
    }
    if (mounted) await _act(library.removeUnused(item));
  }

  void _refilter() {
    collapsedMatches.clear();
    _changed();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      // Keep the first match in view above the keyboard, even if the
      // previous query was scrolled deep into the list.
      final offset =
          search.text.isNotEmpty && MediaQuery.viewInsetsOf(context).bottom > 0
          ? banner.currentContext?.size?.height ?? 0.0
          : 0.0;
      scroll.jumpTo(offset.clamp(0.0, scroll.position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _stop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            strings.adhanSound,
            style: titleStyle.copyWith(color: colors.onSurface),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ready
                  ? _list()
                  : loadError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          strings.adhanFileError,
                          textAlign: TextAlign.center,
                        ),
                        TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: Text(strings.adhanRetry),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        ),
        bottomNavigationBar: _bottomBar(),
      ),
    );
  }

  Widget _list() {
    final groups = library.groups(strings, search.text, filter);
    final autoExpand =
        search.text.trim().isNotEmpty || filter != AdhanFilter.all;
    final rows = <Object>[];
    for (final group in groups.entries) {
      final open = autoExpand
          ? !collapsedMatches.contains(group.key)
          : expanded.contains(group.key);
      rows.add((group: group, open: open));
      if (open) rows.addAll(group.value);
    }
    return CustomScrollView(
      controller: scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            key: banner,
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
            child: _selected(library.selected),
          ),
        ),
        PinnedHeaderSliver(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: TextField(
                controller: search,
                onChanged: (_) => _refilter(),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: surface,
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: strings.adhanSearch,
                  hintMaxLines: 2,
                  isDense: true,
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .clearButtonTooltip,
                          onPressed: () {
                            search.clear();
                            _refilter();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final value in AdhanFilter.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(switch (value) {
                        AdhanFilter.all => strings.all,
                        AdhanFilter.downloaded => strings.adhanDownloaded,
                        AdhanFilter.builtIn => strings.adhanBuiltIn,
                      }),
                      selected: filter == value,
                      showCheckmark: false,
                      onSelected: (_) {
                        filter = value;
                        _refilter();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 22,
              end: 12,
              bottom: 4,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.offline_pin_outlined,
                  size: 17,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    strings.adhanStorage(
                      (library.bytes / 1000000).toStringAsFixed(1),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: strings.adhanCleanup,
                  onPressed: library.canClean && !library.busy
                      ? () => _remove()
                      : null,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 22),
                ),
              ],
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(strings.adhanEmpty)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final radius = Radius.circular(20);
              return Material(
                color: surface,
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? radius : Radius.zero,
                  bottom: i == rows.length - 1 ? radius : Radius.zero,
                ),
                clipBehavior: Clip.antiAlias,
                child: switch (rows[i]) {
                  AdhanRecording item => _row(item),
                  (
                    group: MapEntry<String, List<AdhanRecording>> group,
                    open: bool open,
                  ) =>
                    _heading(
                      group,
                      open,
                      autoExpand ? collapsedMatches : expanded,
                    ),
                  _ => throw StateError('Invalid row'),
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _heading(
    MapEntry<String, List<AdhanRecording>> group,
    bool open,
    Set<String> toggles,
  ) {
    final code = group.key;
    return InkWell(
      onTap: () => setState(() {
        if (!toggles.add(code)) toggles.remove(code);
      }),
      child: Container(
        constraints: const BoxConstraints(minHeight: 57),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colors.outlineVariant.withValues(alpha: .4),
            ),
          ),
        ),
        child: Row(
          children: [
            if (code.isEmpty)
              Icon(Icons.public, color: colors.primary)
            else
              Text(
                group.value.first.flag,
                style: const TextStyle(fontSize: 22),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                strings.adhanCountry(code),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              MaterialLocalizations.of(context)
                  .formatDecimal(group.value.length),
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(width: 10),
            Icon(
              open ? Icons.expand_less : Icons.expand_more,
              color: colors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _play(AdhanRecording item, {bool hero = false}) {
    final active = item == preview;
    final pause = active && playing;
    final loading = active && loadingAudio;
    final color = hero
        ? pine
        : active
        ? colors.onPrimary
        : colors.primary;
    return IconButton.filled(
      tooltip: loading
          ? strings.stop
          : pause
          ? strings.quranPause
          : strings.quranPlay,
      onPressed: () => _toggle(item),
      style: IconButton.styleFrom(
        fixedSize: Size.square(hero ? 52 : 38),
        backgroundColor: hero
            ? gold
            : active
            ? colors.primary
            : colors.primary.withValues(alpha: .09),
        foregroundColor: color,
      ),
      icon: loading
          ? SizedBox.square(
              dimension: 19,
              child: CircularProgressIndicator(color: color, strokeWidth: 2),
            )
          : Icon(
              pause ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: hero ? 31 : 23,
            ),
    );
  }

  Widget _selected(AdhanRecording item) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: PatternBanner(
      child: Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline, color: gold, size: 17),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    strings.adhanSelected,
                    style: const TextStyle(
                      color: gold,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title(strings),
                        style: titleStyle.copyWith(
                          color: Colors.white,
                          fontSize: 21,
                        ),
                      ),
                      if (item.arabic.isNotEmpty || item.place.isNotEmpty)
                        Text(
                          item.arabic.isNotEmpty ? item.arabic : item.place,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _play(item, hero: true),
              ],
            ),
            const SizedBox(height: 12),
            DefaultTextStyle(
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              child: Wrap(
                spacing: 13,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${item.flag} ${strings.adhanCountry(item.country)}'.trim(),
                  ),
                  Text(item.duration, textDirection: TextDirection.ltr),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.builtIn
                            ? Icons.phone_android_rounded
                            : Icons.offline_pin_outlined,
                        size: 15,
                        color: gold,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item.builtIn
                              ? strings.adhanBuiltIn
                              : strings.adhanDownloaded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _row(AdhanRecording item) {
    final selected = item == library.selected;
    final available = library.available(item);
    final downloading = library.downloading(item);
    final failed = library.failed(item);
    final secondary = [
      item.arabic,
      if (item.aliases.isNotEmpty || item.arabic.isEmpty) item.place,
    ].where((s) => s.isNotEmpty).join(' · ');
    void choose() => _act(library.select(item));
    return Ink(
      key: ValueKey('adhan-${item.id}'),
      color: selected ? colors.primary.withValues(alpha: .11) : null,
      child: InkWell(
        onTap: available && !library.busy ? choose : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Row(
            children: [
              _play(item),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title(strings),
                      style: TextStyle(
                        color: selected ? colors.primary : colors.onSurface,
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                    if (secondary.isNotEmpty)
                      Text(
                        secondary,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.duration,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (available)
                          Icon(
                            item.builtIn
                                ? Icons.phone_android
                                : Icons.offline_pin_outlined,
                            size: 15,
                            color: colors.primary,
                            semanticLabel: item.builtIn
                                ? strings.adhanBuiltIn
                                : strings.adhanDownloaded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (available) ...[
                Semantics(
                  checked: selected,
                  inMutuallyExclusiveGroup: true,
                  child: IconButton(
                    tooltip: strings.adhanChoose,
                    icon: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: colors.primary,
                    ),
                    onPressed: library.busy ? null : choose,
                  ),
                ),
                if (!selected && !item.builtIn)
                  PopupMenuButton<bool>(
                    enabled: !library.busy,
                    onSelected: (_) => _remove(item),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: true,
                        child: Text(strings.quranRemove),
                      ),
                    ],
                  ),
              ] else if (downloading)
                IconButton(
                  tooltip: strings.quranCancel,
                  onPressed: () => library.cancel(item),
                  icon: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 27,
                        child: CircularProgressIndicator(
                          value: library.progress(item),
                          strokeWidth: 2.5,
                        ),
                      ),
                      const Icon(Icons.close, size: 16),
                    ],
                  ),
                )
              else
                IconButton(
                  tooltip: failed ? strings.adhanRetry : strings.quranDownload,
                  onPressed: () => _act(library.download(item)),
                  icon: Icon(
                    failed ? Icons.refresh : Icons.download_rounded,
                    color: colors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() => Material(
    color: surface,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (preview != null) ...[
                _player(preview!, player!),
                const Divider(height: 1),
              ],
              SwitchListTile(
                secondary: Icon(
                  sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: colors.primary,
                ),
                title: Text(
                  strings.adhanSound,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                value: sound,
                onChanged: (value) {
                  setState(() => sound = value);
                  widget.onSoundChanged?.call(value);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _player(AdhanRecording item, AudioPlayer audio) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    child: Row(
      children: [
        _play(item),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title(strings),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              StreamBuilder<Duration>(
                stream: audio.positionStream,
                builder: (context, snapshot) {
                  final duration = loadingAudio
                      ? item.seconds
                      : audio.duration?.inSeconds ?? item.seconds;
                  final current = loadingAudio
                      ? 0
                      : (snapshot.data?.inSeconds ?? 0).clamp(0, duration);
                  return Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      children: [
                        Text(
                          adhanTime(current),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Expanded(
                          child: Slider(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            value: current.toDouble(),
                            max: duration.toDouble(),
                            onChanged: loadingAudio || duration == 0
                                ? null
                                : (value) => audio.seek(
                                    Duration(seconds: value.round()),
                                  ),
                          ),
                        ),
                        Text(
                          adhanTime(duration),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: strings.stopAudio,
          onPressed: _stop,
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}
