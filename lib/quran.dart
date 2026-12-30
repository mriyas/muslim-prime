import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ads.dart';
import 'app_theme.dart';
import 'arabic_font.dart';
import 'coach.dart';
import 'corpus.dart';
import 'daily.dart' show gap, titleStyle;
import 'l10n/generated/app_localizations.dart';
import 'languages.dart' show clean;
import 'live.dart';
import 'localized_content.dart';
import 'ornament.dart';
import 'practice.dart' show speechKey, spokenWords;
import 'quran_data.dart';
import 'reader.dart';
import 'recitation.dart';
import 'tajweed.dart';
import 'verse_story.dart';
import 'voice.dart' show speech;

export 'arabic_font.dart' show headingCode, readingFont;

part 'quran_art.dart';
part 'quran_reader.dart';
part 'quran_review.dart';

const ocean = Color(0xff073f41);
const amiri = TextStyle(fontFamily: 'AmiriQuran', fontSize: 27, height: 2.05);
final arabicTitles = arabicNames.split(' ');
final shortNames = chapters.split(' ');
String title(int s, int lang) =>
    lang == 2 ? arabicTitles[s - 1] : surahTitles[s - 1];
int count(int s) => surahStarts[s] - surahStarts[s - 1];
String labelOf(int id, int lang) => '${title(surah(id), lang)}  ·  ${ayah(id)}';
DateTime civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
int dailyGoal(int done, DateTime deadline, DateTime now) =>
    ((6236 - done) /
            math.max(1, civil(deadline).difference(civil(now)).inDays + 1))
        .ceil();

class QuranLibrary extends StatefulWidget {
  final Corpus corpus;
  final int lang;
  final Speaker speak;
  final PhoneSession Function()? makeSession;
  final Future<void> Function(int, PhoneSession)? onRecite;
  final ValueChanged<Passage>? ask;
  final VoidCallback stop;
  final SharedPreferences prefs;
  const QuranLibrary(
    this.corpus,
    this.lang,
    this.speak,
    this.stop,
    this.prefs, {
    this.ask,
    this.onRecite,
    this.makeSession,
    super.key,
  });
  @override
  State<QuranLibrary> createState() => _Library();
}

