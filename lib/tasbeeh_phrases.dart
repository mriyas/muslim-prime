import 'dart:math' as math;
import 'dart:typed_data';

import 'fbank.dart';

/// Relative changes across 225 ms of speech. Local normalization removes
/// microphone gain and most of a speaker's constant spectral coloration.
class PhraseFeatures {
  static const size = 48;
  final _ring = Float32List(16 * 9);
  final vector = Float32List(size);
  int _time = 0;

  bool add(Int16List samples) {
    final mel = melFrames(samples, hop: 400, normalize: false);
    final slot = _time++ % 9;
    for (int b = 0; b < 16; b++) {
      double sum = 0;
      for (int k = 0; k < 5; k++) {
        sum += mel[b * 5 + k];
      }
      _ring[slot * 16 + b] = sum * .2;
    }
    if (_time < 9) return false;
    double norm = 0;
    for (int b = 0; b < 16; b++) {
      double mean = 0;
      for (int k = 0; k < 3; k++) {
        final i = (_time + k * 3) % 9;
        final x =
            (_ring[i * 16 + b] +
                _ring[((i + 1) % 9) * 16 + b] +
                _ring[((i + 2) % 9) * 16 + b]) /
            3;
        vector[k * 16 + b] = x;
        mean += x / 3;
      }
      for (int k = 0; k < 3; k++) {
        final i = k * 16 + b;
        final x = (vector[i] - mean).clamp(-4.0, 4.0);
        vector[i] = x;
      }
    }
    for (int k = 0; k < 48; k += 16) {
      double mean = 0;
      for (int i = k; i < k + 16; i++) {
        mean += vector[i] / 16;
      }
      for (int i = k; i < k + 16; i++) {
        vector[i] -= .82 * mean;
        norm += vector[i] * vector[i];
      }
    }
    final scale = 1 / math.sqrt(norm + 5);
    for (int i = 0; i < size; i++) {
      vector[i] *= scale;
    }
    return true;
  }
}

/// Streaming subsequence alignment. One live frame may span one or two
/// reference frames and vice versa. A new path can begin on any frame.
class _Alignment {
  _Alignment(this.template) : length = template.length ~/ PhraseFeatures.size {
    for (final costs in _costs) {
      costs.fillRange(1, costs.length, -1000);
    }
  }
  final Float32List template;
  final int length;
  late final _costs = List.generate(3, (_) => Float32List(length + 1));
  late final _starts = List.generate(3, (_) => Int32List(length + 1));
  late final _matches = List.generate(3, (_) => Int32List(length + 1));
  late final _skipped = List.generate(3, (_) => Int32List(length + 1));
  late final _tails = List.generate(3, (_) => Float32List(length + 1));
  late final _tail = (length * .23).round();
  late final _similarity = Float32List(length + 1);
  int _step = 0;
  int start = 0;
  double partial = 0;
  int boundary = 0, onset = 0;
  double endScore = 0;
  double supported = 0;

