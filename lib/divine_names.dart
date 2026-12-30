import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:line_icons/line_icons.dart';

import 'app_language.dart';
import 'arabic_font.dart';
import 'corpus.dart';
import 'daily.dart' show gap, gold, muted, titleStyle;
import 'main.dart' show ink, pine;
import 'name_catalog.dart';
import 'ornament.dart';
import 'quran_data.dart';
import 'recitation.dart';
import 'stickers.dart';

bool get _supportsStickers =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

class NamesLibrary extends StatefulWidget {
  const NamesLibrary({
    super.key,
    required this.language,
    required this.readVerse,
    this.voice = 0,
  });

  final AppLanguage language;
  final Future<Passage> Function(int) readVerse;
  final int voice;

  @override
  State<NamesLibrary> createState() => _NamesLibraryState();
}

class _NamesLibraryState extends State<NamesLibrary> {
  final catalog = loadNames();
  final search = TextEditingController();
  final scroll = ScrollController();
  String query = '';

  @override
  void dispose() {
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  void filter(String value) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => query = value);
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
        return ListView(
          controller: scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                      if (_supportsStickers) ...[
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: pine,
                          ),
                          onPressed: () {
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
              onChanged: filter,
              decoration: InputDecoration(
                fillColor: Colors.white,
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
            if (names.isEmpty) Center(child: Text(strings.growthNoMatches)),
            for (final name in names)
              _NameTile(name, widget.language, () {
                FocusScope.of(context).unfocus();
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => _NameDetail(all, name.number - 1, widget),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _NameTile extends StatelessWidget {
  const _NameTile(this.name, this.language, this.open);
  final DivineName name;
  final AppLanguage language;
  final VoidCallback open;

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
          style: const TextStyle(color: muted),
        ),
      ],
    );
    final arabic = Text(
      name.arabic,
      textDirection: TextDirection.rtl,
      style: const TextStyle(
        fontFamily: 'NotoNaskh',
        color: pine,
        fontSize: 28,
        height: 1.65,
      ),
    );
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                  style: const TextStyle(
                    color: pine,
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
              const Icon(Icons.chevron_right, color: muted, size: 19),
            ],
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
          Text(strings.namesRelatedHint, style: const TextStyle(color: muted)),
        Row(
          children: [
            const Icon(Icons.headphones_outlined, size: 19, color: muted),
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
                          style: const TextStyle(color: pine),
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
                return _VerseCard(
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

class _VerseCard extends StatefulWidget {
  const _VerseCard({
    required this.link,
    required this.language,
    required this.read,
    required this.playback,
  });
  final NameVerse link;
  final AppLanguage language;
  final Future<Passage> Function(int) read;
  final Widget playback;

  @override
  State<_VerseCard> createState() => _VerseCardState();
}

class _VerseCardState extends State<_VerseCard> {
  late Future<Passage> verse = widget.read(widget.link.id);

  @override
  Widget build(BuildContext context) {
    final id = widget.link.id;
    final lang = widget.language.contentIndex;
    final strings = widget.language.strings;
    final chapter = surah(id) - 1;
    final title = lang == 2
        ? arabicNames.split(' ')[chapter]
        : surahTitles[chapter];
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$title · ${reference(id)}',
                    style: const TextStyle(
                      color: pine,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                widget.playback,
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder(
              future: verse,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton.icon(
                    onPressed: () => setState(() => verse = widget.read(id)),
                    icon: const Icon(Icons.refresh),
                    label: Text(strings.shelvesLibraryUnavailableTryAgain),
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final passage = snapshot.requireData;
                final translation = passage.text(lang);
                final note = passage.note(lang);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ArabicPassage(
                      passage.text(2),
                      highlights: widget.link.words,
                      style: const TextStyle(
                        fontSize: 25,
                        height: 2,
                        color: ink,
                      ),
                    ),
                    if (lang != 2 && translation.isNotEmpty) ...[
                      const Divider(height: 24),
                      SelectableText(
                        translation,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: ink,
                        ),
                      ),
                    ],
                    if (note.isNotEmpty)
                      ExpansionTile(
                        title: Text(strings.mainExplanation),
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (lang == 2)
                            ArabicPassage(note)
                          else
                            SelectableText(
                              note,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontSize: 16, height: 1.6),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
