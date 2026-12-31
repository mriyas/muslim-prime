import 'dart:math' as math;
import 'dart:typed_data';

import 'tasbeeh_pattern.dart';

/// Each sample belongs to exactly one clip. Times are measured in 25 ms
/// frames from the microphone, independent of inference or UI latency.
typedef TasbeehClip = ({
  Uint8List pcm,
  int start,
  int end,
  int maxMatches,
  RepetitionPattern? pattern,
});

class TasbeehAudio {
  static const _hop = 400; // 16 kHz mono
  static const _padding = 3;

  /// Only the speech, without decoder padding and trailing silence.
  static Int16List speechSamples(TasbeehClip clip) {
    final frames = (clip.end - clip.start) ~/ 25;
    return Int16List.sublistView(
      Int16List.sublistView(clip.pcm),
      _padding * _hop,
      (_padding + frames) * _hop,
    );
  }

  final _pcm = Int16List(16000 * 16);
  final _levels = Float64List(640);
  int _frames = 0, _partial = 0, _clock = 0, _lastVoice = 0;
  // The phone can start with steady fan/room noise well above the original
  // threshold. Estimate the background from the quieter frames, including
  // during startup, so the detector cannot stick permanently open or shut.
  final _recent = <double>[];
  double _gate = 105;
  double get speechGate => _gate;
  bool _newRun = true;
  double level = 0;

  void _observe(double rms) {
    if (_recent.length == 60) _recent.removeAt(0);
    _recent.add(rms);
    if (_clock < 12 || _clock % 4 != 0) return;
    final sorted = _recent.toList()..sort();
    final floor = sorted[sorted.length ~/ 6];
    final target = (floor * 1.95).clamp(75.0, 1050.0);
    if (_clock == 12) {
      _gate = target;
      // Re-evaluate the first 300 ms without requiring a calibration pause.
      _lastVoice = 0;
      for (var i = 0; i < _frames; i++) {
        if (_levels[i] <= _gate) {
          _levels[i] = 0;
        } else {
          _lastVoice = i + 1;
        }
      }
      if (_lastVoice == 0 && _frames > 0) {
        _pcm.setRange(0, _hop, _pcm, _frames * _hop);
        _frames = 0;
      }
    } else {
      // Follow a falling noise floor quickly. During speech avoid adapting
      // to the vowels themselves.
      final rate = target < _gate
          ? .35
          : _frames == 0
          ? .18
          : .025;
      _gate += (target - _gate) * rate;
    }
  }

  Iterable<TasbeehClip> add(
    Uint8List frame, {
    required bool long,
    bool allowPauses = false,
    void Function(Int16List samples, double rms)? onFrame,
  }) sync* {
    final data = ByteData.sublistView(frame);
    for (var i = 0; i < data.lengthInBytes; i += 2) {
      _pcm[_frames * _hop + _partial++] = data.getInt16(i, Endian.little);
      if (_partial < _hop) continue;
      _partial = 0;
      final base = _frames * _hop;
      var power = 0;
      for (var k = base; k < base + _hop; k++) {
        power += _pcm[k] * _pcm[k];
      }
      final rms = math.sqrt(power / _hop);
      onFrame?.call(Int16List.sublistView(_pcm, base, base + _hop), rms);
      _clock++;
      _observe(rms);
      level = ((rms - _gate * .55) / 1800).clamp(0, 1);
      final speech = rms > _gate;
      if (!speech && _frames == 0) continue;
      // In a noisy room a single spike before speech can shift the entire
      // first cycle. Discard it once three quiet frames follow it.
      if (_gate > 200 && !speech && _frames == 3 && _lastVoice == 1) {
        _frames = _lastVoice = 0;
        continue;
      }
      _levels[_frames++] = speech ? rms : 0;
      if (speech) _lastVoice = _frames;
      final quiet = _frames - _lastVoice;
      // A breath between clauses should not submit the opening to a second
      // recognizer while the live matcher is still following the phrase.
      final live =
          quiet <
          (allowPauses
              ? 60
              : long
              ? 30
              : 14);
      if (live && _frames < (long ? 640 : 180)) continue;
      final clip = _cut(live: live, long: long);
      if (clip != null) yield clip;
    }
  }

  TasbeehClip? finish({required bool long}) => _cut(live: false, long: long);

  TasbeehClip? _cut({required bool live, required bool long}) {
    var first = 0;
    while (first < _lastVoice && _levels[first] == 0) {
      first++;
    }
    // Intermittent background spikes can precede the first syllable.
    // When the room is noisy, look for a sustained onset. Keep the
    // original boundary if speech is quiet throughout the clip.
    if (_newRun && _gate > 200 && !long) {
      final limit = math.min(_lastVoice - 5, first + 48);
      for (int i = first; i < limit; i++) {
        if (_levels[i] == 0) continue;
        int voiced = 0;
        double peak = 0;
        for (int k = i; k < i + 6; k++) {
          if (_levels[k] > 0) voiced++;
          peak = math.max(peak, _levels[k]);
        }
        if (voiced >= 3 && peak > _gate * 1.35) {
          if (i - first >= 8) first = i;
          break;
        }
      }
    }
    _newRun = !live;
    final offset = _clock - _frames;
    var cut = _frames;
    RepetitionPattern? pattern;
    if (!long && _lastVoice - first >= 26) {
      pattern = RepetitionPattern.find(
        Int16List.sublistView(_pcm, first * _hop, _lastVoice * _hop),
        live: live,
      );
    }
    if (live) {
      if (pattern != null) {
        cut = first + pattern.samples ~/ _hop;
      } else {
        // Prefer a low-energy phoneme boundary to an arbitrary hard cut.
        double best = double.infinity;
        for (int i = _frames - 30; i < _frames - 1; i++) {
          final dip = _levels[i] + _levels[i + 1];
          if (dip <= best) {
            best = dip;
            cut = i + 1;
          }
        }
      }
    }
    final end = math.min(cut, _lastVoice);
    int voiced = 0;
    for (int k = first; k < end; k++) {
      if (_levels[k] > 0) voiced++;
    }
    TasbeehClip? clip;
    if (voiced >= 8) {
      // Add artificial padding for the decoder. No spoken audio is replayed.
      final samples = Int16List((cut - first + 8) * _hop);
      samples.setRange(
        _hop * _padding,
        (cut - first + _padding) * _hop,
        _pcm,
        first * _hop,
      );
      clip = (
        pcm: samples.buffer.asUint8List(),
        start: (offset + first) * 25,
        end: (offset + end) * 25,
        // A looping decoder may repeat the same words many times. Without
        // aligned cycles, allow at most one phrase per 600 ms of speech.
        maxMatches: pattern?.count ?? math.max(1, (end - first) ~/ 24),
        pattern: pattern,
      );
    }
    _frames -= cut;
    _lastVoice = math.max(0, _lastVoice - cut);
    if (_frames > 0) {
      _pcm.setRange(0, _frames * _hop, _pcm, cut * _hop);
      _levels.setRange(0, _frames, _levels, cut);
    }
    return clip;
  }
}
