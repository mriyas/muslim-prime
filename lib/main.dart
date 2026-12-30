import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ads.dart';
import 'app_language.dart';
import 'app_theme.dart';
import 'arabic_font.dart';
import 'assistant.dart';
import 'corpus.dart';
import 'daily.dart';
import 'introduction.dart';
import 'l10n/generated/app_localizations.dart';
import 'languages.dart';
import 'launch_splash.dart';
import 'live.dart';
import 'localized_content.dart';
import 'mentions.dart';
import 'model.dart';
import 'ornament.dart';
import 'prompt.dart';
import 'quran.dart';
import 'reader.dart';
import 'voice.dart';

part 'studio.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Prime(showSplash: true, showIntroduction: true));
}

class Prime extends StatefulWidget {
  final bool download;
  final bool showSplash, showIntroduction;

  const Prime({
    super.key,
    this.download = true,
    this.showSplash = false,
    this.showIntroduction = false,
  });

  @override
  State<Prime> createState() => _PrimeState();
}

class _PrimeState extends State<Prime> {
  AppLanguage language = AppLanguage.english;

  final banners = BannerNavigation();

  @override
  void dispose() {
    banners.dispose();
    super.dispose();
  }

  SharedPreferences? preferences;
  late bool ready = !widget.showIntroduction;

  @override
  void initState() {
    super.initState();
    if (!ready) restoreSetup();
  }

