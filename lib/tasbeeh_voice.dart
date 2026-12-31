import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'practice.dart';
import 'tasbeeh.dart';
import 'tasbeeh_audio.dart';
import 'tasbeeh_keywords.dart';
import 'tasbeeh_live.dart';
import 'tasbeeh_pattern.dart';
import 'tasbeeh_phrases.dart';
import 'voice.dart';

/// Match selected recitations, allowing spacing and pronunciation differences.
/// The microphone supplies disjoint, final segments, never interim hypotheses.
class DhikrMatcher {
  static final _known = {for (final d in Dhikr.values) d: speechKey(d.arabic)};
  static final _longestFirst = _known.values.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  // Short Arabic utterances sometimes come back in Latin script.
  static final _aliases = {
    RegExp(r'\bs[uo]bha+n[a]?\s*al+ah\b', caseSensitive: false): 'سبحان الله',
    RegExp(r'\balhamd[ui]\s*lil+ah\b', caseSensitive: false): 'الحمد لله',
    RegExp(r'\ballah[uo]?\s*akba+r\b', caseSensitive: false): 'الله أكبر',
  };

  static String? _custom(String text) {
    final key = speechKey(text);
    if (key.isNotEmpty) return key;
    for (final d in Dhikr.values) {
      if (d.latin.toLowerCase() == text.toLowerCase()) return _known[d];
    }
    return null;
  }

  static bool supports(Tasbeeh c) =>
      c.selected == Tasbeeh.free ||
      c.phrase != null ||
      _custom(c.custom[c.selected] ?? '') != null;

  List<String> _prefix = [];
  int _lastPart = -1;
  RepetitionPattern? _last;
  Dhikr? _listeningFor;
  bool _confirmed = false;
  int _pending = 0, _recent = 0;
  int get pending => _pending;

  static final _parts = {
    for (final d in Dhikr.values)
      if (!TasbeehLiveModel.words.contains(d.name))
        d: d.arabic.split(' ').map(speechKey).toList(),
  };

  static String _phonetic(String word) => word
      .replaceAll('ح', 'ه')
      .replaceAll('ق', 'ك')
      .replaceAll('ص', 'س')
      .replaceAll('ظ', 'ز')
      .replaceAll('ذ', 'ز')
      .replaceAll('ة', 'ه');

  static bool _similar(String heard, String word) {
    if (heard == word || heard == 'و$word' || word == 'و$heard') return true;
    if (word == 'صل' && heard == 'صلي') return true;
    if ((heard.length - word.length).abs() > 1 || word.length < 3) return false;
    final a = _phonetic(heard), b = _phonetic(word);
    if (a == b) return true;
    if (word.length < 4 || heard.length < 3) return false;
    int i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    if (i == a.length || i == b.length) return true;
    return a.substring(i + (a.length >= b.length ? 1 : 0)) ==
        b.substring(i + (b.length >= a.length ? 1 : 0));
  }

  // Follow words in order. A restart can start a second recitation, while
  // the remaining words of a partial match cannot increment it a second time.
  int? _approximate(Dhikr phrase, List<String> words, int start) {
    final parts = _parts[phrase]!;
    int first = -1, last = -1, hits = 0, end = start;
    bool distinctive = false;
    for (int i = start; i < words.length && i - start < parts.length * 2; i++) {
      final word = words[i];
      int index = parts.indexOf(word, last + 1);
      if (index < 0) {
        index = parts.indexWhere((p) => _similar(word, p), last + 1);
      }
      if (index < 0) {
        if (i == start) return null;
        if (_similar(word, parts.first) || i - end >= 2) break;
        continue;
      }
      if (first < 0) first = index;
      last = index;
      hits++;
      end = i + 1;
      if (parts[index].length >= 3 &&
          !const {
            'الله',
            'والله',
            'الا',
            'اله',
            'لله',
          }.contains(parts[index])) {
        distinctive = true;
      }
      if (last == parts.length - 1) break;
    }
    if (_lastPart >= 0 && first >= _lastPart) return null;
    if (hits < 2 || hits * 5 < parts.length * 2) {
      // A breath can split even an imperfect opening into another clip.
      // Carry a bounded, ordered fragment only until the next transcription.
      if (_prefix.isEmpty &&
          _lastPart < 0 &&
          end == words.length &&
          last < parts.length - 1 &&
          (distinctive || first == 0) &&
          end - start < parts.length) {
        _prefix = words.sublist(start, end);
      }
      return null;
    }
    final segment = words.sublist(start, end).join();
    if (_known.containsValue(segment) && segment != _known[phrase]) return null;
    if (!distinctive && !(phrase == Dhikr.tahlil && hits >= 3)) return null;
    _lastPart = last == parts.length - 1 ? -1 : last;
    return end;
  }

