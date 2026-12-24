import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'arabic_font.dart';
import 'corpus.dart';
import 'daily.dart' show gold, gap, titleStyle, muted;
import 'fbank.dart';
import 'main.dart' show pine;
import 'ornament.dart';
import 'phone_model.dart';
import 'practice.dart';
import 'recitation.dart';
import 'tajweed.dart';
import 'voice.dart';

const advisoryAr =
    'هذا المعلّم القرآني نموذج ذكاء اصطناعي قد يخطئ؛ فهو للإعانة فقط ولا يُعتمد عليه، وليس بديلاً عن معلّمٍ مُتقِنٍ مُجاز؛ لأنّ القرآن لا يُؤخذ إلا بالمشافهة.';
const advisoryEn =
    'This AI model may make mistakes. Use it only for practice and do not rely on it. It cannot replace a qualified, authorized teacher. The Quran is received through oral transmission (mushafahah).';
const advisoryMl =
    'ഈ നിർമിതബുദ്ധി മാതൃകയ്ക്ക് തെറ്റാം. ഇത് പരിശീലന സഹായം മാത്രം. ഇതിനെ ആശ്രയിക്കരുത്. ഖുർആൻ വാമൊഴിയായി നേരിട്ട് പഠിക്കേണ്ടതിനാൽ പ്രാവീണ്യവും ഇജാസത്തുമുള്ള അധ്യാപകന് പകരമല്ല ഇത്.';
String coachTitle(int l) =>
    ['Tajweed & pronunciation', 'തജ്‌വീദും ഉച്ചാരണവും', 'التجويد والنطق'][l];
List _parseHafs(Uint8List data) =>
    jsonDecode(utf8.decode(gzip.decode(data))) as List;
Future<List> _targets() async => compute(
  _parseHafs,
  Uint8List.sublistView(await rootBundle.load('assets/hafs.gz')),
);
final _hafs = _targets();
Future<List> _loadConnected() async => compute(
  _parseHafs,
  Uint8List.sublistView(await rootBundle.load('assets/hafs_flow.gz')),
);
final _connected = _loadConnected();
Future<List> _wordTargets() async => compute(
  _parseHafs,
  Uint8List.sublistView(await rootBundle.load('assets/hafs_words.gz')),
);
final _singleWords = _wordTargets();

extension RecitationColors on MatchBand {
  Color get fill => switch (this) {
    MatchBand.veryGreen => const Color(0xff00733e),
    MatchBand.lightGreen => const Color(0xffa4e4a3),
    MatchBand.orange => const Color(0xffffb14a),
    MatchBand.lightRed => const Color(0xffffcfcd),
    MatchBand.red => const Color(0xffb22b40),
    MatchBand.clearRed => const Color(0xfffa1520),
  };
  Color get text => switch (this) {
    MatchBand.veryGreen || MatchBand.red => Colors.white,
    _ => const Color(0xff161311),
  };
}

// The reader or practice route owns this session. Verse widgets may be
// replaced even while verification, download or native startup is in flight.
class PhoneSession {
  final progress = ValueNotifier<double>(0);
  Future<bool>? _pending;
  http.Client? _client;
  bool _disposed = false, _opened = false, _ready = false;
  bool get ready => _ready;

  Future<bool> prepare({bool download = false}) {
    if (_disposed) throw StateError('Closed phoneme session');
    if (_ready) return Future.value(true);
    return _pending ??= _prepare(download).whenComplete(() => _pending = null);
  }

  Future<bool> _prepare(bool download) async {
    progress.value = 0;
    try {
      if (download) _client = http.Client();
      final file = await phoneModel(
        download: _client,
        progress: (p) {
          if (!_disposed && p - progress.value > .005) progress.value = p;
        },
      );
      if (_disposed || file == null) return false;
      await _hafs;
      if (_disposed) return false;
      return await open(file.path);
    } finally {
      _client?.close();
      _client = null;
    }
  }

  @visibleForTesting
  Future<bool> open(String path) async {
    if (_disposed) throw StateError('Closed phoneme session');
    if (_ready) return true;
    _opened = true;
    await speech.invokeMethod('openPhones', path);
    if (_disposed) return false;
    final check = await speech.invokeMethod<Float32List>(
      'inferPhones',
      Float32List(160 * 64),
    );
    if (check == null || check.length != 32 * 43) {
      throw const FormatException();
    }
    return _ready = !_disposed;
  }

  final scores = <FlowPoint, int>{};
  List<FlowPoint> Function()? visibleWords;
  Future<void> streamRecitation(
    FlowPoint start,
    bool Function() active,
    Future<void> Function(FlowPoint, bool, bool) update, {
    bool stopOnMistake = false,
  }) async {
    final targets = await _connected;
    final tokens = (await _hafs)[0];
    if (!active()) return;
    final cursor = RecitationFlow(targets, start, stopOnMistake: stopOnMistake);
    var end = 0;
    bool closed = false;
    Object? failure;
    final capture = speech
        .invokeMethod<Uint8List>('capturePhones', true)
        .then<void>(
          (_) {
            closed = true;
          },
          onError: (Object e) {
            failure = e;
            closed = true;
          },
        );
    try {
      while (active() && !closed) {
        await Future<void>.delayed(const Duration(milliseconds: 170));
        if (!active() || closed) break;
        final frame = await speech.invokeListMethod<dynamic>(
          'phonePreview',
          end,
        );
        if (frame == null || !active()) continue;
        end = frame.first as int;
        final pcm = frame.last as Uint8List;
        final features = await compute(featuresFromChannel, pcm);
        if (!active()) break;
        final raw = await speech.invokeMethod<Float32List>(
          'inferPhones',
          features,
        );
        if (!active() || raw == null) break;
        cursor.accept(
          decodePhones(raw, tokens),
          sliding: end * 2 > pcm.length,
          visibleWords: stopOnMistake ? null : visibleWords,
        );
        final stop = cursor.mistake || cursor.finished;
        if (stop) await speech.invokeMethod('stop');
        if (active() && (cursor.changed || stop)) {
          scores.addAll(cursor.scores);
          await update(cursor.current, cursor.mistake, cursor.finished);
        }
        if (stop) return;
      }
      if (active()) throw failure ?? const FormatException();
    } finally {
      if (!closed && active()) await speech.invokeMethod('stop');
      await capture;
    }
  }