  double update(
    Float32List vector,
    int time,
    double minimum,
    bool flexible,
    int consumed,
    bool masked,
  ) {
    final k = _step++ % 3, p = (k + 2) % 3, q = (k + 1) % 3;
    final cost = _costs[k], prev = _costs[p], older = _costs[q];
    final starts = _starts[k], last = _starts[p], before = _starts[q];
    final matches = _matches[k], tails = _tails[k];
    starts[0] = time;
    double left = 0;
    int anchor = 0;
    const gapCredit = .32;
    for (int j = 1, offset = 0; j <= length; j++) {
      double dot = 0;
      for (int i = 0; i < PhraseFeatures.size; i++) {
        dot += vector[i] * template[offset++];
      }
      var best = prev[j - 1] + dot;
      var begin = last[j - 1];
      int source = p, from = j - 1;
      double evidence = dot;
      final slow = older[j - 1] + (dot + _similarity[j]) * .5 - .055;
      if (slow > best) {
        best = slow;
        begin = before[j - 1];
        source = q;
        evidence = (dot + _similarity[j]) * .5;
      }
      if (j > 1) {
        final fast = prev[j - 2] + dot + left - .09;
        if (fast > best) {
          best = fast;
          begin = last[j - 2];
          from = j - 2;
          evidence = dot + left;
        }
      }
      if (begin < consumed) best = -1000;
      // A speaker can omit a word or a clause. Keep the best earlier
      // anchor in one pass, allowing one internal gap with strong evidence
      // on both sides. Skipped frames never count as matched speech.
      int gap = 0;
      if (flexible && j <= length - _tail) {
        final a = j - 7;
        if (a >= length * .14 &&
            last[a] >= consumed &&
            _skipped[p][a] == 0 &&
            _matches[p][a] * 2 >= a &&
            prev[a] - a * gapCredit > prev[anchor] - anchor * gapCredit) {
          anchor = a;
        }
        final omitted = j - anchor - 1;
        if (anchor > 0 && omitted <= length * .45) {
          final jump = prev[anchor] + omitted * gapCredit - 1 + dot;
          if (jump > best) {
            best = jump;
            source = p;
            from = anchor;
            begin = last[anchor];
            gap = omitted;
            evidence = dot;
          }
        }
      }
      _skipped[k][j] = _skipped[source][from] + gap;
      cost[j] = best;
      starts[j] = begin;
      final span = j - from - gap;
      matches[j] =
          _matches[source][from] +
          (evidence >= (masked ? .385 : .46) * span ? span : 0);
      if (j > length - _tail) tails[j] = _tails[source][from] + evidence;
      left = _similarity[j] = dot;
    }
    start = starts[length];
    partial = 0;
    for (int i = (length * .56).round(); i < length * .91; i += 2) {
      partial = math.max(partial, cost[i] / i);
    }
    // Keep evidence for the last syllable in case the user stops here.
    // A partial path is only usable at a real speech boundary. While someone
    // is still speaking, wait for the complete alignment below.
    for (int i = length; i >= length * minimum; i -= 2) {
      if (_skipped[k][i] != 0 || matches[i] * 5 < i * 2) continue;
      final required = minimum >= .7
          ? .55
          : i >= length * .9
          ? .425
          : .54;
      if (minimum >= .7 && tails[i] < _tail * .46) continue;
      if (cost[i] >= i * required) {
        boundary = time;
        onset = starts[i];
        break;
      }
    }
    // A shared opening alone cannot complete a longer selection. Permit
    // weak or missing syllables elsewhere, including in the middle.
    final omitted = _skipped[k][length];
    final mean = (cost[length] - gapCredit * omitted) / (length - omitted);
    final ending = tails[length] / _tail;
    final shared = minimum >= .7 && minimum < .9;
    // Room noise masks consonants. Keep a second, weaker score only if
    // the ending and at least 40% of the remaining frames agree. This
    // score still has to beat an incomplete alignment and persist.
    supported =
        matches[length] * 5 >= (length - omitted) * 2 &&
            ending >= (shared ? .33 : .275) &&
            ending >= mean - .16 &&
            mean >= partial - .025
        ? mean
        : 0;
    // An actual end of speech supplies an extra boundary cue. A weak
    // vowel is acceptable there, but never use an opening by itself.
    endScore =
        matches[length] * 5 >= (length - omitted) * 2 &&
            (omitted == 0 || mean >= .47) &&
            ending >= (shared ? .40 : .32) &&
            ending >= mean - (shared ? .09 : .17)
        ? mean - .13 * omitted / length
        : 0;
    if (omitted > 0 && (ending < .40 || mean < .485)) return 0;
    if (matches[length] * 5 < (length - omitted) * 2 ||
        ending < (shared ? .36 : .315) ||
        ending < mean - (shared ? (minimum >= .8 ? .07 : .12) : .21)) {
      return 0;
    }
    return mean - .16 * omitted / length;
  }
}