  // Only compare a complete short dhikr. Don't turn a prefix, a different
  // known phrase or an extra word into the selected one.
  static bool _near(String heard, String target) {
    if (heard == target ||
        _known.containsValue(heard) ||
        (heard.length - target.length).abs() > 1) {
      return false;
    }
    int i = 0;
    while (i < heard.length && i < target.length && heard[i] == target[i]) {
      i++;
    }
    if (i == heard.length || i == target.length) return false;
    if (heard.length == target.length) {
      return heard.substring(i + 1) == target.substring(i + 1);
    }
    final longer = heard.length > target.length ? heard : target;
    final shorter = heard.length > target.length ? target : heard;
    return 'اويهل'.contains(longer[i]) &&
        longer.substring(i + 1) == shorter.substring(i);
  }

  // Only an identified or explicitly confirmed run can bridge a bad ASR
  // result. A pause, a different dhikr or a different sound breaks the run.
  void review(bool accept) {
    _lastPart = -1;
    _confirmed = accept && _last != null;
    if (!accept) _last = null;
    _pending = _recent = 0;
  }

  /// Resolve the target again after every count. A single segment can finish
  /// a guided step and contain the beginning of the next one.
  int accept(
    Tasbeeh c,
    String text, {
    required void Function() count,
    required int maxMatches,
    bool continuation = true,
    RepetitionPattern? pattern,
    Dhikr? keyword,
  }) {
    // A verified keyword replaces transcription for this exact sample
    // range. A second recognizer must never count the same audio again.
    if (keyword != null) {
      _prefix = [];
      if (c.selected != Tasbeeh.free && c.phrase != keyword) {
        review(false);
        return 0;
      }
      text = keyword.arabic;
    }
    for (final alias in _aliases.entries) {
      text = text.replaceAll(alias.key, alias.value);
    }

    text = text
        .replaceAll('ﷲ', 'الله')
        .replaceAll('الحمد الله', 'الحمد لله')
        .replaceAll('الحمد للله', 'الحمد لله');
    final phrase = c.phrase;
    var heard = speechKey(text);
    if (keyword == null &&
        TasbeehLiveModel.words.contains(phrase?.name) &&
        _near(heard, _known[phrase]!)) {
      text = phrase!.arabic;
      heard = _known[phrase]!;
      _prefix = [];
    }
    final target = c.selected == Tasbeeh.free
        ? _longestFirst.where(heard.contains).firstOrNull
        : _known[phrase] ?? _custom(c.custom[c.selected] ?? '');
    if (_listeningFor != phrase) {
      review(false);
      _prefix = [];
      _listeningFor = phrase;
    }
    if (!continuation || keyword != null) _lastPart = -1;
    // Whisper may collapse a repeated phrase or loop on it. When a
    // consistent acoustic pattern and the selected dhikr agree, count
    // the aligned, non-overlapping utterances.
    if (pattern != null &&
        target != null &&
        (keyword != null || pattern.score >= .63) &&
        target.length >= 6) {
      final mixed = _known.entries.any(
        (entry) =>
            entry.key != phrase &&
            !target.contains(entry.value) &&
            heard.contains(entry.value),
      );
      if (!mixed) {
        final same = continuation && _last != null && pattern.follows(_last!);
        final identified =
            keyword != null || heard.contains(target) || (same && _confirmed);
        _last = pattern;
        _confirmed = identified;
        _prefix = [];
        if (!same) _recent = 0;
        if (!identified) {
          _recent += pattern.count;
          _pending += pattern.count;
          return 0;
        }
        final total = pattern.count + _recent;
        _pending -= _recent;
        _recent = 0;
        int matches = 0;
        while (matches < total && !c.finished && c.phrase == phrase) {
          count();
          matches++;
        }
        if (c.finished || c.phrase != phrase) review(false);
        return matches;
      }
    }
    _last = null;
    _confirmed = false;
    _recent = 0;
    // Unrecognized personal phrases have no built-in pronunciation model.
    if (pattern == null &&
        phrase == null &&
        c.selected != Tasbeeh.free &&
        target != null &&
        target.length >= 6 &&
        heard.length == target.length &&
        !_known.containsValue(heard) &&
        (!continuation || _prefix.isEmpty)) {
      int differences = 0;
      for (int i = 0; i < target.length && differences < 2; i++) {
        if (heard[i] != target[i]) differences++;
      }
      if (differences == 1) {
        _pending++;
        _prefix = [];
        return 0;
      }
    }
    final words = [
      if (continuation) ..._prefix,
      ...text
          .split(RegExp(r'[\s،؛,.!؟?…:]+'))
          .map(speechKey)
          .where((word) => word.isNotEmpty),
    ];
    _prefix = [];
    int matches = 0;
    for (var start = 0; start < words.length && !c.finished;) {
      final target = _known[c.phrase] ?? _custom(c.custom[c.selected] ?? '');
      if (target == null && c.selected != Tasbeeh.free) break;
      final options = target == null ? _longestFirst : [target];
      var candidate = '';
      bool incomplete = false;
      int? end;
      for (int i = start; i < words.length; i++) {
        candidate += words[i];
        final bare = candidate.startsWith('و') && candidate.length > 1
            ? candidate.substring(1)
            : candidate;
        if (options.contains(candidate) || options.contains(bare)) end = i + 1;
        // ASR can join the end of one recitation to the next without
        // inserting a space. Split only at another valid phrase onset.
        if (end == null) {
          final split = options
              .where(
                (option) =>
                    bare.startsWith(option) && bare.length > option.length,
              )
              .firstOrNull;
          if (split != null) {
            final tail = bare.substring(split.length);
            if (tail.length >= 2 &&
                _longestFirst.any(
                  (next) => next.startsWith(tail) || tail.startsWith(next),
                )) {
              words.insert(i + 1, tail);
              end = i + 1;
              break;
            }
          }
        }
        final partial = options.any(
          (option) =>
              option.length > bare.length &&
              (option.startsWith(candidate) || option.startsWith(bare)),
        );
        if (!partial) break;
        if (i == words.length - 1 && end == null) {
          incomplete = true;
        }
      }
      if (end != null) {
        _lastPart = -1;
      } else if (_parts.containsKey(c.phrase)) {
        end = _approximate(c.phrase!, words, start);
      }
      if (end == null && (incomplete || _prefix.isNotEmpty)) {
        if (_prefix.isEmpty) _prefix = words.sublist(start);
        break;
      }
      if (end != null) {
        if (matches < maxMatches) {
          count();
          matches++;
        }
        start = end;
      } else {
        start++;
      }
    }
    if (c.finished || c.phrase != phrase) review(false);
    return matches;
  }
}

