import 'dart:math' as math;
import 'dart:typed_data';

import 'fbank.dart';

/// Repeated sounds supply boundaries, never a dhikr identity. A transcript
/// still has to identify the selected phrase before any count is made.
class RepetitionPattern {
  const RepetitionPattern(this.count, this.samples, this.score, this._cycle);
  final int count;
  final int samples;
  final double score;
  final Float32List _cycle;

  // Only bridge a failed transcript when the same sound continues. The
  // first period may begin at a slightly different point in each window.
  bool follows(RepetitionPattern reference) {
    final n = _cycle.length ~/ 16, m = reference._cycle.length ~/ 16;
    if ((n - m).abs() > m * .25) return false;
    final drift = (m * .25).round();
    for (int offset = -drift; offset <= drift; offset++) {
      double similarity = 0;
      for (int i = 0; i < n; i++) {
        final j = ((i * m / n).round() + offset) % m;
        for (int b = 0; b < 16; b++) {
          similarity += _cycle[i * 16 + b] * reference._cycle[j * 16 + b];
        }
      }
      if (similarity / n >= .53) return true;
    }
    return false;
  }

  static const _hop = 400; // 25 ms at 16 kHz

  /// Compare the beginning with later speech at slightly different speeds.
  /// A live clip keeps the unfinished cycle for the next transcription.
  static RepetitionPattern? find(Int16List audio, {required bool live}) {
    final n = audio.length ~/ _hop;
    if (n < 26 || n > 240) return null;
    final frames = melFrames(audio, hop: _hop);
    final bands = Float32List(n * 16);
    // Pool neighbouring frequencies and normalize for volume changes.
    for (int i = 0; i < n; i++) {
      var power = 0.0;
      for (int b = 0; b < 16; b++) {
        final k = i * 80 + b * 5;
        final x =
            frames[k] +
            frames[k + 1] +
            frames[k + 2] +
            frames[k + 3] +
            frames[k + 4];
        bands[i * 16 + b] = x;
        power += x * x;
      }
      if (power < 1) continue;
      final scale = 1 / math.sqrt(power);
      for (int b = i * 16; b < (i + 1) * 16; b++) {
        bands[b] *= scale;
      }
    }
    // Pairwise distances reused for all proposed phrase lengths.
    final longest = math.min(88, (n * .56).floor());
    final distances = Float32List(longest * n);
    for (int i = 0; i < longest; i++) {
      for (int j = i + 1; j < n; j++) {
        var dot = 0.0;
        for (int b = 0; b < 16; b++) {
          dot += bands[i * 16 + b] * bands[j * 16 + b];
        }
        distances[i * n + j] = 1 - dot;
      }
    }

    // Banded dynamic time warping. Allow vowel lengths to vary while
    // penalizing skipped or stretched sounds and large changes in cadence.
    var prev = Float64List(n + 1), row = Float64List(n + 1);
    (int, double)? match(int length, int start) {
      final drift = (length * .24).round();
      final limit = math.min(n - start, length + drift);
      if (limit < length - drift) return null;
      prev.fillRange(0, limit + 1, double.infinity);
      prev[0] = 0;
      for (int i = 1; i <= length; i++) {
        final left = math.max(1, i - drift), right = math.min(i + drift, limit);
        row[left - 1] = double.infinity;
        if (right < limit) row[right + 1] = double.infinity;
        for (int j = left; j <= right; j++) {
          final cost = distances[(i - 1) * n + start + j - 1];
          row[j] =
              cost + math.min(prev[j - 1], .09 + math.min(prev[j], row[j - 1]));
        }
        final tmp = row;
        row = prev;
        prev = tmp;
      }
      double best = -1;
      int end = 0;
      for (int j = length - drift; j <= limit; j++) {
        final score = 1 - (prev[j] + .14 * (j - length).abs()) / length;
        if (score > best) {
          best = score;
          end = start + j;
        }
      }
      return (end, best);
    }

    RepetitionPattern? best;
    var rank = 0.0;
    for (int length = 12; length <= longest; length++) {
      int end = length, previous = 0, beforePrevious = 0, count = 1;
      double score = 0;
      while (end < n) {
        final next = match(length, end);
        if (next == null || next.$2 < .48) break;
        beforePrevious = previous;
        previous = end;
        end = next.$1;
        score += next.$2;
        count++;
      }
      if (count < 2) continue;
      final remaining = n - end;
      // A partial tail is safe at a live cut, never at an actual endpoint.
      if (remaining > length * .85 && remaining > 5) continue;
      if (!live && remaining > math.max(4, length * .22)) continue;
      score /= count - 1;
      final quality =
          score - .12 * remaining / n + .07 * math.min(4, count - 2);
      if (quality > rank && score >= (count == 2 ? .62 : .53)) {
        rank = quality;
        // Keep complete context for the next window too. In fast runs
        // this avoids stranding a short final syllable with no reference.
        final hold = !live || count < 3
            ? 0
            : count >= 6
            ? 2
            : 1;
        best = RepetitionPattern(
          count - hold,
          (hold == 2
                  ? beforePrevious
                  : hold == 1
                  ? previous
                  : end) *
              _hop,
          score,
          bands.sublist(0, length * 16),
        );
      }
    }
    return best;
  }
}