  Future<void> follow(
    int id,
    int part,
    bool Function() active,
    ValueChanged<int> update,
  ) async {
    final data = await _hafs;
    final cursor = LiveCursor(data[1][id - 1][part]);
    int end = 0;
    while (active()) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!active()) return;
      final snapshot = await speech.invokeListMethod<dynamic>(
        'phonePreview',
        end,
      );
      if (!active() || snapshot == null) continue;
      end = snapshot.first as int;
      final pcm = snapshot.last as Uint8List;
      final features = await compute(featuresFromChannel, pcm);
      if (!active()) return;
      final raw = await speech.invokeMethod<Float32List>(
        'inferPhones',
        features,
      );
      if (!active() || raw == null) return;
      update(
        cursor.follow(
          decodePhones(raw, data[0]),
          sliding: end * 2 > pcm.length,
        ),
      );
    }
  }

  Future<SoundReport?> evaluate(
    Uint8List pcm,
    int id,
    int part,
    int? focus,
    bool Function() active,
  ) async {
    final features = await compute(featuresFromChannel, pcm);
    if (!active()) return null;
    final raw = await speech.invokeMethod<Float32List>('inferPhones', features);
    if (!active()) return null;
    final data = await _hafs;
    List target = data[1][id - 1][part];
    if (focus != null) {
      final singles = await _singleWords;
      target = singles[1][singles[0][id - 1][part * 8 + focus]];
    }
    if (!active()) return null;
    return gradeSounds(target, decodePhones(raw!, data[0]));
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _ready = false;
    _client?.close();
    progress.dispose();
    if (_opened) speech.invokeMethod('closePhones');
  }
}

class Coach extends StatefulWidget {
  final PhoneSession session;
  final Passage verse;
  final Corpus? corpus;
  final ValueChanged<Passage>? onAdvanced;
  final int lang, start;
  final SharedPreferences prefs;
  final Widget Function(Passage verse, int word, bool retry, bool continuous)?
  reader;
  final Widget? controls;
  final ValueChanged<int>? onOffset;
  final VoidCallback? onAsk;
  const Coach(
    this.verse,
    this.lang,
    this.prefs, {
    super.key,
    required this.session,
    this.corpus,
    this.onAdvanced,
    this.start = 0,
    this.controls,
    this.reader,
    this.onOffset,
    this.onAsk,
  });
  @override
  State<Coach> createState() => _CoachState();
}