enum VoiceStatus {
  preparing,
  permission,
  listening,
  decoding,
  missed,
  finishing,
}

enum VoiceFailure { model, permission, microphone }

/// Runs fast, phrase-specific matching first. A clip is sent to Whisper
/// only if it needs general recognition (including long and custom dhikr).
class TasbeehRecognizer {
  TasbeehRecognizer(this.path, this.keywords);
  final String path;
  final TasbeehKeywords? keywords;
  ({String word, int end, RepetitionPattern pattern})? _previous;
  ({String word, Float32List features})? _example;
  static TasbeehKeywords? _loaded;
  static TasbeehLiveModel? _live;
  static TasbeehPhrases? _phrases;

  static Future<PhraseSpotter?> phrases() async {
    try {
      final model = _phrases ??= TasbeehPhrases.fromBytes(
        await rootBundle.load('assets/tasbeeh-phrases.bin'),
      );
      return PhraseSpotter(model);
    } catch (_) {
      return null;
    }
  }

  static Future<TasbeehSpotter?> spotter() async {
    try {
      final model = _live ??= TasbeehLiveModel.fromBytes(
        await rootBundle.load('assets/tasbeeh-live.bin'),
      );
      return TasbeehSpotter(model);
    } catch (_) {
      // Existing clip-based recognition still works without the small model.
      return null;
    }
  }