class TasbeehPhrases {
  final _words = <String, List<Float32List>>{};
  TasbeehPhrases.fromBytes(ByteData bytes) {
    int i = 0;
    while (i < bytes.lengthInBytes) {
      final size = bytes.getUint8(i++);
      final word = String.fromCharCodes(
        Uint8List.sublistView(bytes, i, i + size),
      );
      i += size;
      final frames = bytes.getUint16(i, Endian.little);
      i += 2;
      if (frames < 15 || frames > 640) {
        throw const FormatException('Invalid phrase length');
      }
      final data = Float32List(frames * PhraseFeatures.size);
      for (int n = 0; n < data.length; n++) {
        data[n] = bytes.getInt8(i++) / 127;
      }
      (_words[word] ??= []).add(data);
    }
  }

  bool supports(String? word) => _words.containsKey(word);
}

/// Align only the selected phrase. No pauses are required between repetitions.
class PhraseSpotter {
  PhraseSpotter(this.model);
  final TasbeehPhrases model;
  final _features = PhraseFeatures();
  List<_Alignment> _paths = [];
  String? _word;
  int _time = 0, _consumed = 0, _peakTime = 0, _begin = 0;
  double _peak = 0;
  int _active = 0;
  int _lastDuration = 0, _lastAccepted = 0;
  int _speechStart = 0, _endTime = 0, _endStart = 0;
  double _endScore = 0;
  int _support = 0;
  int _strongUntil = 0;
  double _recentGate = 0;

  /// A faster detector can claim this same sound first. Do not allow a
  /// later alignment to start in the middle of an already counted phrase.
  void consume() {
    _support = 0;
    _consumed = _time - 3;
    _peak = 0;
    _endScore = 0;
  }

  int get onsetAge => (_time - _begin + 4) * 25;

  bool confirmsEnd(String word, int ageMs, int durationMs) {
    if (_word != word || durationMs < 550) return false;
    final end = _time - ageMs ~/ 25;
    final start = end - durationMs ~/ 25;
    for (final path in _paths) {
      if (path.onset < _consumed ||
          (path.onset - start).abs() > durationMs / 100 ||
          (path.boundary - end).abs() > 13) {
        continue;
      }
      _consumed = end;
      _peak = 0;
      _endScore = 0;
      return true;
    }
    return false;
  }

