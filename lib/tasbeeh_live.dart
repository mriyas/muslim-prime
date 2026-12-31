import 'dart:math' as math;
import 'dart:typed_data';

import 'fbank.dart';

/// Small, offline end-of-phrase detector trained by tool/voice/train_tasbeeh.py.
/// The model is shared, but all microphone features and timing are per session.
class TasbeehLiveModel {
  static const words = ['subhan', 'hamd', 'takbir'];
  static const _inputs = 256, _hidden = 48, _outputs = 4;
  static const _bias = _inputs * _hidden, _second = _bias + _hidden;
  static const _last = _second + _hidden * _outputs;
  final Float32List _params;
  TasbeehLiveModel._(this._params);

  factory TasbeehLiveModel.fromBytes(ByteData bytes) {
    if (bytes.lengthInBytes != (_last + _outputs) * 4) {
      throw const FormatException('Invalid live phrase model');
    }
    final data = Float32List(_last + _outputs);
    for (int i = 0; i < data.length; i++) {
      data[i] = bytes.getFloat32(i * 4, Endian.little);
    }
    return TasbeehLiveModel._(data);
  }

  void _score(Float32List input, Float32List hidden, Float32List scores) {
    hidden.setRange(0, _hidden, _params, _bias);
    for (int i = 0, k = 0; i < _inputs; i++) {
      final x = input[i];
      for (int j = 0; j < _hidden; j++) {
        hidden[j] += x * _params[k++];
      }
    }
    scores.setRange(0, _outputs, _params, _last);
    for (int i = 0; i < _hidden; i++) {
      if (hidden[i] <= 0) continue;
      for (int j = 0; j < _outputs; j++) {
        scores[j] += hidden[i] * _params[_second + i * _outputs + j];
      }
    }
  }
}

/// Checks 450 ms to 2.1 s of speech every 50 ms. Each hit consumes its
/// samples. The midpoint assigns it to one and only one final audio clip.
class TasbeehSpotter {
  TasbeehSpotter(this.model);
  final TasbeehLiveModel model;
  static const _capacity = 84;
  final _bands = Float32List(16 * _capacity);
  final _levels = Float32List(_capacity);
  final _input = Float32List(256);
  final _shifted = Float32List(256);
  final _hidden = Float32List(48);
  final _scores = Float32List(4);
  int _clock = 0, _consumed = 0;
  int _lastHit = -1000;
  String? _lastWord;
  Float32List? _reference;
  int _referenceLength = 0;
  String? _candidate;
  double _previous = 0, _older = 0;
  // Keep a short, bounded history of scores, never the raw waveform.
  final _recent = <({int start, int end, String word, double score})>[];

  // An actual phrase boundary supplies evidence unavailable mid-utterance.
  // Two nearby windows must favor the selected phrase over
  // other speech, cover most of the clip and end near its last syllable.
  bool confirmsEnd(String word, int start, int end) {
    if (end - start < 450 || end - start > 2200) return false;
    int? previous;
    for (final candidate in _recent) {
      if (candidate.word != word ||
          candidate.score < 1.8 ||
          (candidate.start - start).abs() > (end - start) * .35 ||
          (candidate.end - end).abs() > 325) {
        continue;
      }
      if (previous != null && candidate.end - previous <= 100) return true;
      previous = candidate.end;
    }
    return false;
  }

  void consumeThrough(int endMs) {
    if (endMs ~/ 25 <= _consumed) return;
    _consumed = endMs ~/ 25;
    _recent.removeWhere((candidate) => candidate.start < endMs);
    _candidate = null;
    _previous = _older = 0;
  }