  static Future<TasbeehKeywords?> _loadKeywords() async {
    try {
      return TasbeehKeywords.fromBytes(
        await rootBundle.load('assets/tasbeeh-keywords.bin'),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<TasbeehRecognizer> load(String path) async =>
      TasbeehRecognizer(path, _loaded ??= await _loadKeywords());

  // Retain only a normalized example of a complete, independently verified
  // utterance in this session. Repeated pronunciation differences should
  // not cause a round trip through the general speech model every time.
  void remember(Dhikr? word, TasbeehClip clip) {
    if (word == null ||
        !TasbeehLiveModel.words.contains(word.name) ||
        clip.pattern != null ||
        clip.end - clip.start < 450) {
      return;
    }
    final features = TasbeehKeywords.features(clip);
    if (features != null) _example = (word: word.name, features: features);
  }

  Future<({Dhikr? keyword, String text, RepetitionPattern? pattern})> recognize(
    Tasbeeh counter,
    TasbeehClip clip,
  ) async {
    final prior = _previous;
    _previous = null;
    final model = keywords;
    final selected = counter.phrase?.name;
    if (model != null &&
        (counter.selected == Tasbeeh.free ||
            TasbeehKeywords.names.contains(selected))) {
      final example = _example;
      final direct = model.identify(
        clip,
        selected: selected,
        example: example?.word == selected ? example?.features : null,
      );
      final cycles = direct == null ? model.resolveCycles(clip) : null;
      final name = direct ?? cycles?.word;
      final pattern = cycles?.pattern ?? clip.pattern;
      if (name != null) {
        if (pattern != null &&
            (selected == name || counter.selected == Tasbeeh.free)) {
          _previous = (word: name, end: clip.end, pattern: pattern);
        }
        return (keyword: Dhikr.values.byName(name), text: '', pattern: pattern);
      }
      if (prior != null &&
          (selected == prior.word || counter.selected == Tasbeeh.free) &&
          clip.start >= prior.end &&
          clip.start - prior.end < 350) {
        final recovered = model.continuation(clip, prior.word, prior.pattern);
        if (recovered != null) {
          _previous = (word: prior.word, end: clip.end, pattern: prior.pattern);
          return (
            keyword: Dhikr.values.byName(prior.word),
            text: '',
            pattern: recovered,
          );
        }
      }
    }
    final text = await speech
        .invokeMethod<String>('transcribeTasbeeh', {
          'path': path,
          'pcm': clip.pcm,
        })
        .timeout(const Duration(seconds: 30));
    return (keyword: null, text: text ?? '', pattern: clip.pattern);
  }
}

/// One opt-in listening session. Audio and transcripts live only in memory.
/// There is one decode in flight and a bounded FIFO of disjoint, unprocessed clips.
class TasbeehVoice {
  TasbeehVoice(
    this.counter, {
    required this.onCounts,
    required this.onFinished,
    required this.onStatus,
    required this.onFailure,
    required this.onLevel,
    this.audioSource,
  });

  final Tasbeeh counter;
  final void Function(bool boundary) onCounts;
  final void Function() onFinished;
  final void Function(VoiceStatus) onStatus;
  final void Function(VoiceFailure) onFailure;
  final void Function(double) onLevel;

  /// Optionally replay 16 kHz mono PCM through the same counting pipeline.
  /// A replay never opens the microphone.
  final Stream<Uint8List>? audioSource;
  static const microphone = EventChannel('prime/tasbeehMic');
  final _audio = TasbeehAudio();
  final _matcher = DhikrMatcher();
  TasbeehSpotter? _spotter;
  PhraseSpotter? _phrases;
  int _elapsed = 0;
  final _hits = <({String word, int center})>[];
  int get pending => _matcher.pending;

  final _pending = Queue<TasbeehClip>();
  int? _decodingEnd;
  StreamSubscription<dynamic>? _stream;
  bool _closed = false, _decoding = false, _ready = false;
  int _lastEnd = 0, _pendingBytes = 0;
  bool _finishing = false;
  late final TasbeehRecognizer _recognizer;
  VoiceStatus status = VoiceStatus.preparing;

  void _status(VoiceStatus value) {
    if (_closed || status == value) return;
    status = value;
    onStatus(value);
  }

  Future<void> start(Future<String?> Function() model) async {
    try {
      final path = await model();
      if (_closed) return;
      if (path == null) return _fail(VoiceFailure.model);
      _recognizer = await TasbeehRecognizer.load(path);
      if (_closed) return;
      if (counter.selected == Tasbeeh.free ||
          TasbeehLiveModel.words.contains(counter.phrase?.name)) {
        _spotter = await TasbeehRecognizer.spotter();
        if (_closed) return;
      }
      if (counter.phrase != null) {
        _phrases = await TasbeehRecognizer.phrases();
        if (_closed) return;
      }
      if (audioSource == null) {
        _status(VoiceStatus.permission);
        final allowed = await speech.invokeMethod<bool>('permission');
        if (_closed) return;
        if (allowed != true) return _fail(VoiceFailure.permission);
      }
      _stream = (audioSource ?? microphone.receiveBroadcastStream())
          .timeout(const Duration(seconds: 6))
          .listen(
            _frame,
            onError: (Object _) => _fail(VoiceFailure.microphone),
            onDone: audioSource == null
                ? () => _fail(VoiceFailure.microphone)
                : finish,
          );
    } catch (_) {
      _fail(
        status == VoiceStatus.preparing
            ? VoiceFailure.model
            : VoiceFailure.microphone,
      );
    }
  }

  bool get _long {
    if (TasbeehLiveModel.words.contains(counter.phrase?.name)) return false;
    if (_phrases?.model.supports(counter.phrase?.name) ?? false) return true;
    final phrase =
        counter.phrase?.arabic ?? counter.custom[counter.selected] ?? '';
    return phrase.split(' ').length >= 5;
  }

  void _frame(dynamic data) {
    if (_closed || _finishing) return;
    if (data is! Uint8List || data.isEmpty || data.length.isOdd) {
      return _fail(VoiceFailure.microphone);
    }
    if (!_ready) {
      _ready = true;
      _status(VoiceStatus.listening);
    }
    for (final clip in _audio.add(
      data,
      long: _long,
      // The same breath can fall between words even without punctuation.
      // Keep the fallback from crediting an opening and its ending twice.
      allowPauses:
          _long && counter.phrase != null && counter.phrase != Dhikr.istighfar,
      onFrame: _spotter == null && _phrases == null ? null : _listen,
    )) {
      if (_closed) return;
      _enqueue(clip);
      if (_closed) return;
    }
    if (!_closed) onLevel(_audio.level);
  }

  void _listen(Int16List samples, double rms) {
    if (_closed || counter.finished) return;
    _elapsed += 25;
    final word = counter.phrase?.name;
    final phrases = _phrases;
    final short = word == null || TasbeehLiveModel.words.contains(word);
    final hit = short
        ? _spotter?.observe(samples, rms, word, gate: _audio.speechGate)
        : null;
    if (word != null && phrases != null && phrases.model.supports(word)) {
      final age = phrases.observe(samples, rms, word, gate: _audio.speechGate);
      if (hit != null && word == hit.word) {
        phrases.consume();
        _hits.add(hit);
        _increment(1);
        return;
      }
      if (age != null) {
        if (short) _spotter?.consumeThrough(_elapsed);
        _claim(_elapsed - phrases.onsetAge);
        _hits.add((word: word, center: _elapsed - age));
        _increment(1);
      }
      return;
    }
    if (hit == null ||
        (counter.selected != Tasbeeh.free &&
            counter.phrase?.name != hit.word)) {
      return;
    }
    _hits.add(hit);
    _increment(1);
  }

  // A soft consonant or a pause can split a live phrase into two clips.
  // Any earlier transcription covering that same speech must be retired,
  // even if its result arrives after Stop has drained the live hits.
  void _claim(int start) {
    if ((_decodingEnd ?? -1) > start + 125) _decodingEnd = null;
    while (_pending.isNotEmpty && _pending.last.end > start + 125) {
      _pendingBytes -= _pending.removeLast().pcm.length;
    }
  }

  void _increment(int times) {
    final wasBelow = counter.dailyProgress < counter.dailyGoal;
    final phrase = counter.phrase;
    bool boundary = false;
    for (
      int i = 0;
      i < times && counter.phrase == phrase && !counter.finished;
      i++
    ) {
      if (counter.increment()) boundary = true;
    }
    if (!_finishing) _status(VoiceStatus.listening);
    onCounts(
      boundary || wasBelow && counter.dailyProgress >= counter.dailyGoal,
    );
  }

  void _enqueue(TasbeehClip clip) {
    final phrase = counter.phrase;
    final confirmed =
        phrase != null &&
        clip.pattern == null &&
        (_spotter?.confirmsEnd(phrase.name, clip.start, clip.end) ?? false);
    _spotter?.consumeThrough(clip.end);
    // Fast hits update the UI immediately, even if an older clip is still
    // decoding. Retire them at the same disjoint boundary used by the
    // fallback. A verified pattern can supply only the missing repetitions.
    final hits = _hits.where((h) => h.center <= clip.end).toList();
    _hits.removeWhere((h) => h.center <= clip.end);
    if (hits.isNotEmpty) {
      final pattern = clip.pattern;
      final word = hits.first.word;
      if (!TasbeehLiveModel.words.contains(word)) return;
      if (hits.length == 1 && pattern == null && clip.end - clip.start < 1750) {
        _recognizer.remember(Dhikr.values.byName(word), clip);
      }
      if (pattern != null &&
          pattern.count > hits.length &&
          hits.every((h) => h.word == word) &&
          (counter.selected == Tasbeeh.free || counter.phrase?.name == word) &&
          (_recognizer.keywords?.identify(clip) == word ||
              (pattern.score >= .67 &&
                  pattern.count == hits.length + 1 &&
                  pattern.cycle.length >= 18 * 16))) {
        _increment(pattern.count - hits.length);
      }
      return;
    }
    if (phrase != null &&
        (_finishing || _elapsed - clip.end >= 350) &&
        (_phrases?.confirmsEnd(
              phrase.name,
              _elapsed - clip.end,
              clip.end - clip.start,
            ) ??
            false)) {
      _increment(1);
      return;
    }
    if (confirmed &&
        _recognizer.keywords?.identify(
              clip,
              selected: phrase.name,
              endingMatch: true,
            ) ==
            phrase.name) {
      _increment(1);
      return;
    }
    // Keep inferred boundaries intact while the previous clip is decoding.
    if (_pendingBytes + clip.pcm.length > 45 * 32000) {
      _fail(VoiceFailure.microphone);
      return;
    }
    _pending.add(clip);
    _pendingBytes += clip.pcm.length;
    if (!_decoding) unawaited(_decode());
  }

  Future<void> _decode() async {
    _decoding = true;
    if (!_finishing) _status(VoiceStatus.decoding);
    try {
      while (!_closed && _pending.isNotEmpty) {
        final clip = _pending.removeFirst();
        _pendingBytes -= clip.pcm.length;
        final target = counter.phrase;
        _decodingEnd = clip.end;
        final result = await _recognizer.recognize(counter, clip).onError((
          Object error,
          StackTrace stack,
        ) {
          if (_decodingEnd != null) Error.throwWithStackTrace(error, stack);
          return (keyword: null, text: '', pattern: null);
        });
        if (_closed) return;
        final claimed = _decodingEnd == null;
        _decodingEnd = null;
        if (claimed || counter.phrase != target) continue;
        bool boundary = false;
        final wasBelow = counter.dailyProgress < counter.dailyGoal;
        final matched = _matcher.accept(
          counter,
          result.text,
          keyword: result.keyword,
          count: () {
            if (counter.increment()) boundary = true;
          },
          maxMatches: clip.maxMatches,
          continuation: clip.start - _lastEnd < 2500,
          pattern: result.pattern,
        );
        _lastEnd = clip.end;
        if (matched == 1 &&
            result.keyword == null &&
            target != null &&
            speechKey(result.text) == speechKey(target.arabic)) {
          _recognizer.remember(target, clip);
        }
        if (matched > 0) {
          onCounts(
            boundary || wasBelow && counter.dailyProgress >= counter.dailyGoal,
          );
        }
        if (_pending.isEmpty && !_finishing) {
          _status(matched == 0 ? VoiceStatus.missed : VoiceStatus.listening);
        }
      }
    } catch (_) {
      _fail(VoiceFailure.model);
    } finally {
      _decoding = false;
      if (_finishing && !_closed) onFinished();
    }
  }

  /// Explicit Stop drains speech already captured. Manual mode, navigation
  /// and backgrounding call stop() instead, discarding any late results.
  void finish() {
    if (_closed || _finishing) return;
    if (!_ready) {
      onFinished();
      return;
    }
    _finishing = true;
    unawaited(_stream?.cancel());
    _stream = null;
    onLevel(0);
    _status(VoiceStatus.finishing);
    final clip = _audio.finish(long: _long);
    if (clip != null) _enqueue(clip);
    if (!_decoding && !_closed) onFinished();
  }

  void _fail(VoiceFailure reason) {
    if (_closed) return;
    stop();
    onFailure(reason);
  }

  void stop() {
    _closed = true;
    _spotter = null;
    _phrases = null;
    _hits.clear();
    _pending.clear();
    unawaited(_stream?.cancel());
    _stream = null;
  }
}
