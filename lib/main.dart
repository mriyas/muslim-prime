import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_language.dart';
import 'arabic_font.dart';
import 'assistant.dart';
import 'corpus.dart';
import 'daily.dart';
import 'l10n/generated/app_localizations.dart';
import 'languages.dart';
import 'launch_splash.dart';
import 'mentions.dart';
import 'model.dart';
import 'ornament.dart';
import 'prompt.dart';
import 'quran.dart';
import 'reader.dart';
import 'voice.dart';

part 'studio.dart';

void main() => runApp(const Prime(showSplash: true));

const pine = Color(0xff104e43),
    paper = Color(0xfff6f6f0),
    ink = Color(0xff173c33);

class Prime extends StatefulWidget {
  final bool download;
  final bool showSplash;

  const Prime({super.key, this.download = true, this.showSplash = false});

  @override
  State<Prime> createState() => _PrimeState();
}

class _PrimeState extends State<Prime> {
  AppLanguage language = AppLanguage.english;

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: language.locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    debugShowCheckedModeBanner: false,
    builder: (_, child) => ArabicFontScope(
      child: widget.showSplash ? LaunchSplash(child: child!) : child!,
    ),
    title: 'Muslim Prime',
    theme: _buildTheme(),
    home: Home(
      download: widget.download,
      language: language,
      onLanguage: (value) => setState(() => language = value),
    ),
  );

  ThemeData _buildTheme() => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: pine, primary: pine),
    scaffoldBackgroundColor: paper,
    dividerTheme: const DividerThemeData(
      color: Color(0xffe4ebe6),
      thickness: 1,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      side: BorderSide.none,
      backgroundColor: Colors.white,
      selectedColor: const Color(0xffcceadd),
      labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xfff1f5f1),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(16),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: pine, width: 1.3),
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    listTileTheme: const ListTileThemeData(iconColor: pine, textColor: ink),

    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xffd6eee5),
      elevation: 0,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
    ),
  );
}

class Home extends StatefulWidget {
  final bool download;

  final AppLanguage language;
  final ValueChanged<AppLanguage>? onLanguage;
  const Home({
    super.key,
    required this.download,
    this.language = AppLanguage.english,
    this.onLanguage,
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
      message(
        t(
          'Finish your question first',
          'ചോദ്യം പൂർത്തിയാക്കുക',
          'أكمل سؤالك أولا',
        ),
      );
      return;
    }
    await stop();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _PassageDesk(this, source)),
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

  String t(String en, String ml, String ar) => [en, ml, ar][lang];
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
  String get countHelp => t(
    'I couldn’t match one name for a whole-Quran count. Try the name in Arabic or another spelling.',
    'ഖുർആനിലുടനീളം എണ്ണാൻ ഒരു പേര് തിരിച്ചറിയാനായില്ല. അറബിയിലോ മറ്റൊരു അക്ഷരവിന്യാസത്തിലോ ചോദിക്കുക.',
    'لم أتمكن من تحديد اسم واحد لعدّه في القرآن كله. جرّب كتابة الاسم بالعربية أو بتهجئة أخرى.',
  );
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