  ({String word, int center})? observe(
    Int16List frame,
    double rms,
    String? word, {
    double gate = 0,
  }) {
    final slot = _clock % _capacity;
    final mel = melFrames(frame, hop: 400, normalize: false);
    for (int b = 0; b < 16; b++) {
      double x = 0;
      for (int k = 0; k < 5; k++) {
        x += mel[b * 5 + k];
      }
      _bands[slot * 16 + b] = x * .2;
    }
    _levels[slot] = rms;
    _clock++;
    final available = math.min(_clock - _consumed, _capacity);
    if (_clock.isOdd || available < 18) return null;
    final target = word == null ? -1 : TasbeehLiveModel.words.indexOf(word);
    final continuing =
        _lastWord != null && _lastWord == word && _clock - _lastHit <= 84;
    double best = double.negativeInfinity;
    int length = 0, index = 0;
    double high = 0, low = double.infinity;
    for (int n = 1; n <= available; n++) {
      final e = _levels[(_clock - n) % _capacity];
      high = math.max(e, high);
      low = math.min(e, low);
      // A final syllable followed by silence must not trigger a second
      // match as the sliding window grows over the quiet tail.
      if (n == 6 && high < math.max(120, gate)) break;
      if (high < gate * 1.5) continue;
      if (n < 18 || n.isOdd || high < 160 || high < low * 2) continue;
      _features(n);
      model._score(_input, _hidden, _scores);
      int top = 1;
      for (int i = 2; i < 4; i++) {
        if (_scores[i] > _scores[top]) top = i;
      }
      if (target >= 0) top = target + 1;
      var score = _margin(top);
      // Voices with different pitches can put the same vowel in an
      // adjacent mel band. Retry borderline matches at two frequency
      // scales. Require support from the original spectrum too.
      if (target >= 0 && score > -2.5 && score < 5 && best < 5) {
        final original = score;
        for (final scale in const [.86, 1.16]) {
          for (int b = 0; b < 16; b++) {
            final position = math.min(15.0, b * scale);
            final lo = position.floor(), hi = position.ceil();
            final fraction = position - lo;
            for (int t = 0; t < 256; t += 16) {
              _shifted[t + b] =
                  _input[t + lo] * (1 - fraction) + _input[t + hi] * fraction;
            }
          }
          model._score(_shifted, _hidden, _scores);
          score = math.max(score, .35 * original + .65 * _margin(top));
        }
      }
      // A familiar pronunciation can be weaker than the synthetic
      // references. Check that the spectrum still changes in the same
      // order as a confidently recognized phrase from this speaker.
      if (continuing &&
          score > -1.5 &&
          score < 3.5 &&
          (n - _referenceLength).abs() <= _referenceLength * .30 &&
          _similarity() >= .60) {
        score = math.max(score, 3.5);
      }
      if (score > best) {
        best = score;
        length = n;
        index = top - 1;
      }
    }
    final name = TasbeehLiveModel.words[index];
    final threshold = continuing && gate < 300
        ? 2.1
        : target < 0 || name == 'takbir'
        ? 4.9
        : 3.8;
    if (target >= 0 && best >= 1.8) {
      if (_recent.length == 20) _recent.removeAt(0);
      _recent.add((
        start: (_clock - length) * 25,
        end: _clock * 25,
        word: name,
        score: best,
      ));
    }
    if (_candidate != name || best < threshold - 1.2) {
      _older = _previous = 0;
    }
    _candidate = name;
    // Require three consecutive estimates to agree before emitting.
    final hit =
        _older > 0 &&
        _previous > 0 &&
        best + _older + _previous >= threshold * 3;
    _older = _previous;
    _previous = best < threshold - 1.2 ? 0 : best;
    if (!hit) return null;
    // In a noisy room a nearby burst can resemble the final vowel.
    // Verify a rapid repeat against the last accepted pronunciation.
    if (continuing && gate >= 300 && _clock - _lastHit < 40) {
      _features(length);
      if (_similarity() < .46) return null;
    }
    if (!continuing || best >= 5) {
      _features(length);
      _reference = Float32List.fromList(_input);
      _referenceLength = length;
    }
    _lastWord = name;
    _lastHit = _clock;
    consumeThrough(_clock * 25);
    return (word: name, center: (_clock - length ~/ 2) * 25);
  }

  double _similarity() {
    final reference = _reference;
    if (reference == null) return 0;
    double best = 0;
    for (int shift = -2; shift <= 2; shift++) {
      double dot = 0, a = 0, b = 0;
      for (
        int i = math.max(0, -shift * 16);
        i < math.min(256, 256 - shift * 16);
        i++
      ) {
        final x = reference[i], y = _input[i + shift * 16];
        dot += x * y;
        a += x * x;
        b += y * y;
      }
      if (a * b > 0) best = math.max(best, dot / math.sqrt(a * b));
    }
    return best;
  }

  double _margin(int target) {
    double other = _scores[0];
    for (int i = 1; i < 4; i++) {
      if (i != target) other = math.max(other, _scores[i]);
    }
    return _scores[target] - other;
  }

  void _features(int n) {
    for (int t = 0; t < 16; t++) {
      final f = (_clock - n + (t * (n - 1) / 15).round()) % _capacity;
      _input.setRange(t * 16, (t + 1) * 16, _bands, f * 16);
    }
    for (int b = 0; b < 16; b++) {
      double sum = 0, square = 0;
      for (int i = b; i < 256; i += 16) {
        final x = _input[i];
        sum += x;
        square += x * x;
      }
      final mean = sum / 16;
      final scale = 1 / math.sqrt(1 + square / 16 - mean * mean);
      for (int i = b; i < 256; i += 16) {
        _input[i] = (_input[i] - mean) * scale;
      }
    }
  }
}