class _CoachState extends State<Coach> {
  int get lang => widget.lang;
  late Passage current = widget.verse;
  int get id => current.id;
  String t(String a, String b, String c) => [a, b, c][lang];
  late List<String> all = spokenWords(current.text(2));
  late int part = widget.start ~/ 8;
  List<String> get words => all.skip(part * 8).take(8).toList();
  SoundReport? report;
  bool get ready => widget.session.ready;
  bool busy = true, missing = false, mic = false, playing = false;
  String? error;
  final files = Recitations();
  AudioPlayer? audio;
  int generation = 0;
  final scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onPause: pause,
      onHide: pause,
      onInactive: () {
        if (mic || advancing || demonstrating) pause();
      },
    );
    busy = !ready;
    if (busy) prepare();
  }

  Future<void> prepare({bool download = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      missing = !await widget.session.prepare(download: download);
    } catch (e) {
      debugPrint('Offline phoneme initialization failed: $e');
      error = t(
        'Could not prepare the sound model. Check storage and retry.',
        'മോഡൽ തുറക്കാനായില്ല. സംഭരണസ്ഥലം പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.',
        'تعذر تجهيز النموذج. تحقق من المساحة وأعد المحاولة.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> play() async {
    final token = ++generation;
    if (playing) {
      audio?.stop();
      setState(() => playing = false);
      return;
    }
    setState(() {
      playing = true;
      error = null;
    });
    try {
      if (files.root == null) await files.init();
      if (!mounted || token != generation) return;
      final player = audio ??= AudioPlayer();
      await player
          .setAudioSource(
            AudioSource.uri(
              files.source(widget.prefs.getInt('q.voice') ?? 0, id),
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (mounted && token == generation) await player.play();
    } catch (_) {
      if (mounted && token == generation) {
        error = t(
          'Download the surah in Quran to listen offline.',
          'ഓഫ്‌ലൈനായി കേൾക്കാൻ സൂറ ഡൗൺലോഡ് ചെയ്യുക.',
          'نزّل السورة للاستماع دون اتصال.',
        );
      }
    } finally {
      if (mounted && token == generation) setState(() => playing = false);
    }
  }

  bool get guided => widget.prefs.getBool('mentor.guidedCorrections') ?? false;
  bool get handsFree => widget.prefs.getBool('mentor.handsFree') ?? true;
  String get continuousHint => t(
    'Keep reciting across ayahs. Pause anytime.',
    'ആയത്തുകൾ തുടർച്ചയായി ഓതാം. എപ്പോൾ വേണമെങ്കിലും നിർത്താം.',
    'واصل التلاوة بين الآيات. يمكنك التوقف متى شئت.',
  );
  bool get continuous =>
      handsFree && (widget.prefs.getBool('mentor.continuous') ?? true);
  final prompt = WordPrompt();
  bool demonstrating = false;
  bool correction = false;
  int? retry;
  bool advancing = false, finished = false;
  int live = 0;
  bool details = false;
  int attempt = 0;
  Timer? next;
  late final AppLifecycleListener lifecycle;
  bool active(int token) =>
      mounted &&
      token == attempt &&
      (ModalRoute.of(context)?.isCurrent ?? false) &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void pause() {
    if (!mounted || !ready || !busy) return;
    attempt++;
    next?.cancel();
    prompt.stop();
    if (mic || demonstrating) speech.invokeMethod('stop');
    demonstrating = false;
    setState(() {
      busy = false;
      advancing = false;
      mic = false;
    });
  }

  Future<void> continuePractice(int token) async {
    if (!active(token)) {
      if (mounted && token == attempt) pause();
      return;
    }
    if (retry == null) {
      if ((part + 1) * 8 < all.length) {
        part++;
      } else {
        if (id == 6236) {
          setState(() {
            busy = false;
            advancing = false;
            finished = true;
          });
          return;
        }
        final target = id + 1;
        Passage? passage;
        try {
          passage = (await widget.corpus?.ref(
            surah(target),
            ayah(target),
          ))?.firstOrNull;
        } catch (_) {
          passage = null;
        }
        if (!mounted || token != attempt) return;
        if (!active(token)) {
          pause();
          return;
        }
        if (passage == null || passage.id != target) {
          setState(() {
            busy = false;
            advancing = false;
            error = t(
              'Next ayah unavailable.',
              'അടുത്ത ആയത്ത് ലഭ്യമല്ല.',
              'الآية التالية غير متاحة.',
            );
          });
          return;
        }
        current = passage;
        all = spokenWords(current.text(2));
        part = 0;
        widget.prefs.setInt('mentor.verse', id);
        widget.onAdvanced?.call(current);
      }
      widget.onOffset?.call(part * 8);
      report = null;
      live = 0;
    }
    setState(() {
      busy = false;
      advancing = false;
    });
    // Paint the new prompt before opening the microphone.
    await WidgetsBinding.instance.endOfFrame;
    if (active(token) && !busy && !playing) await assess();
  }

  Future<void> moveCursor(
    int token,
    FlowPoint point,
    bool wrong,
    bool done,
  ) async {
    final (target, word) = point;
    final passage = target == id
        ? current
        : (await widget.corpus?.ref(surah(target), ayah(target)))?.firstOrNull;
    if (!active(token)) return;
    if (passage == null || passage.id != target) throw const FormatException();
    if (target != id) {
      current = passage;
      all = spokenWords(passage.text(2));
      widget.onAdvanced?.call(passage);
      widget.prefs.setInt('mentor.verse', id);
    }
    part = word ~/ 8;
    live = word % 8;
    widget.onOffset?.call(part * 8);
    if (wrong) {
      correction = true;
      retry = live;
      widget.prefs.setInt('mentor.retry', id);
      widget.prefs.setInt('mentor.retryOffset', part * 8);
    }
    finished = done;
    setState(() {});
  }

  Future<void> demonstrate(int token) async {
    setState(() {
      mic = false;
      demonstrating = true;
    });
    if (files.root == null && widget.controls != null) {
      try {
        await files.init();
      } catch (_) {}
    }
    if (!active(token)) return;
    final voiced = await prompt.pronounce(
      files,
      id,
      part * 8 + retry!,
      words[retry!],
      () => active(token),
    );
    if (!active(token)) return;
    setState(() {
      demonstrating = false;
      if (!voiced) {
        error = t(
          'Voice unavailable. Repeat the highlighted word.',
          'ശബ്ദം ലഭ്യമല്ല. വാക്ക് ഓതുക.',
          'الصوت غير متاح. أعد الكلمة.',
        );
      }
    });
  }

  Future<void> assess() async {
    if (mic) {
      if (continuous && retry == null) {
        pause();
        return;
      }
      setState(() => mic = false);
      await speech.invokeMethod('stop');
      return;
    }
    if (busy || playing) return;
    final token = ++attempt;
    final focus = retry;
    bool again = false;
    setState(() {
      busy = true;
      finished = false;
      error = null;
      if (focus == null) report = null;
    });
    try {
      final allowed = await speech.invokeMethod<bool>('permission');
      if (!mounted || token != attempt) return;
      if (allowed != true) {
        error = t(
          'Allow microphone access to recite.',
          'മൈക്ക് അനുമതി നൽകുക.',
          'اسمح باستخدام الميكروفون.',
        );
        return;
      }
      if (!active(token)) return;
      setState(() {
        live = focus ?? (continuous ? live : 0);
        mic = true;
        details = false;
      });
      if (continuous && focus == null) {
        widget.session.scores.clear();
        await widget.session.streamRecitation(
          (id, part * 8 + live),
          () => active(token) && mic,
          (point, wrong, done) => moveCursor(token, point, wrong, done),
          stopOnMistake: guided,
        );
        if (!active(token) || !correction) return;
        await demonstrate(token);
        again = active(token);
        return;
      }
      if (focus == null && words.length > 1) {
        unawaited(
          widget.session
              .follow(id, part, () => active(token) && mic, (word) {
                if (active(token) &&
                    mic &&
                    word != live &&
                    word < words.length) {
                  setState(() => live = word);
                }
              })
              .catchError((Object e) {
                debugPrint('Live preview unavailable: $e');
              }),
        );
      }
      final pcm = await speech.invokeMethod<Uint8List>(
        'capturePhones',
        correction ? 'repeat' : null,
      );
      if (!active(token)) return;
      setState(() => mic = false);
      if (pcm == null || pcm.length < 10000) throw const FormatException();
      final grade = await widget.session.evaluate(
        pcm,
        id,
        part,
        focus,
        () => active(token),
      );
      if (!active(token)) return;
      if (correction && focus != null && (grade?.pronunciation ?? 0) <= 95) {
        await demonstrate(token);
        again = active(token);
        return;
      }
      if (grade == null ||
          grade.words.length != (focus == null ? words.length : 1) ||
          grade.pronunciation == null) {
        throw const FormatException();
      }
      if (correction && focus != null) {
        widget.session.scores[(id, part * 8 + focus)] = grade.pronunciation!;
        correction = false;
        retry = null;
        final prefs = widget.prefs;
        if (prefs.getInt('mentor.retry') == id) {
          prefs.remove('mentor.retry');
          prefs.remove('mentor.retryOffset');
        }
        final word = part * 8 + focus + 1;
        if (word >= all.length && id == 6236) {
          finished = true;
          return;
        }
        await moveCursor(
          token,
          word >= all.length ? (id + 1, 0) : (id, word),
          false,
          false,
        );
        again = continuous && active(token);
        return;
      }
      if (focus == null) {
        report = grade;
      } else {
        report!.words[focus] = grade.words.single;
      }
      retry = report!.firstRetry;
      final prefs = widget.prefs;
      prefs.setInt('mentor.verse', id);
      if (retry != null) {
        prefs.setInt('mentor.retry', id);
        prefs.setInt('mentor.retryOffset', part * 8);
      } else if (prefs.getInt('mentor.retry') == id &&
          prefs.getInt('mentor.retryOffset') == part * 8) {
        prefs.remove('mentor.retry');
        prefs.remove('mentor.retryOffset');
      }
      again = handsFree && active(token);
    } catch (e) {
      if (!mounted || token != attempt) return;
      error = e is PlatformException && e.code == 'inferPhones'
          ? t(
              'Model failed. Reopen practice.',
              'പരിശീലനം വീണ്ടും തുറക്കുക.',
              'أعد فتح التدريب.',
            )
          : t(
              'No reliable match. Tap Recite to try again.',
              'വ്യക്തമായി കേട്ടില്ല. വീണ്ടും ഓതുക.',
              'تعذرت المطابقة. اضغط اتل للمحاولة مجددًا.',
            );
    } finally {
      if (mounted && token == attempt) {
        setState(() {
          busy = again;
          advancing = again;
          mic = false;
        });
        if (scroll.hasClients) {
          scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
        if (again) {
          next = Timer(Duration(milliseconds: retry == null ? 950 : 1600), () {
            if (continuous && report == null && active(token)) {
              setState(() {
                busy = false;
                advancing = false;
              });
              assess();
            } else {
              continuePractice(token);
            }
          });
        }
      }
    }
  }

  @override
  void dispose() {
    attempt++;
    next?.cancel();
    lifecycle.dispose();
    generation++;
    audio?.dispose();
    files.dispose();
    scroll.dispose();
    prompt.dispose();
    if (mic || demonstrating) speech.invokeMethod('stop');
    demonstrating = false;
    super.dispose();
  }

  String sound(String s) => switch (s) {
    'َ' => 'ـَ',
    'ُ' => 'ـُ',
    'ِ' => 'ـِ',
    'ۦ' => 'ـِي',
    'ۥ' => 'ـُو',
    'ا' => 'ـَا',
    'ڇ' => 'Qalqalah',
    'ں' => 'Ghunnah',
    '' => '—',
    _ => s,
  };
  String label(String rule) => switch (rule) {
    'Madd' => t('Madd', 'മദ്ദ്', 'المد'),
    'Qalqalah' => t('Qalqalah', 'ഖൽഖല', 'القلقلة'),
    'Ghunnah' => t('Ghunnah', 'ഗുന്ന', 'الغنة'),
    'Ikhfa' => t('Ikhfa', 'ഇഖ്ഫാ', 'الإخفاء'),
    'Iqlab' => t('Iqlab', 'ഇഖ്‌ലാബ്', 'الإقلاب'),
    'Izhar' => t('Izhar', 'ഇദ്ഹാർ', 'الإظهار'),
    'Idgham' => t('Idgham', 'ഇദ്ഗാം', 'الإدغام'),
    _ => t('Shaddah', 'ശദ്ദ്', 'الشدة'),
  };
  String feedbackTip(String rule) => switch (rule) {
    'Madd' => t(
      'Compare how long you hold this vowel with the reciter.',
      'സ്വരം നീട്ടുന്ന സമയം ഖാരിയുടേതുമായി താരതമ്യം ചെയ്യുക.',
      'قارن زمن المد بتلاوة القارئ.',
    ),
    'Qalqalah' => t(
      'Listen for the release of the consonant without adding a vowel.',
      'സ്വരം ചേർക്കാതെ അക്ഷരത്തിന്റെ പ്രതിധ്വനി ശ്രദ്ധിക്കുക.',
      'استمع إلى القلقلة دون إضافة حركة.',
    ),
    'Ghunnah' => t(
      'Listen for the sustained nasal sound.',
      'മൂക്കിലൂടെയുള്ള ശബ്ദം ശ്രദ്ധിക്കുക.',
      'انتبه لاستمرار صوت الغنة.',
    ),
    'Ikhfa' => t(
      'Listen for the nasal transition into the next letter.',
      'അടുത്ത അക്ഷരത്തിലേക്കുള്ള ഗുന്ന ശ്രദ്ധിക്കുക.',
      'انتبه للغنة عند الانتقال إلى الحرف التالي.',
    ),
    'Iqlab' => t(
      'Listen for the nasal meem before baa.',
      'ബായ്ക്ക് മുമ്പുള്ള മീമിന്റെ ഗുന്ന ശ്രദ്ധിക്കുക.',
      'استمع إلى غنة الميم قبل الباء.',
    ),
    'Izhar' => t(
      'Keep the two sounds distinct.',
      'രണ്ട് ശബ്ദങ്ങളും വ്യക്തമായി ഉച്ചരിക്കുക.',
      'أظهر الصوتين بوضوح.',
    ),
    'Idgham' => t(
      'Compare how the reciter joins the two sounds.',
      'ഖാരി ശബ്ദങ്ങൾ ചേർക്കുന്നത് ശ്രദ്ധിക്കുക.',
      'قارن إدغام الصوتين بتلاوة القارئ.',
    ),
    _ => t(
      'Repeat the doubled consonant slowly.',
      'ഇരട്ട അക്ഷരം പതുക്കെ ആവർത്തിക്കുക.',
      'كرر الحرف المشدد ببطء.',
    ),
  };
  Widget feedback(int i, WordGrade g) {
    final score = g.score;
    final color = score == null
        ? muted
        : score == 100
        ? pine
        : const Color(0xff99471f);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  score == null ? t('Retry', 'വീണ്ടും', 'أعد') : '$score%',
                  style: titleStyle.copyWith(color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ArabicPassage(
                    words[i],
                    selectable: false,
                    style: const TextStyle(fontSize: 25, height: 1.8),
                  ),
                ),
              ],
            ),
            if (score == null)
              Text(
                t(
                  'Uncertain sound. Try this phrase again.',
                  'ശബ്ദം വ്യക്തമല്ല. വീണ്ടും ഓതുക.',
                  'الصوت غير واضح. أعد المقطع.',
                ),
              )
            else if (g.agree == 0)
              Text(
                t(
                  'Word not detected. Repeat slowly.',
                  'വാക്ക് കേട്ടില്ല. സാവധാനം ആവർത്തിക്കുക.',
                  'لم نميز الكلمة. أعد ببطء.',
                ),
              )
            else
              for (final change in g.changes.toSet())
                Text(
                  change.$1.isEmpty
                      ? t('Extra sound · ', 'കൂടുതൽ ശബ്ദം · ', 'صوت زائد · ') +
                            sound(change.$2)
                      : change.$2.isEmpty
                      ? t(
                              'Repeat sound · ',
                              'ആവർത്തിക്കുക · ',
                              'كرر الصوت · ',
                            ) +
                            sound(change.$1)
                      : '${t("Expected", "വേണ്ടത്", "المتوقع")}  ${sound(change.$1)}    ${t("Detected", "കേട്ടത്", "المسموع")}  ${sound(change.$2)}',
                  style: TextStyle(fontSize: 17, height: 1.7, color: color),
                ),
            if (score != null)
              for (final rule
                  in g.rules
                      .where((entry) => entry.$2 == false)
                      .map((e) => e.$1)
                      .toSet())
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(feedbackTip(rule)),
                ),
            if (g.rules.isNotEmpty)
              Wrap(
                spacing: 7,
                runSpacing: 5,
                children: [
                  for (final rule in g.rules)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: rule.$2 == null
                            ? const Color(0xffeeeeee)
                            : rule.$2!
                            ? const Color(0xffdaf3e8)
                            : const Color(0xffffebcd),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${rule.$2 == null
                            ? "?"
                            : rule.$2!
                            ? "✓"
                            : "↻"}  ${label(rule.$1)}',
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = report;
    final judged = result?.judged ?? [];
    final parts = (all.length + 7) ~/ 8;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lang != 2)
          Text(
            lang == 1 ? advisoryMl : advisoryEn,
            style: const TextStyle(height: 1.5, fontSize: 15),
          ),
        const Text(
          advisoryAr,
          textDirection: TextDirection.rtl,
          style: TextStyle(height: 1.6, fontSize: 17),
        ),
      ],
    );
    final flowing = continuous && retry == null && result == null;
    final windowStart = live > 2 ? live - 2 : 0;
    final displayed = flowing
        ? all.skip(part * 8 + windowStart).take(9).toList()
        : words;
    MatchBand? bandAt(int i) {
      if (!flowing || (mic && live == i + windowStart)) return null;
      final score = widget.session.scores[(id, part * 8 + windowStart + i)];
      return score == null ? null : matchBand(score);
    }

    final following = widget.reader != null && ready && !details;
    final content = ListView(
      controller: scroll,
      shrinkWrap: following,
      padding: EdgeInsets.fromLTRB(16, 4, 16, following ? 6 : 36),
      children: [
        if (widget.controls != null) widget.controls!,
        if (!following)
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: PatternBanner(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Hafs   ·   ${reference(id)}   ·   ${part + 1} / $parts',
                      style: const TextStyle(
                        color: gold,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      textDirection: TextDirection.rtl,
                      alignment: WrapAlignment.center,
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final (i, word) in displayed.indexed)
                          Container(
                            key: ValueKey('word-$i'),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color:
                                  i == retry ||
                                      (mic &&
                                          live ==
                                              i + (flowing ? windowStart : 0))
                                  ? gold
                                  : result != null &&
                                        result.words[i].score != 100
                                  ? const Color(0xff8a442d)
                                  : bandAt(i)?.fill ?? Colors.transparent,
                            ),
                            child: ArabicPassage(
                              word,
                              selectable: false,
                              style: TextStyle(
                                color:
                                    i == retry ||
                                        (mic &&
                                            live ==
                                                i + (flowing ? windowStart : 0))
                                    ? pine
                                    : bandAt(i)?.text ?? Colors.white,
                                fontSize: 29,
                                height: 1.95,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (retry != null) ...[
                      gap,
                      Text(
                        t(
                          'Repeat the gold word on its own',
                          'സ്വർണ നിറത്തിലുള്ള വാക്ക് മാത്രം ആവർത്തിക്കുക',
                          'كرّر الكلمة الذهبية وحدها',
                        ),
                        style: const TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    if (result != null) ...[
                      gap,
                      Text(
                        '${t("Pronunciation", "ഉച്ചാരണം", "النطق")}  ${result.pronunciation}%   ·   ${t("Tajweed", "തജ്‌വീദ്", "التجويد")}  ${judged.isEmpty ? "—" : "${judged.where((b) => b).length}/${judged.length}"}',
                        style: const TextStyle(
                          color: gold,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        gap,
        if (finished)
          Text(
            t(
              'Final ayah complete',
              'അവസാന ആയത്ത് പൂർത്തിയായി',
              'اكتملت الآية الأخيرة',
            ),
            style: titleStyle,
          ),
        if (!following && !busy && result == null && retry == null)
          Text(
            continuous
                ? continuousHint
                : t(
                    'Listen to the ayah. Recite the displayed phrase only, then pause.',
                    'ആയത്ത് കേട്ട ശേഷം കാണുന്ന ഭാഗം മാത്രം ഓതി നിർത്തുക.',
                    'استمع إلى الآية ثم اتل المقطع المعروض فقط وتوقف.',
                  ),
          ),
        if (busy) ...[
          ValueListenableBuilder<double>(
            valueListenable: widget.session.progress,
            builder: (_, progress, _) => LinearProgressIndicator(
              value: !ready && progress > 0 && progress < 1 ? progress : null,
            ),
          ),
          gap,
          if (mic && continuous) VoiceMeter(lang),
          Text(
            demonstrating
                ? t(
                    'Mic paused · Listen to the word',
                    'വാക്ക് കേൾക്കുക',
                    'استمع للكلمة',
                  )
                : advancing
                ? (retry != null
                      ? t(
                          'Get ready to repeat…',
                          'ആവർത്തിക്കാൻ തയ്യാറാകൂ…',
                          'استعد للتكرار…',
                        )
                      : t(
                          'Matched · moving on…',
                          'ശരി · അടുത്ത ഭാഗം…',
                          'تطابق · ننتقل الآن…',
                        ))
                : mic
                ? continuous && retry == null
                      ? t(
                          'Listening continuously',
                          'തുടർച്ചയായി കേൾക്കുന്നു',
                          'استماع مستمر',
                        )
                      : t(
                          'Listening · 25 s max',
                          'കേൾക്കുന്നു · 25 സെക്കൻഡ്',
                          'أستمع · ٢٥ ثانية',
                        )
                : ready
                ? t('Checking sounds…', 'പരിശോധിക്കുന്നു…', 'جارٍ التحليل…')
                : t(
                    'Preparing offline model…',
                    'മോഡൽ തയ്യാറാക്കുന്നു…',
                    'تجهيز النموذج…',
                  ),
          ),
        ],
        if (error != null)
          Text(error!, style: const TextStyle(color: Color(0xff99471f))),
        if (!ready && !busy)
          FilledButton(
            onPressed: () => prepare(download: missing),
            child: Text(
              missing
                  ? t('Download · 390 MB', 'ഡൗൺലോഡ് · 390 MB', 'تنزيل · 390 MB')
                  : t('Retry', 'വീണ്ടും', 'أعد'),
            ),
          ),
        Wrap(
          spacing: 10,
          alignment: WrapAlignment.center,
          children: [
            if (busy && ready)
              OutlinedButton.icon(
                onPressed: pause,
                icon: const Icon(Icons.pause_circle_outline),
                label: Text(
                  t('Pause', 'താൽക്കാലികമായി നിർത്തുക', 'إيقاف مؤقت'),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: busy ? null : play,
                icon: Icon(playing ? Icons.stop : Icons.headphones),
                label: Text(
                  playing
                      ? t('Stop', 'നിർത്തുക', 'إيقاف')
                      : t('Listen', 'കേൾക്കുക', 'استمع'),
                ),
              ),
            if (!(continuous && mic && retry == null))
              FilledButton.icon(
                onPressed: ready && !playing && (!busy || mic) ? assess : null,
                icon: Icon(mic ? Icons.stop_circle : Icons.mic),
                label: Text(
                  mic
                      ? t('Finish', 'നിർത്തുക', 'إنهاء')
                      : t('Recite', 'ഓതുക', 'اتل'),
                ),
              ),
          ],
        ),
        if (!busy && retry != null)
          TextButton(
            onPressed: playing
                ? null
                : () => setState(() {
                    retry = null;
                    correction = false;
                    live = 0;
                    report = null;
                    error = null;
                  }),
            child: Text(
              t(
                'Retry full phrase',
                'ഭാഗം മുഴുവൻ വീണ്ടും ഓതുക',
                'أعد المقطع كاملًا',
              ),
            ),
          ),
        if (!following) ...[
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: handsFree,
            onChanged: busy
                ? null
                : (v) => setState(() {
                    widget.prefs.setBool('mentor.handsFree', v);
                  }),
            title: Text(
              t(
                'Hands-free practice',
                'ഹാൻഡ്‌സ് ഫ്രീ പരിശീലനം',
                'تدريب تلقائي',
              ),
            ),
            subtitle: Text(
              continuous
                  ? continuousHint
                  : t(
                      'Auto-listen after a match or for the highlighted word.',
                      'ശരിയായാൽ അടുത്ത ഭാഗവും തെറ്റിയാൽ അടയാളപ്പെടുത്തിയ വാക്കും സ്വയം കേൾക്കും.',
                      'يبدأ الاستماع تلقائيًا للمقطع التالي أو للكلمة المميزة.',
                    ),
            ),
          ),
          if (handsFree)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: continuous,
              onChanged: busy || retry != null
                  ? null
                  : (v) => setState(() {
                      widget.prefs.setBool('mentor.continuous', v);
                      live = 0;
                    }),
              title: Text(
                t(
                  'Continuous listening',
                  'തുടർച്ചയായി കേൾക്കുക',
                  'استماع مستمر',
                ),
              ),
              subtitle: Text(
                t(
                  'Color words as you recite across ayahs.',
                  'ഓതുമ്പോൾ വാക്കുകൾക്ക് നിറം നൽകുന്നു.',
                  'تلوين الكلمات أثناء التلاوة بين الآيات.',
                ),
              ),
            ),
          if (continuous)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: guided,
              onChanged: busy || retry != null
                  ? null
                  : (v) => setState(() {
                      widget.prefs.setBool('mentor.guidedCorrections', v);
                    }),
              title: Text(
                t(
                  'Pause for spoken corrections',
                  'തിരുത്താൻ നിർത്തുക',
                  'توقف للتصحيح الصوتي',
                ),
              ),
              subtitle: Text(
                t(
                  'Recitation check only · Repeat words below 30%.',
                  'പരിശീലനത്തിൽ മാത്രം · 30% ൽ താഴെയുള്ള വാക്കുകൾ വീണ്ടും ഓതുക.',
                  'في مراجعة التلاوة فقط · كرّر الكلمات دون ٣٠٪.',
                ),
              ),
            ),
          if (parts > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final step in [-1, 1])
                  TextButton(
                    onPressed:
                        busy ||
                            playing ||
                            part + step < 0 ||
                            part + step >= parts
                        ? null
                        : () => setState(() {
                            part += step;
                            live = 0;
                            retry = null;
                            correction = false;
                            finished = false;
                            widget.onOffset?.call(part * 8);
                            report = null;
                            error = null;
                          }),
                    child: Text(
                      step < 0
                          ? t('Previous', 'മുമ്പ്', 'السابق')
                          : t('Next', 'അടുത്തത്', 'التالي'),
                    ),
                  ),
              ],
            ),
          gap,
          if (result != null) ...[
            Text(
              t(
                'Sound match and rule matches · ↻ review · ? uncertain. Only detectable patterns are assessed.',
                'ശബ്ദ, നിയമ പൊരുത്തം · ↻ ആവർത്തിക്കുക · ? ഉറപ്പില്ല. തിരിച്ചറിയാവുന്ന രീതികൾ മാത്രം.',
                'تطابق الأصوات والأحكام · ↻ راجع · ؟ غير مؤكد. تُفحص الأنماط القابلة للرصد فقط.',
              ),
            ),
            gap,
            for (final (i, g) in result.words.indexed) feedback(i, g),
          ],
          if (widget.onAsk != null)
            TextButton.icon(
              onPressed: busy || playing ? null : widget.onAsk,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                t('Ask about ayah', 'ആയത്ത് ചോദിക്കുക', 'اسأل عن الآية'),
              ),
            ),
          Text('Quran Muaalem · AI', style: titleStyle),
          gap,
          info,
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    final text = (await Future.wait(
                      [
                        'muaalem-NOTICE',
                        'muaalem-LICENSE',
                        'transcript-LICENSE',
                      ].map((n) => rootBundle.loadString('assets/$n.txt')),
                    )).join('\n');
                    if (context.mounted) {
                      showDialog(
                        context: context,
                        builder: (c) => AlertDialog(
                          content: SingleChildScrollView(
                            child: SelectableText(text),
                          ),
                        ),
                      );
                    }
                  },
            child: const Text('Ebabil ONNX · QML 1.0 · Notices'),
          ),
        ],
      ],
    );
    if (widget.controls != null) return content;
    return Directionality(
      textDirection: lang == 2 ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            following && continuous
                ? reference(id)
                : following
                ? '${reference(id)}  ·  ${part + 1}/$parts'
                : coachTitle(lang),
            style: titleStyle,
          ),
          actions: [
            if (widget.reader != null && ready)
              IconButton(
                tooltip: following
                    ? coachTitle(lang)
                    : t('Reader', 'വായന', 'القراءة'),
                icon: Icon(following ? Icons.tune : Icons.menu_book_rounded),
                onPressed: busy
                    ? null
                    : () => setState(() => details = !details),
              ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: busy
                  ? null
                  : () => showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Quran Muaalem'),
                        content: SingleChildScrollView(child: info),
                      ),
                    ),
            ),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: !following
                  ? content
                  : LayoutBuilder(
                      builder: (context, box) => Column(
                        children: [
                          Expanded(
                            child: widget.reader!(
                              current,
                              part * 8 + (retry ?? live),
                              retry != null,
                              continuous,
                            ),
                          ),
                          const Divider(height: 1),
                          if (retry != null ||
                              (!busy && result == null && error == null))
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              child: Text(
                                retry != null
                                    ? t(
                                        'Repeat the gold word on its own',
                                        'സ്വർണ നിറത്തിലുള്ള വാക്ക് മാത്രം ആവർത്തിക്കുക',
                                        'كرّر الكلمة الذهبية وحدها',
                                      )
                                    : continuous
                                    ? continuousHint
                                    : t(
                                        'Recite the shaded words, then pause.',
                                        'നിറമുള്ള വാക്കുകൾ ഓതി നിർത്തുക.',
                                        'اتل الكلمات المظللة ثم توقف.',
                                      ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: pine,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: box.maxHeight * .42,
                            ),
                            child: content,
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

class WordPrompt {
  AudioPlayer? example;
  void stop() => example?.stop();
  void dispose() => example?.dispose();
  Future<bool> pronounce(
    Recitations files,
    int current,
    int liveWord,
    String word,
    bool Function() active,
  ) async {
    // Timings apply only to the corresponding EveryAyah recording.
    final opening =
        ayah(current) == 1 &&
        surah(current) != 1 &&
        surah(current) != 9 &&
        liveWord < 4;
    final source = opening ? 1 : current;
    if (files.has(0, source)) {
      try {
        final spans = (await _clipTimes)[source - 1][liveWord] as List?;
        if (!active()) return false;
        if (spans != null) {
          final audio = example ??= AudioPlayer();
          await audio
              .setAudioSource(
                ClippingAudioSource(
                  child: AudioSource.uri(files.source(0, source)),
                  start: Duration(milliseconds: spans.first),
                  end: Duration(milliseconds: spans.last),
                ),
              )
              .timeout(const Duration(seconds: 4));
          if (!active()) return false;
          await audio.play().timeout(const Duration(seconds: 15));
          return active() && audio.processingState == ProcessingState.completed;
        }
      } catch (_) {
        await example?.stop();
      }
    }
    if (!active()) return false;
    try {
      final text = word.replaceAll('ٱ', 'ا').replaceAll(RegExp('[ۖ-ۤۧ-ۭ]'), '');
      return await speech
              .invokeMethod<bool>('sayWord', {'lang': 'ar', 'text': text})
              .timeout(const Duration(seconds: 10)) ??
          false;
    } catch (_) {
      if (active()) await speech.invokeMethod('stop');
      return false;
    }
  }
}

Future<List> _timings() async {
  final data = await rootBundle.load('assets/alafasy_clips.gz');
  return jsonDecode(utf8.decode(gzip.decode(Uint8List.sublistView(data))))
      as List;
}

final _clipTimes = _timings();

// Sample just the native peak, independently of much slower model inference.
class VoiceMeter extends StatefulWidget {
  final int lang;
  const VoiceMeter(this.lang, {super.key});
  @override
  State<VoiceMeter> createState() => VoiceMeterState();
}

class VoiceMeterState extends State<VoiceMeter> {
  final bars = List<double>.filled(24, 0);
  late final Timer timer;
  int quiet = 13;
  int level = -1;
  bool pending = false;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 95), (_) => sample());
  }

  Future<void> sample() async {
    if (pending) return;
    pending = true;
    try {
      final value = await speech.invokeMethod<int>('micLevel') ?? -1;
      if (!mounted) return;
      quiet = value > 450 ? 0 : quiet + 1;
      if (value == level && bars.every((v) => v == 0) && quiet != 13) return;
      setState(() {
        level = value;
        for (int i = 0; i < bars.length - 1; i++) {
          bars[i] = bars[i + 1];
        }
        bars.last = value < 100 ? 0 : (math.sqrt(value / 9000)).clamp(0.0, 1.0);
      });
    } catch (_) {
      if (mounted && level != -1) setState(() => level = -1);
    } finally {
      pending = false;
    }
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String en, String ml, String ar) => [en, ml, ar][widget.lang];
    final message = level < 0
        ? t(
            'Waiting for microphone',
            'മൈക്കിനായി കാത്തിരിക്കുന്നു',
            'بانتظار الميكروفون',
          )
        : quiet >= 13
        ? t(
            'Mic on · Waiting for speech',
            'മൈക്ക് ഓണാണ് · ഓതുക',
            'الميكروفون يعمل · بانتظار التلاوة',
          )
        : t(
            'Mic on · Hearing you',
            'മൈക്ക് ഓണാണ് · കേൾക്കുന്നു',
            'الميكروفون يعمل · أسمعك',
          );
    const color = pine;
    return Row(
      children: [
        SizedBox(
          width: 104,
          height: 32,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final v in bars)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  height: 4 + v * 25,
                  width: 3,
                  decoration: BoxDecoration(
                    color: v > .04 ? color : color.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