  /// Returns the age of the matched midpoint in milliseconds.
  int? observe(
    Int16List samples,
    double rms,
    String word, {
    double gate = 140,
  }) {
    _time++;
    if (word != _word) {
      _word = word;
      _paths = model._words[word]!.map(_Alignment.new).toList();
      _peak = 0;
      _consumed = _time;
      _lastDuration = 0;
      _speechStart = 0;
      _support = 0;
      _endScore = 0;
    }
    // A loud background can put the clip detector's gate above quiet
    // speech. Keep following the reference during those soft syllables.
    if (rms > math.min(gate, 480)) {
      if (_speechStart == 0 || _time - _active > 88) _speechStart = _time;
      _active = _time;
    }
    // Phone gain control often turns down the background as soon as
    // speech starts. Let the noise estimate decay over a few seconds
    // instead of switching recognition modes in the middle of a word.
    _recentGate = math.max(gate, _recentGate * .995);
    if (_time > 12 && rms > _recentGate * 7) _strongUntil = _time + 48;
    final allowPause =
        word != 'subhan' && word != 'takbir' && word != 'istighfar';
    // Only compensate for lost detail when both the room noise is high
    // and recent speech has not risen far above the noise floor.
    final masked = allowPause && _recentGate >= 240 && _time > _strongUntil;
    if (!_features.add(samples)) return null;
    double best = 0, partial = 0;
    double supported = 0;
    int supportedStart = 0;
    int begin = 0;
    // A shorter selection can be the entire opening of a longer one.
    final minimum = switch (word) {
      'subhan' || 'hamd' || 'takbir' => .92,
      'praise' => .88,
      'tahlil' => .78,
      'beloved' => .72,
      'yunus' || 'four' => .5,
      _ => .4,
    };
    final allowOmission = allowPause && minimum <= .72;
    final endThreshold = switch (word) {
      'beloved' || 'praise' || 'pardon' => .455,
      _ => .4,
    };
    // Preserve the syllables on either side of a breath. Keep the clock
    // running so that a previous hit is still retired at its real time.
    final quiet = _time - _active;
    // Wait 350 ms for a borderline ending. Feature vectors are centred
    // four frames before the input time.
    if (allowPause &&
        quiet == 14 &&
        _endScore > 0 &&
        _endStart >= _consumed &&
        (_endTime - _active - 4).abs() <= 9) {
      _begin = _endStart;
      _peakTime = _endTime;
      _peak = _endScore;
    }
    if (allowPause && quiet > 7) {
      _support = 0;
      if (quiet == 88) consume();
      return _settle();
    }
    if (_time - _endTime > 12) _endScore = 0;
    for (final path in _paths) {
      final score = path.update(
        _features.vector,
        _time,
        minimum,
        allowOmission,
        _consumed,
        masked,
      );
      partial = math.max(partial, path.partial);
      if (path.start < _consumed || _time - _active > 10) continue;
      if (path.supported > supported) {
        supported = path.supported;
        supportedStart = path.start;
      }
      if (allowPause &&
          path.endScore > _endScore &&
          path.endScore >= endThreshold &&
          (_time - path.start) >= 20 &&
          (path.start - math.max(_speechStart, _consumed) - 4).abs() <=
              math.max(10, (_time - path.start) * .22)) {
        _endScore = path.endScore;
        _endTime = _time;
        _endStart = path.start;
      }
      if (score > best) {
        best = score;
        begin = path.start;
      }
    }
    // An unfinished alignment can be a better fit than a faster complete one.
    if (partial > _endScore + .045) _endScore = 0;
    if (partial > best + .035 && partial > _peak + (masked ? .12 : .035)) {
      _peak = 0;
    }
    // Closely related selections share a long opening. Require slightly
    // stronger evidence there than for phrases with a unique opening.
    final threshold = switch (word) {
      'subhan' || 'hamd' || 'takbir' => .48,
      'beloved' => .505,
      'four' || 'praise' || 'tahlil' => .475,
      _ => .445,
    };
    // In a noisy room the microphone may never reach the silence gate.
    // Require agreement over consecutive frames before using this path.
    // A long alignment can overlap the preceding one by several syllables.
    // A weak match may only reuse feature context, never a whole word.
    if (masked &&
        supportedStart >= _lastAccepted - 6 &&
        _time - _lastAccepted >= _lastDuration * .85 &&
        supported >= (minimum >= .7 ? .365 : .33) &&
        supported >= partial - .10) {
      _support++;
      if (_support >= 4 && supported > _peak) {
        _peak = supported;
        _peakTime = _time;
        _begin = supportedStart;
      }
    } else {
      _support = 0;
    }
    // A repeated phrase with the same rhythm can have a quieter ending.
    // Still require ordered acoustic evidence for the complete sound.
    final repeating =
        _lastDuration > 0 &&
        (begin - _peakTime).abs() <= _lastDuration * .30 &&
        (_time - begin - _lastDuration).abs() <= _lastDuration * .28;
    final margin = word == 'praise'
        ? .015
        : minimum >= .9
        ? -.09
        : allowOmission
        ? -.01
        : -.04;
    if (best >= threshold - (repeating ? .04 : 0) &&
        best > _peak &&
        best >= partial + margin) {
      _peak = best;
      _peakTime = _time;
      _begin = begin;
    }
    return _settle();
  }

  int? _settle() {
    // Wait briefly for the local maximum. Future alignments must start
    // at the next syllable, allowing a little overlap of the analysis windows.
    if (_peak == 0 || _time - _peakTime < 6) return null;
    _lastDuration = _peakTime - _begin;
    _lastAccepted = _peakTime;
    // At high speaking rates the next onset is already in the final
    // 225 ms feature window. Keep that context without reusing a vowel.
    final overlap = math.max(
      (_lastDuration * .13).round(),
      math.min(9, (_lastDuration * .24).round()),
    );
    _consumed = _peakTime - overlap;
    _support = 0;
    _peak = 0;
    _endScore = 0;
    return (_time - (_peakTime + _begin) ~/ 2) * 25;
  }
}
