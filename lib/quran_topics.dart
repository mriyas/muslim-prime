import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ads.dart';
import 'app_language.dart';
import 'app_theme.dart';
import 'corpus.dart';
import 'daily.dart' show gap, titleStyle;
import 'ornament.dart';
import 'recitation.dart';
import 'topic_catalog.dart';
import 'verse_card.dart';

class QuranTopics extends StatefulWidget {
  const QuranTopics({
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
  State<QuranTopics> createState() => _QuranTopicsState();
}

class _QuranTopicsState extends State<QuranTopics> {
  final search = TextEditingController();
  final scroll = ScrollController();
  final catalog = loadTopics();
  late final edition = TopicEdition.load(widget.language);
  TopicGroup? selected;

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void filter(TopicGroup? group) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => selected = group);
  }

  void open(QuranTopic topic) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: const WithoutAppBanner(),
        builder: (_) => _TopicPage(topic, widget, edition),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.language;
    final strings = language.strings;
    return FutureBuilder(
      future: catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(strings.libraryUnavailable));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final groups = snapshot.requireData;
        final items = <Widget>[];
        final matchesSearch = QuranTopic.filter(search.text);
        for (final group in groups) {
          if (selected != null && group != selected) continue;
          final matches = group.topics.where(matchesSearch).toList();
          if (matches.isEmpty) continue;
          items.add(
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(group.title(language), style: titleStyle),
                  ),
                  Text(
                    '${matches.length}',
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
          for (final topic in matches) {
            items.add(_TopicTile(topic, language, () => open(topic)));
          }
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => filter(selected),
                decoration: InputDecoration(
                  fillColor: context.colors.surfaceContainer,
                  hintText: strings.topicsSearch,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .deleteButtonTooltip,
                          onPressed: () {
                            search.clear();
                            filter(selected);
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final group in <TopicGroup?>[null, ...groups])
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                selected: selected == group,
                                label: Text(
                                  group?.title(language) ?? strings.all,
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: context.colors.primary,
                                      ),
                                ),
                                onSelected: (on) => filter(on ? group : null),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text(
                            strings.topicsEmpty,
                            style: TextStyle(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ...items,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile(this.topic, this.language, this.open);
  final QuranTopic topic;
  final AppLanguage language;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final title = topic.title(language);
    final arabic = topic.title(AppLanguage.arabic);
    return Card(
      color: context.colors.surfaceContainer,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Column(
                children: [
                  Seal(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${topic.count}',
                          style: TextStyle(
                            color: context.colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    language.strings.quranAyahs,
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: titleStyle.copyWith(fontSize: 17)),
                    if (title != arabic)
                      Text(
                        arabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          color: context.colors.primary,
                          fontFamily: 'NotoNaskh',
                          fontSize: 20,
                          height: 1.6,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicPage extends StatefulWidget {
  const _TopicPage(this.topic, this.library, this.edition);
  final QuranTopic topic;
  final QuranTopics library;
  final Future<TopicEdition> edition;

  @override
  State<_TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends State<_TopicPage> {
  AppLanguage get language => widget.library.language;
  QuranTopic get topic => widget.topic;
  late int voice = widget.library.voice.clamp(0, reciters.length - 1);
  final files = Recitations();
  late final downloads = files.init().catchError((_) {});
  final scroll = ItemScrollController();
  late final AppLifecycleListener lifecycle;
  AudioPlayer? player;
  StreamSubscription<int?>? tracking;
  StreamSubscription<PlayerException>? errors;
  int? active;
  bool loading = false;
  bool playingAll = false;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onInactive: stop);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    release();
    files.dispose();
    super.dispose();
  }

  void release() {
    tracking?.cancel();
    tracking = null;
    errors?.cancel();
    errors = null;
    player?.dispose();
    player = null;
    active = null;
    playingAll = false;
    loading = false;
  }

  void stop() => setState(release);

  void follow(int index) {
    if (scroll.isAttached) scroll.jumpTo(index: index + 1);
  }

  Future<void> openSource() async {
    stop();
    final host = language == AppLanguage.arabic ? 'ar' : 'www';
    final uri = Uri.https('$host.assabile.com', '/quran/topics/${topic.key}');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Show the same message when the platform has no browser installed.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(language.strings.journeyCouldNotOpenTheLink)),
      );
    }
  }

  Future<void> play({int? index}) async {
    final same = index == null ? playingAll : index == active;
    stop();
    if (same) return;
    final next = widget.library.createPlayer();
    setState(() {
      player = next;
      playingAll = index == null;
      active = index ?? 0;
      loading = true;
    });
    bool current() => mounted && player == next;
    void unavailable() {
      if (!mounted || player != next) return;
      stop();
      final strings = language.strings;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.quranAudioUnavailableCheckYourConnectionOrDownload,
          ),
        ),
      );
    }

    try {
      await downloads;
      if (!current()) return;
      // Playback can fail on a later ayah after the first one has loaded.
      errors = next.errorStream.listen((_) => unavailable());
      final links = index == null ? topic.verses : [topic.verses[index]];
      await next.setAudioSources([
        for (final link in links) AudioSource.uri(files.source(voice, link.id)),
      ]);
      if (!current()) return;
      if (index == null) {
        follow(0);
        tracking = next.currentIndexStream.listen((position) {
          if (!current() || position == null || position == active) return;
          setState(() => active = position);
          follow(position);
        });
      }
      setState(() => loading = false);
      await next.play();
    } catch (_) {
      unavailable();
    } finally {
      if (current()) stop();
    }
  }

  Widget heading(TopicEdition edition) {
    final strings = language.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: PatternBanner(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text(
                    topic.title(AppLanguage.arabic),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: gold,
                      fontFamily: 'NotoNaskh',
                      fontSize: 30,
                      height: 1.55,
                    ),
                  ),
                  if (language != AppLanguage.arabic)
                    Text(
                      topic.title(language),
                      textAlign: TextAlign.center,
                      style: titleStyle.copyWith(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                  gap,
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: pine,
                    ),
                    onPressed: () => play(),
                    icon: Icon(
                      playingAll
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      playingAll ? strings.stopAudio : strings.topicsListenAll,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.headphones_outlined,
              size: 20,
              color: context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  itemHeight: null,
                  value: voice,
                  items: [
                    for (var i = 0; i < reciters.length; i++)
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
        Text(
          '${strings.topicsEdition} · QuranEnc.com ${edition.version}',
          style: TextStyle(
            color: context.colors.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(strings.topicsVerseCount(topic.count), style: titleStyle),
            TextButton.icon(
              onPressed: openSource,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Assabile'),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = language.strings;
    return Scaffold(
      appBar: AppBar(title: Text(strings.quranTopics, style: titleStyle)),
      bottomNavigationBar: active == null
          ? null
          : SafeArea(
              child: ListTile(
                tileColor: pine,
                textColor: Colors.white,
                iconColor: gold,
                leading: loading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          color: gold,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.graphic_eq_rounded),
                title: Text(
                  '${topic.title(language)} · ${reference(topic.verses[active!].id)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  if (active != null) follow(active!);
                },
                trailing: IconButton(
                  onPressed: stop,
                  tooltip: strings.stopAudio,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: FutureBuilder(
              future: widget.edition,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(strings.libraryUnavailable));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final edition = snapshot.requireData;
                return ScrollablePositionedList.builder(
                  itemScrollController: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: topic.count + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) return heading(edition);
                    final index = i - 1;
                    final link = topic.verses[index];
                    final selected = active == index;
                    return VerseCard(
                      key: ValueKey(link.id),
                      link: link,
                      language: language,
                      read: widget.library.readVerse,
                      meaning: edition.meaning(link.id),
                      showArabicExplanation: true,
                      active: selected,
                      playback: IconButton.filledTonal(
                        onPressed: () => play(index: index),
                        tooltip: selected
                            ? strings.stopAudio
                            : '${strings.quranPlay} ${reference(link.id)}',
                        icon: Icon(
                          selected
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