  Future<void> prepareVoice() async {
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
      message(
        t(
          'Install an offline ${languages[l]} voice in Android text-to-speech settings.',
          'Android ക്രമീകരണങ്ങളിൽ ${languages[l]} ശബ്ദം ഡൗൺലോഡ് ചെയ്യുക.',
          'نزّل صوت ${languages[l]} من إعدادات تحويل النص إلى كلام.',
        ),
      );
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
        message(
          t(
            'Microphone permission needed',
            'മൈക്ക് അനുമതി ആവശ്യമാണ്',
            'اسمح باستخدام الميكروفون',
          ),
        );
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
        message(
          t(
            'No clear speech. Try again.',
            'വീണ്ടും സംസാരിക്കുക',
            'حاول التحدث مجددًا',
          ),
        );
      }
    }
  }

  Future<void> search({bool spoken = false}) async {
    if (busy || input.text.trim().isEmpty) return;
    final raw = input.text.trim();
    input.clear();
    FocusScope.of(context).unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    update(() {
      busy = true;
      pendingQuestion = raw;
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
                ? t(
                    'Explain this passage',
                    'ഈ ഭാഗം വിശദീകരിക്കുക',
                    'اشرح هذا النص',
                  )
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
      questions.remove(raw);
      questions.insert(0, raw);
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
                  ? t(
                      'No supported answer.',
                      'ഈ ചോദ്യത്തിന് ഉത്തരമില്ല.',
                      'لا توجد إجابة مدعومة.',
                    )
                  : first.text(lang).isNotEmpty
                  ? first.text(lang)
                  : first.text(2));
        await speak(text, first != null && first.text(lang).isEmpty ? 2 : lang);
      }
    } catch (e) {
      if (mounted) {
        update(() => busy = false);
        pendingQuestion = null;
        input.text = raw;
        message(t('Search unavailable', 'തിരയാൻ കഴിഞ്ഞില്ല', 'تعذر البحث'));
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
            paragraph(
              'Arabic 2026-10-14 · English and Malayalam 2026-06-02. Only reports graded صحيح in the Arabic edition. HadeethEnc IDs are separate from Bukhari numbers.',
            ),
            link('HadeethEnc', Uri.parse('https://hadeethenc.com/')),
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
      color: ink,
      height: 1.5,
    ),
  );
  Widget paragraph(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: SelectableText(
      text,
      style: const TextStyle(fontSize: 17, height: 1.65, color: ink),
    ),
  );
  String get noEvidence => t(
    'I couldn’t verify an answer from these sources.',
    'ഈ സ്രോതസ്സുകളിൽ നിന്ന് ഉത്തരം സ്ഥിരീകരിക്കാനായില്ല.',
    'لم أتمكن من توثيق إجابة من هذه المصادر.',
  );
  Widget answer(Grounded reply, Passage passage, {bool pinned = false}) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: heading(
                  t(
                    'AI answer',
                    'AI തിരഞ്ഞെടുത്ത ഭാഗം',
                    'نص اختاره الذكاء الاصطناعي',
                  ),
                ),
              ),
              IconButton(
                tooltip: t('Copy with source', 'പകർത്തുക', 'نسخ مع المصدر'),
                onPressed: () => Clipboard.setData(
                  ClipboardData(
                    text:
                        "${lang == 0 ? '${reply.explanation}\n' : ''}“${reply.quote}”\n${passage.label} · ${passage.link(lang)}",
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
              color: const Color(0xffedf6f1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pinned
                      ? passage.label
                      : '[${reply.index + 1}] ${passage.label}',
                  style: const TextStyle(
                    color: pine,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (lang == 2 || passage.text(lang).isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ArabicPassage(
                      reply.quote,
                      style: const TextStyle(
                        fontSize: 22,
                        height: 2,
                        color: ink,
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
              label: Text(
                t(
                  'Ask about this passage',
                  'ഇതിനെക്കുറിച്ച് ചോദിക്കൂ',
                  'اسأل عن النص',
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            t(
              'AI explanations can be wrong. Check the full passage below.',
              'താഴെയുള്ള തെളിവുകൾ പരിശോധിക്കുക.',
              'راجع النصوص المرقمة أدناه.',
            ),
          ),
        ],
      ),
    ),
  );
  Widget modelControls() {
    if (modelPath != null) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          t('Offline AI answers', 'ഓഫ്‌ലൈൻ AI മറുപടി', 'إجابات ذكية دون اتصال'),
        ),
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
                ? t('Checking model…', 'പരിശോധിക്കുന്നു…', 'جارٍ التحقق…')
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
            ? t(
                'Retry AI download · 1.11 GB',
                'വീണ്ടും ശ്രമിക്കുക · 1.11 GB',
                'إعادة المحاولة · 1.11 GB',
              )
            : t(
                'Download offline AI · 1.11 GB',
                'ഓഫ്‌ലൈൻ AI ഡൗൺലോഡ് · 1.11 GB',
                'تنزيل الذكاء الاصطناعي · 1.11 GB',
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = encoder != null;
    final rows = examples.where((r) => filter == 0 || r.$1 == (filter == 1));
    return Daily(
      key: dailyKey,
      voicePath: () => busy ? null : speechPath,
      ask: focusPassage,
      lang: lang,
      language: widget.language,
      corpus: corpus,
      study: study(ready, rows),
      speak: speak,
      stop: stop,
      onLanguage: busy ? null : changeLanguage,
      quran: chaptersSheet,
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
    TextEditingController field,
    VoidCallback submit, {
    Future<void> Function(String)? onHeard,
  }) => Container(
    margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xffc6dcd2)),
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
        if (recording)
          Text(
            t(
              'Listening… Tap stop to finish',
              'കേൾക്കുന്നു…',
              'جارٍ الاستماع…',
            ),
          ),
        TextField(
          controller: field,
          readOnly: busy,
          maxLines: 3,
          minLines: 1,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            hintMaxLines: 1,
            hintText: onHeard != null
                ? t(
                    'Ask about this text',
                    'ഈ ഭാഗത്തെക്കുറിച്ച് ചോദിക്കൂ',
                    'اسأل عن هذا النص',
                  )
                : t(
                    'Ask a question or enter 2:183',
                    'ചോദ്യമോ 2:183 പോലുള്ള ആയത്തോ',
                    'اكتب سؤالًا أو مرجعًا مثل 2:183',
                  ),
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
                      color: recording ? Colors.red : null,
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
                  : const Icon(Icons.search, color: pine),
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
                      const Icon(Icons.auto_awesome, color: pine, size: 20),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'Prime AI',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 21,
                            color: ink,
                            letterSpacing: -.6,
                          ),
                        ),
                      ),
                      if (submitted)
                        IconButton(
                          tooltip: t(
                            'New question',
                            'പുതിയ ചോദ്യം',
                            'سؤال جديد',
                          ),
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
                composer(input, search),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    children: [
                      if (!submitted && !busy) ...[
                        _Intro(
                          t(
                            'Quran & Hadith',
                            'ഖുർആനും ഹദീസും',
                            'القرآن والحديث',
                          ),
                          t(
                            'Ask what a passage means. Check the exact words behind each answer.',
                            'അർത്ഥം ചോദിക്കൂ. ഓരോ മറുപടിയുടെയും ഉറവിടം വായിക്കൂ.',
                            'اسأل عن معنى النص وراجع الدليل لكل إجابة.',
                          ),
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
                              ? t(
                                  'Reading the passages…',
                                  'വായിക്കുന്നു…',
                                  'جارٍ قراءة النصوص…',
                                )
                              : t(
                                  'Searching offline…',
                                  'തിരയുന്നു…',
                                  'جارٍ البحث…',
                                ),
                        ),
                      if (submitted && questions.isNotEmpty)
                        _Question(questions.first),
                      if (submitted) ...[
                        if (mentions != null)
                          Row(
                            children: [
                              Expanded(child: heading(mentions!.answer(lang))),
                              IconButton(
                                onPressed: () =>
                                    speak(mentions!.answer(lang), lang),
                                icon: const Icon(Icons.volume_up_outlined),
                              ),
                            ],
                          )
                        else if (response != null)
                          answer(response!, hits[response!.index])
                        else if (countUnavailable)
                          paragraph(countHelp)
                        else if (abstained)
                          paragraph(noEvidence)
                        else if (hits.isEmpty)
                          paragraph(
                            t(
                              'No supported answer. Please choose a Quran or hadith question from the library.',
                              'ഈ ചോദ്യത്തിന് ഇവിടെ ഉത്തരമില്ല. താഴെയുള്ള ഖുർആൻ, ഹദീസ് ചോദ്യങ്ങളിൽ നിന്ന് തിരഞ്ഞെടുക്കുക.',
                              'لا توجد إجابة مدعومة هنا. اختر سؤالًا من مكتبة القرآن والحديث.',
                            ),
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (hits.isNotEmpty) ...[
                        heading(
                          t(
                            'Related passages',
                            'ബന്ധപ്പെട്ട ഭാഗങ്ങൾ',
                            'نصوص ذات صلة',
                          ),
                        ),
                        if (response == null && mentions == null)
                          Wrap(
                            spacing: 8,
                            children: [
                              if (hits.first.note(lang).isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(Icons.volume_up_outlined),
                                  label: Text(
                                    t('Explanation', 'വിശദീകരണം', 'الشرح'),
                                  ),
                                  onPressed: () =>
                                      speak(hits.first.note(lang), lang),
                                ),
                              ActionChip(
                                label: Text(t('Next', 'അടുത്തത്', 'التالي')),
                                onPressed: busy
                                    ? null
                                    : () {
                                        input.text = t(
                                          'Next',
                                          'അടുത്തത്',
                                          'التالي',
                                        );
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
                            child: Text(
                              t(
                                'More verses',
                                'കൂടുതൽ ആയത്തുകൾ',
                                'المزيد من الآيات',
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                      ],

                      if (!submitted && !busy) ...[
                        heading(
                          t(
                            'Example questions',
                            'മാതൃകാ ചോദ്യങ്ങൾ',
                            'أمثلة على الأسئلة',
                          ),
                        ),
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
                            tileColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            leading: Icon(
                              r.$1
                                  ? Icons.menu_book_rounded
                                  : Icons.library_books_outlined,
                              color: pine,
                              size: 21,
                            ),
                            enabled: !busy,
                            onTap: () {
                              input.text = r.$2[lang];
                              search();
                            },
                            title: Text(
                              r.$2[lang],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: ink,
                                height: 1.5,
                              ),
                            ),

                            trailing: const Icon(
                              Icons.north_east_rounded,
                              color: pine,
                            ),
                          ),
                          const SizedBox(height: 7),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          t(
                            'Study summaries only. For personal rulings, consult a qualified scholar.',
                            'പഠനത്തിനുള്ള സംഗ്രഹങ്ങൾ മാത്രം. വ്യക്തിഗത മതവിധികൾക്ക് പണ്ഡിതനെ സമീപിക്കുക.',
                            'ملخصات للدراسة فقط. استشر عالمًا مؤهلًا للفتاوى الشخصية.',
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (corpus != null) ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy ? null : chaptersSheet,
                                child: Text(
                                  t(
                                    'Quran · 6,236',
                                    'ഖുർആൻ · 6,236',
                                    'القرآن · ٦٢٣٦',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy ? null : () => browse(0),
                                child: Text(
                                  t(
                                    'Hadith · 3,213',
                                    'ഹദീസ് · 3,213',
                                    'الحديث · ٣٢١٣',
                                  ),
                                ),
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
                            title: Text(
                              t(
                                'Recent questions',
                                'മുൻ ചോദ്യങ്ങൾ',
                                'الأسئلة الأخيرة',
                              ),
                            ),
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
                        title: Text(
                          t(
                            'Offline settings',
                            'ഓഫ്‌ലൈൻ ക്രമീകരണങ്ങൾ',
                            'إعدادات دون اتصال',
                          ),
                        ),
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
                                              ? t(
                                                  'Listening… Tap stop to finish',
                                                  'കേൾക്കുന്നു…',
                                                  'جارٍ الاستماع…',
                                                )
                                              : voiceFailed
                                              ? t(
                                                  'Voice unavailable',
                                                  'ശബ്ദം ലഭ്യമല്ല',
                                                  'الصوت غير متاح',
                                                )
                                              : speechPath == null
                                              ? 'Whisper · 32.2 MB · ${(speechProgress * 100).round()}%'
                                              : t(
                                                  'Tap the mic to ask',
                                                  'സംസാരിക്കാൻ മൈക്ക് അമർത്തുക',
                                                  'اضغط على الميكروفون للسؤال',
                                                ),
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
                                            ? t(
                                                'Offline search ready',
                                                'ഓഫ്‌ലൈൻ തിരച്ചിൽ സജ്ജം',
                                                'البحث متاح دون اتصال',
                                              )
                                            : failed
                                            ? t(
                                                'Download failed · Library available',
                                                'ഡൗൺലോഡ് പരാജയപ്പെട്ടു',
                                                'تعذر التنزيل، المكتبة متاحة',
                                              )
                                            : t(
                                                'Preparing search · 23.2 MB',
                                                'തയ്യാറാക്കുന്നു · 23.2 MB',
                                                'جارٍ إعداد البحث · 23.2 MB',
                                              ),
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
      ? t('On-device AI', 'ഓഫ്‌ലൈൻ AI', 'ذكاء محلي')
      : t('Library search', 'തിരയൽ', 'بحث في المكتبة');
}
