import 'dart:math' as math;
import 'dart:typed_data';

import 'tasbeeh_audio.dart';
import 'tasbeeh_pattern.dart';

/// Short phrase verification for the three common guided steps. Reference
/// and live features use the same 16 log-mel bands and 24 time positions.
class TasbeehKeywords {
  static const positions = 24;
  static const bands = 16;
  static const size = positions * bands;
  static const names = ['subhan', 'hamd', 'takbir'];
  final List<Float32List> references;
  TasbeehKeywords._(this.references);

  /// Eight independent examples per word, quantized to signed bytes.
  /// No raw audio or user-specific voice data is needed.
  factory TasbeehKeywords.fromBytes(ByteData bytes) {
    if (bytes.lengthInBytes != names.length * 8 * size) {
      throw const FormatException('Incorrect keyword reference size');
    }
    return TasbeehKeywords._([
      for (int start = 0; start < bytes.lengthInBytes; start += size)
        Float32List.fromList(
          List.generate(size, (i) => bytes.getInt8(start + i) / 127),
        ),
    ]);
  }

  /// Require both an absolute match and a lead over the other phrases.
  /// A single utterance has no repeated cycle to corroborate its identity.
  String? identify(
    TasbeehClip clip, {
    String? selected,
    Float32List? example,
    bool endingMatch = false,
  }) {
    final repeating = clip.pattern != null;
    final query = features(clip);
    if (query == null) return null;
    final useExample = !repeating && example != null && selected != null;
    final matches = scores(
      query,
      cyclic: repeating,
      anchor: useExample ? example : null,
    );
    if (useExample) {
      final local = matches.last;
      matches.last = -1;
      if (local >= .64 && local >= matches.reduce(math.max) + .08) {
        return selected;
      }
    }
    final best = matches.reduce(math.max);
    final index = matches.indexOf(best);
    matches[index] = -1;
    final margin = best - matches.reduce(math.max);
    if (endingMatch &&
        !repeating &&
        names[index] == selected &&
        best >= .35 &&
        margin >= .04) {
      return selected;
    }
    // A distinctly closer match to the selected short phrase can tolerate
    // a changed vowel or ending. Free counting has no such prior.
    if (!repeating &&
        names[index] == selected &&
        best >= .63 &&
        margin >= .10) {
      return selected;
    }
    // Require stronger phonetic evidence when two cycles align only weakly.
    final pattern = clip.pattern;
    final (minimum, lead) = switch (pattern) {
      null => (.67, .08),
      RepetitionPattern(score: < .60) => (.64, .13),
      RepetitionPattern(count: >= 3, score: >= .65) => (.54, .08),
      _ => (.58, best < .61 ? .13 : .08),
    };
    return best >= minimum && margin >= lead ? names[index] : null;
  }

  /// An alternating stress pattern can make a pair of phrases look like
  /// one long cycle. Check the shorter cycles individually. Also try this
  /// when noise prevents alignment, keeping only an unambiguous division.
  ({String word, RepetitionPattern pattern})? resolveCycles(TasbeehClip clip) {
    final frames = (clip.end - clip.start) ~/ 25;
    // A short unaligned clip may be one slowly spoken phrase. Leave it
    // to the previous verified cycle or the transcription fallback.
    if (frames < 24 || clip.pattern == null && frames <= 90) return null;
    final original = clip.pattern?.count;
    final spectrum = RepetitionPattern.spectrum(
      TasbeehAudio.speechSamples(clip),
    );
    ({String word, RepetitionPattern pattern})? result;
    final minimumFrames = original == null ? 20 : 12;
    for (var count = 2; count <= frames ~/ minimumFrames; count++) {
      if (frames > count * 72 ||
          original != null && count != original && count != original * 2) {
        continue;
      }
      double sum = 0, margin = 0;
      int? target;
      for (int i = 0; i < count; i++) {
        final part = Float32List.sublistView(
          spectrum,
          (i * frames ~/ count) * bands,
          ((i + 1) * frames ~/ count) * bands,
        );
        final matches = scores(_resample(part), cyclic: true);
        final best = matches.reduce(math.max);
        target ??= matches.indexOf(best);
        if (matches[target] != best || best < .49) break;
        matches[target] = -1;
        final lead = best - matches.reduce(math.max);
        if (lead < .025) break;
        sum += best;
        margin += lead;
        if (i == count - 1 && sum / count >= .57 && margin / count >= .09) {
          if (result != null) return null;
          result = (
            word: names[target],
            pattern: RepetitionPattern(
              count,
              frames * 400,
              sum / count,
              spectrum.sublist(0, (frames ~/ count) * bands),
            ),
          );
        }
      }
    }
    return result;
  }

