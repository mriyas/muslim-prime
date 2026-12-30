import 'dart:async';
import 'dart:collection';

import 'package:flutter/services.dart';

import 'practice.dart';
import 'tasbeeh.dart';
import 'tasbeeh_audio.dart';
import 'tasbeeh_keywords.dart';
import 'tasbeeh_pattern.dart';
import 'voice.dart';

/// Match complete recitations, allowing spacing and diacritic differences.
/// The microphone supplies disjoint, final segments, never interim hypotheses.
class DhikrMatcher {
  static final _known = {for (final d in Dhikr.values) d: speechKey(d.arabic)};
  static final _longestFirst = _known.values.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  // Short Arabic utterances sometimes come back in Latin script.
  static final _aliases = {
    RegExp(r'\bsubhan\s*allah\b', caseSensitive: false): 'سبحان الله',
    RegExp(r'\balhamdu\s*lillah\b', caseSensitive: false): 'الحمد لله',
    RegExp(r'\ballahu?\s*akbar\b', caseSensitive: false): 'الله أكبر',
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
  RepetitionPattern? _last;
  Dhikr? _listeningFor;
  bool _confirmed = false;
  int _pending = 0, _recent = 0;
  int get pending => _pending;

  // Only an identified or explicitly confirmed run can bridge a bad ASR
  // result. A pause, a different dhikr or a different sound breaks the run.
  void review(bool accept) {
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
    final heard = speechKey(text);
    final target = c.selected == Tasbeeh.free
        ? _longestFirst.where(heard.contains).firstOrNull
        : _known[phrase] ?? _custom(c.custom[c.selected] ?? '');
    if (_listeningFor != phrase) {
      review(false);
      _listeningFor = phrase;
    }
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
    // A final isolated repetition can be too short for acoustic alignment.
    // Offer a one-letter near match for review, never add it automatically.
    if (pattern == null &&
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
          _prefix = words.sublist(start);
          if (c.finished || c.phrase != phrase) review(false);
          return matches;
        }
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
  static TasbeehKeywords? _loaded;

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
      final direct = model.identify(clip);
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
  });

  final Tasbeeh counter;
  final void Function(bool boundary) onCounts;
  final void Function() onFinished;
  final void Function(VoiceStatus) onStatus;
  final void Function(VoiceFailure) onFailure;
  final void Function(double) onLevel;
  static const microphone = EventChannel('prime/tasbeehMic');
  final _audio = TasbeehAudio();
  final _matcher = DhikrMatcher();
  int get pending => _matcher.pending;

  final _pending = Queue<TasbeehClip>();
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
      _status(VoiceStatus.permission);
      final allowed = await speech.invokeMethod<bool>('permission');
      if (_closed) return;
      if (allowed != true) return _fail(VoiceFailure.permission);
      _stream = microphone
          .receiveBroadcastStream()
          .timeout(const Duration(seconds: 6))
          .listen(
            _frame,
            onError: (Object _) => _fail(VoiceFailure.microphone),
            onDone: () => _fail(VoiceFailure.microphone),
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
    for (final clip in _audio.add(data, long: _long)) {
      _enqueue(clip);
      if (_closed) return;
    }
    onLevel(_audio.level);
  }

  void _enqueue(TasbeehClip clip) {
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
        final result = await _recognizer.recognize(counter, clip);
        if (_closed) return;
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
    _pending.clear();
    unawaited(_stream?.cancel());
    _stream = null;
  }
}