class _Library extends State<QuranLibrary> {
  final audio = Recitations();
  SharedPreferences get p => widget.prefs;
  int get lang => widget.lang;
  int get last => p.getInt('q.last') ?? 1;
  int get voice => p.getInt('q.voice') ?? 0;
  AppLocalizations get strings => interfaceStrings(context, lang);
  String get page => strings.quranPage;
  String get juz => strings.quranJuz;
  String get saved => strings.quranSaved;
  String get ayat => strings.quranAyahs;
  TextDirection get direction => Directionality.of(context);
  int tab = 0;
  String query = '';
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    audio.init().catchError((_) {
      if (mounted) {
        notice(strings.quranStorageUnavailable);
      }
    });
  }

  @override
  void dispose() {
    search.dispose();
    audio.dispose();
    super.dispose();
  }

  void notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> open(
    int id, {
    bool play = false,
    bool? mushaf,
    int? planner,
    bool practice = false,
    bool showReview = false,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: const WithoutAppBanner(),
        builder: (_) =>
            _Reading(this, id, play, mushaf, practice, planner, showReview),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget tile(Widget child, {Color? color, VoidCallback? tap}) => Material(
    color: color ?? context.colors.surfaceContainer,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: tap, child: child),
  );
  List<int> ids(String key) =>
      (p.getStringList(key) ?? []).map(int.parse).toList();
  Widget banner() {
    final s = surah(last);
    return tile(
      PatternBanner(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.containsKey('q.last')
                          ? strings.quranContinueReading
                          : strings.quranStartReading,
                      style: TextStyle(
                        color: gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: lang == 0 ? 1.6 : 0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title(s, lang),
                      style: const TextStyle(
                        fontSize: 27,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${reference(last)}    ·    $page ${pageOf(last)}    ·    $juz ${juzOf(last)}',
                      style: const TextStyle(
                        color: Color(0xffcdf1e5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: ocean,
                  minimumSize: const Size.square(54),
                ),
                onPressed: () => open(last, play: true),
                tooltip: strings.coachListen,
                icon: const Icon(Icons.play_arrow_rounded, size: 32),
              ),
            ],
          ),
        ),
      ),
      color: ocean,
      tap: () => open(last),
    );
  }

  Widget row(
    int s, {
    int? id,
    String? subtitle,
    String? head,
    Widget? end,
    bool practice = false,
    int? ordinal,
  }) {
    final number = id ?? surahStarts[s - 1];
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      leading: Seal(
        child: Text(
          '${ordinal ?? s}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.colors.primary,
          ),
        ),
      ),
      title: Text(
        head ?? title(s, lang),
        style: TextStyle(
          color: context.colors.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        subtitle ?? '${count(s)} $ayat   ·   $page ${pageOf(number)}',
        style: TextStyle(fontSize: 12, color: context.colors.onSurfaceVariant),
      ),
      trailing:
          end ??
          (lang == 2
              ? Text(surahTitles[s - 1])
              : surahArt(context, s, surahListFont, 26, 88)),
      onTap: () => open(number, practice: practice),
    );
  }

  List<Widget> list() {
    if (tab == 1) {
      return [
        for (var i = 0; i < 30; i++)
          row(
            surah(juzStarts[i]),
            id: juzStarts[i],
            ordinal: i + 1,
            end: juzArt(context, i + 1),
            head: '$juz ${i + 1}',
            subtitle:
                '${reference(juzStarts[i])}   ·   $page ${pageOf(juzStarts[i])}',
          ),
      ];
    }
    if (tab == 2) {
      final marks = ids('q.bookmarks');
      return [
        if (marks.isEmpty) empty(strings.quranTapTheBookmarkBesideAnAyahTo),
        for (final id in marks.reversed)
          row(
            surah(id),
            id: id,
            head: labelOf(id, lang),
            subtitle: p.getString('q.note.$id') ?? '$page ${pageOf(id)}',
            end: Icon(Icons.bookmark, color: context.colors.primary),
          ),
      ];
    }
    if (tab == 3) return plan();
    if (tab == 4) return downloads();
    final q = clean(query).replaceAll(RegExp('[^a-z0-9:ء-ي]'), '');
    final parts = q.split(':');
    final s = int.tryParse(parts.first) ?? 0;
    final a = parts.length == 2 ? int.tryParse(parts.last) ?? 0 : 0;
    final matches = [
      for (int i = 1; i <= 114; i++)
        if (q.isEmpty ||
            s == i ||
            [shortNames[i - 1], surahTitles[i - 1], arabicTitles[i - 1]].any(
              (v) => clean(v).replaceAll(RegExp('[^a-zء-ي]'), '').contains(q),
            ))
          i,
    ];
    return [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: search,
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: strings.quranSurahNameNumberOr2255,
            suffixIcon: q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      search.clear();
                      setState(() => query = '');
                    },
                  ),
            filled: true,
            fillColor: context.colors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
      if (parts.length == 2 && s > 0 && s <= 114 && a > 0 && a <= count(s))
        row(s, id: surahStarts[s - 1] + a - 1, head: '${title(s, lang)} · $a')
      else if (matches.isEmpty || parts.length > 1)
        empty(strings.quranNoMatchingVerse)
      else
        for (final i in matches) row(i),
    ];
  }

  Widget empty(String text) => Padding(
    padding: const EdgeInsets.all(26),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.onSurfaceVariant),
    ),
  );
  List<Widget> plan() {
    final reviews = ids('q.review')
      ..sort(
        (a, b) =>
            (p.getInt('q.due.$a') ?? 0).compareTo(p.getInt('q.due.$b') ?? 0),
      );
    final now = DateTime.now();
    final due = DateTime.fromMillisecondsSinceEpoch(
      p.getInt('q.deadline') ??
          DateTime(now.year, now.month, now.day + 29).millisecondsSinceEpoch,
    );
    final done = khatamRead(p);
    final goal = dailyGoal(done, due, now);
    return [
      Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.quranKhatamPlanner, style: titleStyle),
            gap,
            LinearProgressIndicator(
              value: done / 6236,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
            ),
            gap,
            Text('$done / 6236  ·  $goal ${strings.quranAyahsPerDay}'),
            TextButton.icon(
              onPressed: () async {
                final n = await showDatePicker(
                  context: context,
                  firstDate: now,
                  lastDate: DateTime(now.year + 5),
                  initialDate: due.isBefore(now) ? now : due,
                );
                if (n != null && mounted) {
                  await p.setInt('q.deadline', n.millisecondsSinceEpoch);
                  if (mounted) setState(() {});
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(
                '${strings.quranFinishBy} · ${MaterialLocalizations.of(context).formatMediumDate(due)}',
              ),
            ),
            if (done < 6236)
              FilledButton(
                onPressed: () {
                  if (!p.containsKey('q.deadline')) {
                    p.setInt('q.deadline', due.millisecondsSinceEpoch);
                  }
                  open(done + 1, planner: done + goal);
                },
                child: Text(
                  '${reference(done + 1)} → ${reference(done + goal)}',
                ),
              ),
            if (done > 0)
              TextButton(
                onPressed: () async {
                  final reset = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(strings.quranResetReadingPlan),
                      actions: [
                        CloseButton(onPressed: () => Navigator.pop(c, false)),
                        FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(strings.devotionsReset),
                        ),
                      ],
                    ),
                  );
                  if (reset == true && mounted) {
                    p.remove('q.pages');
                    p.remove('q.ayahs');
                    p.remove('q.deadline');
                    setState(() {});
                  }
                },
                child: Text(strings.quranResetPlan),
              ),
            gap,
            Text(strings.quranHifzRevision, style: titleStyle),
          ],
        ),
      ),
      if (reviews.isEmpty) empty(strings.quranUseTheGraduationCapOnAnyAyah),
      for (final id in reviews)
        row(
          surah(id),
          id: id,
          head: labelOf(id, lang),
          practice: true,
          subtitle: (p.getInt('q.due.$id') ?? 0) <= now.millisecondsSinceEpoch
              ? strings.quranReviewNow
              : MaterialLocalizations.of(context).formatMediumDate(
                  DateTime.fromMillisecondsSinceEpoch(p.getInt('q.due.$id')!),
                ),
        ),
    ];
  }

  Widget voices(void Function(int) choose) => DropdownButtonHideUnderline(
    child: DropdownButton<int>(
      value: voice,
      isExpanded: true,
      items: [
        for (var i = 0; i < reciters.length; i++)
          DropdownMenuItem(
            value: i,
            child: Text(
              reciters.keys.elementAt(i),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: audio.active == null ? (n) => choose(n!) : null,
    ),
  );
  List<Widget> downloads() => [
    Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: voices((v) => setState(() => p.setInt('q.voice', v))),
    ),
    empty(strings.quranEveryayahDownloadOneSurahAtATime),
    if (audio.error != null) empty(strings.quranDownloadInterruptedTapToResume),
    for (int i = 1; i <= 114; i++) downloadRow(i),
  ];
  Widget downloadRow(int s) {
    final n = audio.saved(voice, s);
    final busy = audio.active == s;
    final complete = n == count(s);
    return row(
      s,
      subtitle: '$n / ${count(s)} $ayat',
      end: IconButton(
        tooltip: busy
            ? strings.quranCancel
            : complete
            ? strings.quranRemove
            : strings.quranDownload,
        icon: Icon(
          busy
              ? Icons.stop_circle_outlined
              : complete
              ? Icons.offline_pin
              : Icons.download_outlined,
          color: context.colors.primary,
        ),
        onPressed: busy
            ? audio.cancel
            : audio.active != null
            ? null
            : () async {
                if (!complete) {
                  audio.fetch(voice, s);
                  return;
                }
                final remove = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(strings.quranRemoveDownloadedAudio),
                    actions: [
                      const CloseButton(),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: Text(strings.quranRemove),
                      ),
                    ],
                  ),
                );
                if (remove == true && mounted) await audio.remove(voice, s);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resume = _RecitationHistory.position(p);
    final tabs = [
      strings.quranSurahs,
      juz,
      saved,
      strings.quranPlan,
      strings.quranDownloads,
    ];
    return Directionality(
      textDirection: direction,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.quranTheQuran, style: titleStyle),
          actions: [
            IconButton(
              tooltip: strings.quranMushaf,
              onPressed: () => open(last, mushaf: true),
              icon: const Icon(Icons.auto_stories_outlined),
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Muslim Prime'),
                  content: SingleChildScrollView(
                    child: SelectableText(
                      '${lang == 2 ? '' : strings.studyThisAiModelMayMakeMistakesUse}\n$advisoryAr\n\nQuran · Tanzil Uthmani 1.1\nMedina page and juz boundaries · Tanzil metadata 1.0 (CC BY), converted to verse indices\nhttps://tanzil.net\n\nTranslations and tafsir · QuranEnc\nWord meanings · QuranWBW via tezcane/data-quran\nhttps://quranwbw.com\n\nRecitations · EveryAyah.com\nWord timings · cpfair/quran-align, 2016-11-24, filtered and reindexed for Alafasy and Husary · CC BY 4.0\nhttps://github.com/cpfair/quran-align\nhttps://creativecommons.org/licenses/by/4.0/\nQPC Hafs V22, KFGQPC Nastaleeq, Basmala and Quran Symbols · King Fahd Glorious Quran Printing Complex\nSurah Name V1, V2, V4 and Juz Name · QuranFonts.com\nMe Quran · © 2005 Meor Ridzuan · noncommercial use only\nDigital Khatt IndoPak, New and Old Madina · Amine Anane and Tarteel Inc. · SIL OFL 1.1\nhttps://quranfonts.com/\nAmiri Quran, Scheherazade New, Lateef, Noto Naskh Arabic · SIL OFL 1.1',
                    ),
                  ),
                  actions: [const CloseButton()],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListenableBuilder(
                listenable: audio,
                builder: (c, _) {
                  final items = list();
                  return CustomScrollView(
                    key: PageStorageKey(tab),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: banner(),
                        ),
                      ),
                      if (resume != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: tile(
                              ListTile(
                                key: const ValueKey('resume-recitation'),
                                leading: Icon(
                                  Icons.mic_none_rounded,
                                  color: context.colors.primary,
                                ),
                                title: Text(strings.quranResumeRecitation),
                                subtitle: Text(
                                  '${labelOf(resume.$1, lang)}  ·  ${strings.quranWord} ${resume.$2 + 1}',
                                ),
                                trailing: IconButton(
                                  tooltip: strings.quranRecitationSummary,
                                  onPressed: () =>
                                      open(resume.$1, showReview: true),
                                  icon: Icon(
                                    Icons.fact_check_outlined,
                                    color: context.colors.primary,
                                  ),
                                ),
                              ),
                              tap: () => open(resume.$1),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              for (int i = 0; i < tabs.length; i++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: ChoiceChip(
                                    showCheckmark: false,
                                    selectedColor: context.colors.primary,
                                    backgroundColor:
                                        context.colors.surfaceContainer,
                                    side: BorderSide.none,
                                    labelStyle: TextStyle(
                                      color: i == tab
                                          ? context.colors.onPrimary
                                          : context.colors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    label: Text(tabs[i]),
                                    selected: tab == i,
                                    onSelected: (_) {
                                      FocusScope.of(c).unfocus();
                                      setState(() => tab = i);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.all(14),
                        sliver: SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (c, i) => Material(
                            color: context.colors.surfaceContainer,
                            borderRadius: BorderRadius.vertical(
                              top: i == 0
                                  ? const Radius.circular(22)
                                  : Radius.zero,
                              bottom: i == items.length - 1
                                  ? const Radius.circular(22)
                                  : Radius.zero,
                            ),
                            child: items[i],
                          ),
                        ),
                      ),
                    ],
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
