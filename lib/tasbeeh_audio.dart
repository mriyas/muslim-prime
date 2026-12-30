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
  final _pcm = Int16List(16000 * 16);
  final _levels = Float64List(640);
  int _frames = 0, _partial = 0, _clock = 0, _lastVoice = 0;
  double _floor = 50;
  double level = 0;

  Iterable<TasbeehClip> add(Uint8List frame, {required bool long}) sync* {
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
      level = (rms / 2400).clamp(0, 1);
      final speech = rms > math.max(105, _floor * 2.6);
      _clock++;
      if (!speech) {
        _floor = .95 * _floor + .05 * rms;
        if (_frames == 0) continue;
      }
      _levels[_frames++] = speech ? rms : 0;
      if (speech) _lastVoice = _frames;
      final quiet = _frames - _lastVoice;
      final live = quiet < (long ? 30 : 14);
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
      samples.setRange(_hop * 3, (cut - first + 3) * _hop, _pcm, first * _hop);
      clip = (
        pcm: samples.buffer.asUint8List(),
        start: (offset + first) * 25,
        end: (offset + end) * 25,
        // In a short, unpatterned clip a repeated transcript alone is
        // weak evidence of two separate recitations.
        maxMatches: pattern == null && end - first < 40
            ? 1
            : math.max(1, (end - first) ~/ 11),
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