  Future<void> restoreSetup() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = AppLanguage.restore(prefs);
    if (!saved.available) {
      await prefs.setString(AppLanguage.preference, AppLanguage.english.code);
    }
    if (!mounted) return;
    setState(() {
      preferences = prefs;
      language = saved.available ? saved : AppLanguage.english;
      ready = prefs.getBool(Introduction.completionKey) ?? false;
    });
    if (ready) startAds();
  }

  void startAds() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ads.start();
    });
  }

  void selectLanguage(AppLanguage value) => setState(() => language = value);

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: language.locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    debugShowCheckedModeBanner: false,
    navigatorObservers: [banners],
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars(Theme.of(context).brightness),
      child: ArabicFontScope(
        child: ListenableBuilder(
          listenable: Listenable.merge([banners.visible, ads]),
          child: LiveHost(
            child: widget.showSplash ? LaunchSplash(child: child!) : child!,
          ),
          builder: (context, content) {
            final show = ready && banners.visible.value;
            // The navigation bar and the banner share one system inset.
            return ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: show && ads.displaySlots,
                child: Column(
                  children: [
                    Expanded(child: content!),
                    if (show) const AdSlot.banner(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
    title: 'Muslim Prime',
    theme: primeTheme(Brightness.light),
    darkTheme: primeTheme(Brightness.dark),
    themeMode: ThemeMode.system,
    home: !ready
        ? preferences == null
              ? const Scaffold()
              : Introduction(
                  prefs: preferences!,
                  language: language,
                  onLanguage: selectLanguage,
                  onDone: () {
                    setState(() => ready = true);
                    startAds();
                  },
                )
        : Home(
            onDashboardChanged: banners.dashboardChanged,
            download: widget.download,
            language: language,
            onLanguage: selectLanguage,
          ),
  );
}

class Home extends StatefulWidget {
  final bool download;

  final AppLanguage language;
  final ValueChanged<AppLanguage>? onLanguage;
  final ValueChanged<bool>? onDashboardChanged;
  const Home({
    super.key,
    required this.download,
    this.language = AppLanguage.english,
    this.onLanguage,
    this.onDashboardChanged,
  });

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final dailyKey = GlobalKey<State<Daily>>();
  final changes = ValueNotifier<int>(0);

  void update(VoidCallback action) {
    setState(action);
    changes.value++;
  }

  Future<void> focusPassage(Passage source) async {
    if (busy) {
      message(strings.mainFinishYourQuestionFirst);
      return;
    }
    await stop();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: source.quran ? const WithoutAppBanner() : null,
        builder: (_) => _PassageDesk(this, source),
      ),
    );
    await stop();
  }

  final input = TextEditingController();
  final scroll = ScrollController();
  int get lang => widget.language.contentIndex;
  AppLocalizations get strings => widget.language.strings;
  int filter = 0;
  double progress = 0;
  bool failed = false, busy = false, submitted = false;
  String? pendingQuestion;
  Grounded? response;
  String? modelPath;
  bool modelBusy = false,
      modelFailed = false,
      enabled = true,
      writing = false,
      abstained = false;
  double modelProgress = 0;
  late final Future<MentionIndex> index = MentionIndex.load();
  Future<void> setupModel({bool download = false}) async {
    if (!Platform.isAndroid || modelBusy) return;
    update(() {
      modelBusy = true;
      modelFailed = false;
      modelProgress = 0;
    });
    try {
      final path = await prepareQA((v) {
        if (mounted && v - modelProgress > .005) {
          update(() => modelProgress = v);
        }
      }, download: download);
      if (path != null) {
        await speech.invokeMethod<bool>('prepareAnswers');
      }
      if (mounted) update(() => modelPath = path);
    } catch (_) {
      if (mounted) update(() => modelFailed = true);
    } finally {
      if (mounted) update(() => modelBusy = false);
    }
  }

  Encoder? encoder;

  @override
  void initState() {
    super.initState();
    if (widget.download) {
      load();
      prepare();
      prepareVoice();
      setupModel();
    }
  }

  Future<void> load() async {
    update(() {
      failed = false;
      progress = 0;
    });
    try {
      final e = await Encoder.load((v) {
        if (mounted && v - progress > .01) update(() => progress = v);
      });
      if (!mounted) {
        await e.session.close();
        return;
      }
      update(() {
        encoder = e;
      });
    } catch (e) {
      debugPrint('Model setup: $e');
      if (mounted) update(() => failed = true);
    }
  }

  @override
  void dispose() {
    corpus?.db.close();
    encoder?.session.close();
    changes.dispose();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void show(Grounded? r, List<Passage> found) {
    FocusScope.of(context).unfocus();
    update(() {
      pendingQuestion = null;
      response = r;
      hits = found;
      submitted = true;
      busy = false;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Corpus? corpus;
  MentionResult? mentions;
  bool countUnavailable = false;
  String get countHelp => strings.mainICouldnTMatchOneNameFor;
  late final Future<Corpus> libraryReady = Corpus.load();
  List<Passage> hits = [];
  String? speechPath;
  double speechProgress = 0;
  bool recording = false, voiceFailed = false;
  final questions = <String>[];
  Future<void> prepare() async {
    try {
      final c = await libraryReady;
      if (!mounted) {
        await c.db.close();
        return;
      }
      update(() => corpus = c);
    } catch (e) {
      if (mounted) {
        message(strings.libraryUnavailable);
      }
    }
  }

  Future<void>? _preparingSpeech;
  Future<void> prepareVoice() => _preparingSpeech ??= _loadVoice().whenComplete(
    () => _preparingSpeech = null,
  );

  Future<String?> _tasbeehModel() async {
    if (!mounted || busy) return null;
    if (speechPath == null) await prepareVoice();
    return mounted && !busy ? speechPath : null;
  }

  Future<void> _loadVoice() async {
    if (!Platform.isAndroid) return;
    update(() {
      voiceFailed = false;
      speechProgress = 0;
    });
    try {
      final path = await loadSpeech((v) {
        if (mounted && v - speechProgress > .02) {
          update(() => speechProgress = v);
        }
      });
      if (mounted) update(() => speechPath = path);
    } catch (e) {
      if (mounted) update(() => voiceFailed = true);
    }
  }

  Future<void> stop() async {
    if (Platform.isAndroid && widget.download) {
      await speech.invokeMethod('stop');
    }
  }

  Future<void> speak(String text, int l) async {
    try {
      final ok = await speech.invokeMethod<bool>('speak', {
        'lang': codes[l],
        'text': text,
      });
      if (ok == true) return;
    } catch (_) {}
    if (mounted) {
      message(strings.mainInstallAnOfflineLanguagesLVoiceIn(languages[l]));
    }
  }

  Future<void> listen({Future<void> Function(String)? onHeard}) async {
    if (recording) {
      await stop();
      return;
    }
    if (busy || speechPath == null) return;
    await stop();
    if (await speech.invokeMethod<bool>('permission') != true) {
      if (mounted) {
        message(strings.mainMicrophonePermissionNeeded);
      }
      return;
    }
    if (!mounted) return;
    update(() {
      recording = true;
      busy = true;
    });
    try {
      final heard = await speech.invokeMethod<String>('listen', {
        'path': speechPath,
        'lang': codes[lang],
      });
      if (!mounted) return;
      if (heard == null || heard.trim().isEmpty) throw const FormatException();

      update(() {
        recording = false;
        busy = false;
      });
      if (onHeard != null) {
        await onHeard(heard);
      } else {
        input.text = heard;
        await search(spoken: true);
      }
    } catch (_) {
      if (mounted) {
        update(() {
          recording = false;
          busy = false;
        });
        message(strings.mainNoClearSpeechTryAgain);
      }
    }
  }

  Future<void> search({bool spoken = false}) async {
    if (busy || input.text.trim().isEmpty) return;
    final question = input.text.trim();
    // The offline corpus indexes the original example in its content language.
    final raw =
        examples
            .where((r) => strings.contentLabel(r.$2[lang]) == question)
            .firstOrNull
            ?.$2[lang] ??
        question;
    input.clear();
    FocusScope.of(context).unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    update(() {
      busy = true;
      pendingQuestion = question;
    });
    try {
      await stop();
      if (!mounted) return;
      final command = normalized(raw);
      final previous = hits.firstOrNull;
      final explain = {
        'explain',
        'explain this',
        'explain it',
        'read the explanation',
        'tafsir',
        'tafseer',
        'تفسير',
        'اشرح',
        'اشرحها',
        'التفسير',
        'വിശദീകരിക്കുക',
        'തഫ്സീർ',
        'വിശദീകരണം',
      }.contains(command);
      final more = {
        'next',
        'next verse',
        'read the next verse',
        'التالية',
        'التالي',
        'الاية التالية',
        'അടുത്തത്',
        'അടുത്ത ആയത്ത്',
      }.contains(command);
      final again = {
        'repeat',
        'again',
        'اعد',
        'كرر',
        'വീണ്ടും',
      }.contains(command);
      final follow = (previous != null && (explain || more || again));
      final counting = countQuestion(raw);
      final count = widget.download && counting
          ? (await index).count(raw)
          : follow && again
          ? mentions
          : null;
      List<Passage> found;
      if (count != null) {
        found = await count.passages(await libraryReady);
      } else if (counting) {
        found = [];
      } else if (follow) {
        found = hits;
        if (more) {
          final rows = await corpus!.db.query(
            'docs',
            where: 'id=? AND (s=0)=?',
            whereArgs: [previous.id + 1, previous.quran ? 0 : 1],
          );
          found = rows.map(Passage.new).toList();
        }
      } else {
        final c = widget.download ? await libraryReady : null;
        found = await c?.search(raw, lang, encoder) ?? [];
      }
      if (!mounted) return;
      Grounded? result = follow && again ? response : null;
      final shouldWrite =
          enabled &&
          modelPath != null &&
          found.isNotEmpty &&
          count == null &&
          (!follow || explain);
      if (shouldWrite) {
        update(() {
          writing = true;
          submitted = false;
          hits = [];
        });
        try {
          result = await generate(
            modelPath!,
            explain
                ? widget.language.content == null
                      ? 'Explain this passage'
                      : strings.mainExplainThisPassage
                : raw,
            explain ? [found.first] : found,
            lang,
          );
        } catch (e) {
          debugPrint('Generation unavailable: $e');
        } finally {
          if (mounted) update(() => writing = false);
        }
      }
      if (!mounted) return;
      abstained = shouldWrite && result == null;
      questions.remove(question);
      questions.insert(0, question);
      if (questions.length > 8) questions.removeLast();
      countUnavailable = counting && count == null;
      mentions = count;
      show(result, found);
      if (spoken) {
        if (countUnavailable) {
          await speak(countHelp, lang);
          return;
        }
        if (count != null) {
          await speak(count.answer(lang), lang);
          return;
        }
        if (result != null) {
          await speak(result.explanation, lang);
          return;
        }
        if (abstained) {
          await speak(noEvidence, lang);
          return;
        }
        final first = found.firstOrNull;
        final detail = first?.note(lang) ?? '';
        final text = explain && detail.isNotEmpty
            ? detail
            : (first == null
                  ? strings.mainNoSupportedAnswer
                  : first.text(lang).isNotEmpty
                  ? first.text(lang)
                  : first.text(2));
        await speak(text, first != null && first.text(lang).isEmpty ? 2 : lang);
      }
    } catch (e) {
      if (mounted) {
        update(() => busy = false);
        pendingQuestion = null;
        input.text = question;
        message(strings.mainSearchUnavailable);
      }
    }
  }

  Future<void> browse(int n) async {
    if (corpus == null) return;
    await stop();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        settings: n == 0 ? null : const WithoutAppBanner(),
        builder: (_) =>
            Reader(corpus!, lang, n, speak, stop, ask: focusPassage),
      ),
    );
  }

  Future<void> chaptersSheet() async {
    if (corpus == null || recording) return;
    await stop();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: const WithoutAppBanner(),
        builder: (_) => QuranLibrary(
          corpus!,
          lang,
          speak,
          stop,
          prefs,
          ask: focusPassage,
          onRecite: (id, session) =>
              Daily.recitation(dailyKey, prefs, id, session),
        ),
      ),
    );
  }

  Future<void> sources() async {
    final notice = await corpus?.db.query('notices');
    final license = (await Future.wait([
      for (final file in ['whisper', 'llama', 'morphology', 'qwen'])
        rootBundle.loadString('assets/$file-license.txt'),
    ])).join('\n');
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            heading('QuranEnc.com'),
            paragraph(
              'Rowwad English 1.0.22 · Kunhi Malayalam 1.0.3 · Hilali & Khan 1.1.3 · Al-Muyassar 1.0.1 · Malayalam Al-Mukhtasar 1.0.0',
            ),
            link('QuranEnc', Uri.parse('https://quranenc.com/')),
            heading('HadeethEnc.com'),
            paragraph(strings.hadithEditionNote),
            link(
              'Quranic Arabic Corpus · Kais Dukes, v0.4',
              Uri.parse('https://corpus.quran.com/'),
            ),
            link(
              'Qwen3 · 1.7B Q4_K_M',
              Uri.parse(qaOrigin.split('/resolve').first),
            ),
            link('Tanzil Project', Uri.parse('https://tanzil.net/')),
            SelectableText(notice?.first['text']?.toString() ?? ''),
            SelectableText(license),
          ],
        ),
      ),
    );
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) message(uri.toString());
  }

  Widget link(String label, Uri uri) => TextButton.icon(
    onPressed: () => open(uri),
    icon: const Icon(Icons.open_in_new, size: 17),
    label: Text(label),
  );
  Widget heading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      height: 1.5,
    ),
  );
  Widget paragraph(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: SelectableText(
      text,
      style: const TextStyle(fontSize: 17, height: 1.65),
    ),
  );
  String get noEvidence => strings.mainICouldnTVerifyAnAnswerFrom;
  Widget answer(
    BuildContext context,
    Grounded reply,
    Passage passage, {
    bool pinned = false,
  }) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: heading(strings.mainAiAnswer)),
              IconButton(
                tooltip: strings.mainCopyWithSource,
                onPressed: () => Clipboard.setData(
                  ClipboardData(
                    text:
                        "${lang == 0 ? '${reply.explanation}\n' : ''}“${reply.quote}”\n${strings.sourceLabel(passage)}"
                        "${passage.quran ? ' · ${passage.quranLink}' : ''}",
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 19),
              ),
              IconButton(
                onPressed: () => speak(reply.explanation, lang),
                icon: const Icon(Icons.volume_up_outlined),
              ),
            ],
          ),
          if (lang == 0) paragraph(reply.explanation),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pinned
                      ? strings.sourceLabel(passage)
                      : '[${reply.index + 1}] ${strings.sourceLabel(passage)}',
                  style: TextStyle(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (lang == 2 || passage.text(lang).isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ArabicPassage(
                      reply.quote,
                      style: TextStyle(
                        fontSize: 22,
                        height: 2,
                        color: context.colors.onSurface,
                      ),
                    ),
                  )
                else
                  paragraph(reply.quote),
              ],
            ),
          ),
          if (!pinned)
            TextButton.icon(
              onPressed: busy ? null : () => focusPassage(passage),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: Text(strings.mainAskAboutThisPassage),
            ),
          const SizedBox(height: 12),
          Text(strings.mainAiExplanationsCanBeWrongCheckThe),
        ],
      ),
    ),
  );
  Widget modelControls() {
    if (modelPath != null) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(strings.mainOfflineAiAnswers),
        subtitle: const Text('Qwen3 · 1.7B'),
        value: enabled,
        onChanged: busy ? null : (v) => update(() => enabled = v),
      );
    }
    if (modelBusy) {
      return Column(
        children: [
          Text(
            modelProgress == 0
                ? strings.mainCheckingModel
                : 'Qwen3 · ${(modelProgress * 100).round()}%',
          ),
          LinearProgressIndicator(
            value: modelProgress > 0 ? modelProgress : null,
          ),
        ],
      );
    }
    return OutlinedButton.icon(
      onPressed: busy ? null : () => setupModel(download: true),
      icon: const Icon(Icons.download_outlined),
      label: Text(
        modelFailed
            ? strings.mainRetryAiDownload111Gb
            : strings.mainDownloadOfflineAi111Gb,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = encoder != null;
    final rows = examples.where((r) => filter == 0 || r.$1 == (filter == 1));
    return Daily(
      key: dailyKey,
      onDashboardChanged: widget.onDashboardChanged,
      voicePath: () => busy ? null : speechPath,
      tasbeehModel: Platform.isAndroid && widget.download
          ? _tasbeehModel
          : null,
      ask: focusPassage,
      lang: lang,
      language: widget.language,
      corpus: corpus,
      libraryReady: widget.download ? libraryReady : null,
      study: study(ready, rows),
      speak: speak,
      stop: stop,
      onLanguage: busy ? null : changeLanguage,
      quran: chaptersSheet,
      homeWidgets: Platform.isAndroid,
      hadith: () => browse(0),
      recording: recording,
    );
  }

  void changeLanguage(AppLanguage language) => update(() {
    widget.onLanguage?.call(language);
    submitted = false;
    hits = [];
    response = null;
    mentions = null;
    input.clear();
    filter = 0;
  });

  Widget composer(
    BuildContext context,
    TextEditingController field,
    VoidCallback submit, {
    Future<void> Function(String)? onHeard,
  }) => Container(
    margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.colors.outlineVariant),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12104e43),
          blurRadius: 20,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recording) Text(strings.mainListeningTapStopToFinish),
        TextField(
          controller: field,
          readOnly: busy,
          maxLines: 3,
          minLines: 1,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.colors.surfaceContainer,
            hintMaxLines: 1,
            hintText: onHeard != null
                ? strings.mainAskAboutThisText
                : strings.mainAskAQuestionOrEnter2183,
            border: OutlineInputBorder(
              borderSide: BorderSide.none,
              borderRadius: BorderRadius.circular(15),
            ),
            prefixIcon: Platform.isAndroid
                ? IconButton(
                    onPressed: recording || speechPath != null && !busy
                        ? () => listen(onHeard: onHeard)
                        : null,
                    icon: Icon(
                      recording ? Icons.stop_circle : Icons.mic,
                      color: recording ? context.colors.error : null,
                    ),
                  )
                : null,
            suffixIcon: IconButton(
              onPressed: busy ? null : submit,
              tooltip: strings.search,
              icon: busy
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Icon(Icons.search, color: context.colors.primary),
            ),
          ),
        ),
      ],
    ),
  );
  Widget study(bool ready, Iterable<(bool, List<String>)> rows) {
    return Directionality(
      textDirection: Directionality.of(context),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: context.colors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Prime AI',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 21,
                            color: context.colors.onSurface,
                            letterSpacing: -.6,
                          ),
                        ),
                      ),
                      if (submitted)
                        IconButton(
                          tooltip: strings.mainNewQuestion,
                          onPressed: busy
                              ? null
                              : () {
                                  stop();
                                  changeLanguage(widget.language);
                                  scroll.jumpTo(0);
                                },
                          icon: const Icon(Icons.edit_square, size: 20),
                        ),
                      IconButton(
                        tooltip: strings.stopAudio,
                        onPressed: stop,
                        icon: const Icon(Icons.stop_circle_outlined, size: 21),
                      ),
                      LanguagePicker(
                        widget.language,
                        busy ? null : changeLanguage,
                      ),
                    ],
                  ),
                ),
                composer(context, input, search),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    children: [
                      if (!submitted && !busy) ...[
                        _Intro(
                          strings.mainQuranHadith,
                          widget.language.content == null
                              ? strings.studyLanguageNotice
                              : strings.mainAskWhatAPassageMeansCheckThe,
                          statusLabel,
                        ),
                        if (Platform.isAndroid &&
                            widget.download &&
                            modelPath == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: modelControls(),
                          ),
                        const SizedBox(height: 18),
                      ],
                      if (pendingQuestion != null) _Question(pendingQuestion!),
                      if (busy && !recording)
                        _Working(
                          writing
                              ? strings.mainReadingThePassages
                              : strings.mainSearchingOffline,
                        ),
                      if (submitted && questions.isNotEmpty)
                        _Question(questions.first),
                      if (submitted) ...[
                        if (mentions != null)
                          Row(
                            children: [
                              Expanded(
                                child: heading(
                                  strings.studyNameOccursTotalTimesInTheArabic(
                                    mentions!.name,
                                    mentions!.total,
                                    mentions!.refs.length,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    speak(mentions!.answer(lang), lang),
                                icon: const Icon(Icons.volume_up_outlined),
                              ),
                            ],
                          )
                        else if (response != null)
                          answer(context, response!, hits[response!.index])
                        else if (countUnavailable)
                          paragraph(countHelp)
                        else if (abstained)
                          paragraph(noEvidence)
                        else if (hits.isEmpty)
                          paragraph(
                            strings.mainNoSupportedAnswerPleaseChooseAQuran,
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (hits.isNotEmpty) ...[
                        heading(strings.mainRelatedPassages),
                        if (response == null && mentions == null)
                          Wrap(
                            spacing: 8,
                            children: [
                              if (hits.first.note(lang).isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(Icons.volume_up_outlined),
                                  label: Text(strings.mainExplanation),
                                  onPressed: () =>
                                      speak(hits.first.note(lang), lang),
                                ),
                              ActionChip(
                                label: Text(strings.coachNext),
                                onPressed: busy
                                    ? null
                                    : () {
                                        input.text = strings.coachNext;
                                        search();
                                      },
                              ),
                            ],
                          ),
                        for (final (i, p) in hits.indexed)
                          PassageView(
                            p,
                            lang,
                            speak,
                            ask: focusPassage,
                            citation: response != null && i < 4 ? i + 1 : null,
                            expanded:
                                i == 0 &&
                                    response == null &&
                                    mentions == null ||
                                lang != 0 && response?.index == i,
                          ),
                        if (mentions != null &&
                            hits.length < mentions!.refs.length)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () async {
                                    final current = mentions!;
                                    final page = await current.passages(
                                      corpus!,
                                      offset: hits.length,
                                    );
                                    if (mounted && current == mentions) {
                                      update(() => hits = [...hits, ...page]);
                                    }
                                  },
                            child: Text(strings.mainMoreVerses),
                          ),
                        const SizedBox(height: 12),
                      ],

                      if (!submitted && !busy) ...[
                        heading(strings.mainExampleQuestions),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final (i, name) in [
                              strings.all,
                              strings.quran,
                              strings.hadith,
                            ].indexed)
                              ChoiceChip(
                                label: Text(name),
                                selected: filter == i,
                                showCheckmark: false,
                                onSelected: (_) => update(() => filter = i),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final r in rows) ...[
                          ListTile(
                            tileColor: context.colors.surfaceContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            leading: Icon(
                              r.$1
                                  ? Icons.menu_book_rounded
                                  : Icons.library_books_outlined,
                              color: context.colors.primary,
                              size: 21,
                            ),
                            enabled: !busy,
                            onTap: () {
                              input.text = strings.contentLabel(r.$2[lang]);
                              search();
                            },
                            title: Text(
                              strings.contentLabel(r.$2[lang]),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: context.colors.onSurface,
                                height: 1.5,
                              ),
                            ),

                            trailing: Icon(
                              Icons.north_east_rounded,
                              color: context.colors.primary,
                            ),
                          ),
                          const SizedBox(height: 7),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          strings
                              .mainStudySummariesOnlyForPersonalRulingsConsult,
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (corpus != null) ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy ? null : chaptersSheet,
                                child: Text(strings.mainQuran6236),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy ? null : () => browse(0),
                                child: Text(strings.mainHadith3213),
                              ),
                            ),
                            IconButton(
                              onPressed: sources,
                              icon: const Icon(Icons.info_outline),
                            ),
                          ],
                        ),
                        if (questions.isNotEmpty)
                          ExpansionTile(
                            title: Text(strings.mainRecentQuestions),
                            children: [
                              for (final q in questions)
                                ListTile(
                                  title: Text(q),
                                  onTap: busy
                                      ? null
                                      : () {
                                          input.text = q;
                                          search();
                                        },
                                ),
                            ],
                          ),
                      ],

                      ExpansionTile(
                        title: Text(strings.mainOfflineSettings),
                        leading: const Icon(Icons.tune),
                        children: [
                          if (Platform.isAndroid &&
                              widget.download &&
                              (modelPath != null || submitted))
                            modelControls(),
                          Container(
                            decoration: BoxDecoration(
                              color: pine,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                if (Platform.isAndroid && widget.download)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          recording
                                              ? strings
                                                    .mainListeningTapStopToFinish
                                              : voiceFailed
                                              ? strings.mainVoiceUnavailable
                                              : speechPath == null
                                              ? 'Whisper · 32.2 MB · ${(speechProgress * 100).round()}%'
                                              : strings.mainTapTheMicToAsk,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      if (voiceFailed)
                                        IconButton(
                                          onPressed: prepareVoice,
                                          icon: const Icon(
                                            Icons.refresh,
                                            color: Colors.white,
                                          ),
                                        ),
                                      IconButton(
                                        onPressed: stop,
                                        icon: const Icon(
                                          Icons.stop_circle_outlined,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (!ready && !failed && widget.download)
                                  LinearProgressIndicator(
                                    value: progress > 0 ? progress : null,
                                    color: const Color(0xffe2c585),
                                  ),
                                Row(
                                  children: [
                                    Icon(
                                      ready
                                          ? Icons.offline_pin_outlined
                                          : Icons.download_outlined,
                                      color: Colors.white70,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        ready
                                            ? strings.mainOfflineSearchReady
                                            : failed
                                            ? strings
                                                  .mainDownloadFailedLibraryAvailable
                                            : strings.mainPreparingSearch232Mb,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    if (failed)
                                      IconButton(
                                        onPressed: load,
                                        icon: const Icon(
                                          Icons.refresh,
                                          color: Colors.white,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const AdOptions(),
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

  String get statusLabel => modelPath != null && enabled
      ? strings.mainOnDeviceAi
      : strings.mainLibrarySearch;
}