  /// Check every part of a noisy continuation against the last verified
  /// voice and the reference phrases. Timing alone cannot generate a count.
  /// In particular a weak match spanning two recitations is not evidence
  /// that only one was spoken.
  RepetitionPattern? continuation(
    TasbeehClip clip,
    String word,
    RepetitionPattern previous,
  ) {
    final frames = (clip.end - clip.start) ~/ 25;
    final period = previous.cycle.length ~/ bands;
    final count = (frames / period).round();
    if (count < 1 ||
        count > 8 ||
        frames < count * 12 ||
        (frames / count - period).abs() > period * .22) {
      return null;
    }
    final anchor = _resample(previous.cycle);
    final spectrum = RepetitionPattern.spectrum(
      TasbeehAudio.speechSamples(clip),
    );
    final target = names.indexOf(word);
    double weakest = 1;
    for (int i = 0; i < count; i++) {
      final part = Float32List.sublistView(
        spectrum,
        (i * frames ~/ count) * bands,
        ((i + 1) * frames ~/ count) * bands,
      );
      final matches = scores(_resample(part), cyclic: true, anchor: anchor);
      final sameVoice = matches.last;
      final score = matches[target];
      matches[target] = -1;
      final lead = score - matches.take(names.length).reduce(math.max);
      // A different keyword, silence or an incomplete tail breaks the run.
      if (sameVoice < .49 ||
          score < .49 ||
          lead < .035 ||
          (sameVoice < .56 && (score < .55 || lead < .07))) {
        return null;
      }
      weakest = math.min(weakest, sameVoice);
    }
    return RepetitionPattern(count, frames * 400, weakest, previous.cycle);
  }

  static Float32List? features(TasbeehClip clip) {
    final frames = (clip.end - clip.start) ~/ 25;
    if (frames < 12 || (clip.pattern == null && frames > 90)) return null;
    final src =
        clip.pattern?.cycle ??
        RepetitionPattern.spectrum(TasbeehAudio.speechSamples(clip));
    return _resample(src);
  }

  static Float32List _resample(Float32List src) {
    final n = src.length ~/ bands;
    final result = Float32List(size);
    for (int i = 0; i < positions; i++) {
      final pos = ((i + .5) * n / positions - .5).clamp(0.0, n - 1.0);
      final k = pos.floor();
      final right = math.min(n - 1, k + 1);
      final part = pos - k;
      double energy = 0;
      for (int b = 0; b < bands; b++) {
        final x =
            src[k * bands + b] * (1 - part) + src[right * bands + b] * part;
        result[i * bands + b] = x;
        energy += x * x;
      }
      if (energy > .01) {
        final norm = math.sqrt(energy);
        for (int b = 0; b < bands; b++) {
          result[i * bands + b] /= norm;
        }
      }
    }
    return result;
  }

  List<double> scores(
    Float32List query, {
    required bool cyclic,
    Float32List? anchor,
  }) {
    final values = List.filled(names.length + (anchor == null ? 0 : 1), -1.0);
    final cost = Float32List(positions * positions);
    var prev = Float32List(positions + 1), next = Float32List(positions + 1);
    final templates = anchor == null ? references : [...references, anchor];
    for (final (index, ref) in templates.indexed) {
      for (int i = 0; i < positions; i++) {
        for (int j = 0; j < positions; j++) {
          double sim = 0;
          for (int b = 0; b < bands; b++) {
            sim += ref[i * bands + b] * query[j * bands + b];
          }
          cost[i * positions + j] = 1 - sim;
        }
      }
      // A continuation can begin halfway through a word. Compare rotations
      // only for a repeated cycle, never for an isolated utterance.
      for (int offset = 0; offset < (cyclic ? positions : 1); offset += 2) {
        prev.fillRange(0, positions + 1, double.infinity);
        prev[0] = 0;
        for (int i = 1; i <= positions; i++) {
          final left = math.max(1, i - 5), right = math.min(i + 5, positions);
          next[left - 1] = double.infinity;
          if (right < positions) next[right + 1] = double.infinity;
          for (int j = left; j <= right; j++) {
            final d = cost[(i - 1) * positions + (j - 1 + offset) % positions];
            next[j] =
                d + math.min(prev[j - 1], .08 + math.min(prev[j], next[j - 1]));
          }
          final tmp = prev;
          prev = next;
          next = tmp;
        }
        final category = index * names.length ~/ references.length;
        values[category] = math.max(
          values[category],
          1 - prev.last / positions,
        );
      }
    }
    return values;
  }
}
