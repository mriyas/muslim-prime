import 'dart:math' as math;

class Phone {
  final String sound;
  final double confidence;
  const Phone(this.sound, this.confidence);
}

List<Phone> decodePhones(List<dynamic> raw, List<dynamic> tokens) {
  if (tokens.length != 43 || raw.length % 43 != 0) {
    throw const FormatException();
  }
  final output = <Phone>[];
  var prev = 0;
  for (int t = 0; t < raw.length; t += 43) {
    int k = 0;
    for (int i = 1; i < 43; i++) {
      if (raw[t + i] > raw[t + k]) k = i;
    }
    if (k != 0) {
      double sum = 0;
      for (int i = 0; i < 43; i++) {
        sum += math.exp(raw[t + i] - raw[t + k]);
      }
      final p = Phone(tokens[k], 1 / sum);
      if (k != prev) {
        output.add(p);
      } else if (output.last.confidence < p.confidence) {
        output.last = p;
      }
    }
    prev = k;
  }
  return output;
}

class WordGrade {
  final List<(String, bool?)> rules = [];
  final List<(String, String)> changes = [];
  int count = 0, agree = 0, unclear = 0;
  int? get score =>
      count == 0 || unclear > 0 ? null : (100 * agree / count).round();
}

class SoundReport {
  final List<WordGrade> words;
  SoundReport(this.words);
  int? get firstRetry {
    final index = words.indexWhere(
      (word) => word.score != 100 || word.rules.any((rule) => rule.$2 != true),
    );
    return index < 0 ? null : index;
  }

  int? get pronunciation {
    final known = words.where((w) => w.score != null);
    if (known.isEmpty) return null;
    return (100 *
            known.fold<int>(0, (v, w) => v + w.agree) /
            known.fold<int>(0, (v, w) => v + w.count))
        .round();
  }

  List<bool> get judged =>
      words.expand((w) => w.rules).map((r) => r.$2).whereType<bool>().toList();
}

String? ruleGroup(String tag) {
  if (tag.endsWith('_MADD')) return 'Madd';
  if (tag == 'QALQALAH') return 'Qalqalah';
  if (tag.startsWith('MOSHADAD_')) return 'Ghunnah';
  if (tag.startsWith('IKHFAA_')) return 'Ikhfa';
  if (tag.startsWith('IQLAB_')) return 'Iqlab';
  if (tag.startsWith('IZHAR_')) return 'Izhar';
  if (tag.startsWith('IDGHAM_')) return 'Idgham';
  if (tag == 'TASHDEED') return 'Shaddah';
  return null;
}

// Align the unprompted CTC output, preserving insertions and repetitions.
// Alternative pause lengths are zero-cost edges through the edit lattice.
SoundReport? gradeSounds(List target, List<Phone> heard) {
  final String ref = target[0];
  final ends = (target[1] as List).cast<int>();
  final rules = (target[2] as List).cast<List>();
  final n = ref.length, m = heard.length;
  if (n == 0 ||
      m == 0 ||
      m > n * 2 ||
      m * 2 < n ||
      heard.where((p) => p.confidence >= .6).length < m * .65) {
    return null;
  }
  final pause = <int, int>{
    for (final r in rules)
      if (r[2] == 'AARED_MADD' || r[2] == 'LEEN_MADD') r[1]: r[0],
  };
  final cost = List.generate(n + 1, (i) => List.generate(m + 1, (j) => i + j));
  final variant = <(int, int), int>{};
  for (int i = 1; i <= n; i++) {
    for (int j = 1; j <= m; j++) {
      final same = ref[i - 1] == heard[j - 1].sound;
      cost[i][j] = math.min(
        cost[i - 1][j - 1] + (same ? 0 : 1),
        1 + math.min(cost[i - 1][j], cost[i][j - 1]),
      );
      final a = pause[i];
      if (a == null || !same) continue;
      for (final len in [2, 4, 6]) {
        if (j < len || cost[a][j - len] >= cost[i][j]) continue;
        if (heard
            .sublist(j - len, j)
            .every((p) => p.sound == ref[i - 1] && p.confidence >= .6)) {
          variant[(i, j)] = len;
          cost[i][j] = cost[a][j - len];
        }
      }
    }
  }
  if (cost[n][m] > .48 * math.max(n, m)) return null;
  final words = List.generate(ends.length, (_) => WordGrade());
  final flags = List<bool?>.filled(n, true);
  int owner(int k) => ends.indexWhere((e) => e > k);
  void add(int k, String expected, Phone? actual) {
    final w = words[owner(k)];
    w.count++;
    if (actual != null && actual.confidence < .6) {
      flags[k] = null;
      w.unclear++;
    } else if (actual != null && actual.sound == expected) {
      w.agree++;
    } else {
      if (flags[k] != null) flags[k] = false;
      w.changes.add((expected, actual?.sound ?? ''));
    }
  }

  int i = n, j = m;
  while (i > 0 || j > 0) {
    final len = variant[(i, j)];
    if (len != null) {
      final a = pause[i]!;
      for (int k = a; k < i; k++) {
        add(k, ref[k], Phone(ref[k], 1));
      }
      i = a;
      j -= len;
    } else if (i > 0 &&
        j > 0 &&
        cost[i][j] ==
            cost[i - 1][j - 1] + (ref[i - 1] == heard[j - 1].sound ? 0 : 1)) {
      i--;
      j--;
      add(i, ref[i], heard[j]);
    } else if (i > 0 && cost[i][j] == cost[i - 1][j] + 1) {
      i--;
      add(i, ref[i], null);
    } else {
      j--;
      final k = i > 0 && ref[i - 1] == heard[j].sound
          ? i - 1
          : math.min(i, n - 1);
      add(k, '', heard[j]);
    }
  }
  for (final r in rules) {
    final tag = ruleGroup(r[2]);
    if (tag == null) continue;
    final span = flags.sublist(r[0], r[1]);
    final word = words[owner(r[0])];
    word.rules.add((
      tag,
      span.contains(null) || word.agree == 0 ? null : !span.contains(false),
    ));
  }
  for (final w in words) {
    w.changes.setAll(0, w.changes.reversed.toList());
  }
  return SoundReport(words);
}

// Align an unfinished recording against the phrase. Once the audio window
// slides, the beginning may be any suffix of the already heard prefix.
// This cursor is only a visual hint and never contributes to the grade.
class LiveCursor {
  final String reference;
  final List<int> ends;
  LiveCursor(List target)
    : reference = target[0],
      ends = (target[1] as List).cast<int>();
  int position = 0;
  int get word => ends.indexWhere((end) => end >= math.max(1, position));

  int follow(List<Phone> phones, {required bool sliding}) {
    final sounds = phones.where((p) => p.confidence >= .52).toList();
    final m = sounds.length;
    if (m < 3 || m < phones.length * .55) return word;
    final n = reference.length;
    var row = List<int>.generate(
      n + 1,
      (i) => sliding ? math.max(0, i - position) : i,
    );
    for (final phone in sounds) {
      final next = <int>[row.first + 1];
      for (int i = 1; i <= n; i++) {
        next.add(
          math.min(
            row[i - 1] + (reference[i - 1] == phone.sound ? 0 : 1),
            1 + math.min(row[i], next.last),
          ),
        );
      }
      row = next;
    }
    var best = 0;
    for (int i = 1; i <= n; i++) {
      if (row[i] < row[best]) best = i;
    }
    if (best > position && row[best] <= m * .4) position = best;
    return word;
  }
}

// The cursor is a (verse, word) pair, independent of the eight-word
// exercise view. Align overlapping CTC windows with bounded look-behind.
typedef FlowPoint = (int, int);

enum MatchBand {
  veryGreen('>95%'),
  lightGreen('85–95%'),
  orange('60–84%'),
  lightRed('45–59%'),
  red('20–44%'),
  clearRed('<20%');

  final String label;
  const MatchBand(this.label);
}

MatchBand matchBand(num score) => switch (score) {
  > 95 => MatchBand.veryGreen,
  >= 85 => MatchBand.lightGreen,
  >= 60 => MatchBand.orange,
  >= 45 => MatchBand.lightRed,
  >= 20 => MatchBand.red,
  _ => MatchBand.clearRed,
};

class RecitationFlow {
  final scores = <FlowPoint, int>{};
  bool changed = false;
  final List verses;
  FlowPoint origin;
  FlowPoint current;
  int inside = 0;
  // Sustained words can outlast the rolling audio window. Carry forward
  // only the matched phone offsets of the unfinished word.
  final Set<int> _prefix = {};
  FlowPoint? suspect;
  bool _awaitingContext = false;
  bool mistake = false, finished = false;
  final bool stopOnMistake;
  RecitationFlow(this.verses, this.origin, {this.stopOnMistake = false})
    : current = origin;

  FlowPoint? step(FlowPoint p, int direction) {
    final (id, word) = p;
    if (direction < 0) {
      if (word > 0) return (id, word - 1);
      if (id == 1) return null;
      return (id - 1, (verses[id - 2][1] as List).length - 1);
    }
    if (word + 1 < (verses[id - 1][1] as List).length) return (id, word + 1);
    return id == verses.length ? null : (id + 1, 0);
  }

  // Match the newest audio backwards. A free start on the reversed text
  // allows an unfinished final word. Compare only real word boundaries at
  // the other end, so stale audio before a gap cannot grade skipped words.
  // Return true both for a confirmed move and for an ambiguous match.
  // The latter must not fall through to the less selective local alignment.
  bool _handleGap(List<Phone> heard, List<FlowPoint> visible) {
    if (visible.isEmpty || heard.length < 6) return false;
    final ref = StringBuffer();
    final offsets = <int, FlowPoint>{};
    for (final point in visible) {
      final (id, word) = point;
      final row = verses[id - 1];
      final ends = row[1] as List;
      if (word >= ends.length) continue;
      offsets[ref.length] = point;
      ref.write(
        (row[0] as String).substring(
          word == 0 ? 0 : ends[word - 1],
          ends[word],
        ),
      );
    }
    final text = ref.toString();
    final n = text.length;
    var prev = List.filled(n + 1, 0), next = List.filled(n + 1, 0);
    int best = 0, length = 0;
    FlowPoint? start;
    bool ambiguous = false;
    int runnerUp = -1;
    for (int j = 1; j <= math.min(heard.length, 40); j++) {
      final sound = heard[heard.length - j].sound;
      next[0] = j;
      for (int i = 1; i <= n; i++) {
        next[i] = math.min(
          prev[i - 1] + (sound == text[n - i] ? 0 : 1),
          1 + math.min(next[i - 1], prev[i]),
        );
      }
      final temp = prev;
      prev = next;
      next = temp;
      if (j < 6) continue;
      int lowest = n + j, second = lowest;
      for (final offset in offsets.keys) {
        final distance = prev[n - offset];
        if (distance < lowest) {
          second = lowest;
          lowest = distance;
        } else if (distance < second) {
          second = distance;
        }
      }
      for (final entry in offsets.entries) {
        final cost = prev[n - entry.key];
        if (cost > j ~/ 6 || (cost > 0 && j < 9)) continue;
        final quality = j - 3 * cost;
        if (quality > best) {
          best = quality;
          length = j;
          start = entry.value;
          ambiguous = false;
          runnerUp = second - cost;
        } else if (quality == best && start != entry.value) {
          ambiguous = true;
        }
      }
    }
    if (start == null) return false;
    // Even a one-phone difference can be recognition noise. Wait for
    // more context if two places explain the same audio nearly as well.
    if (ambiguous || runnerUp <= 1) return true;
    final match = RecitationFlow(verses, start);
    match.accept(heard.sublist(heard.length - length), sliding: false);
    if ((!match.changed && match.inside == 0) ||
        !visible.contains(match.current) ||
        (match.current == current && match.inside <= inside)) {
      return false;
    }
    // A new position needs two consecutive, well-supported words. Never
    // combine evidence across disconnected portions of the viewport.
    if (visible.length > 1 && match.current != current) {
      final last = visible.indexOf(match.current);
      final first = visible.indexOf(start);
      if (last <= first) return true;
      for (var i = first; i < last; i++) {
        if (step(visible[i], 1) != visible[i + 1]) return true;
      }
      final complete = match.scores.containsKey(match.current)
          ? last
          : last - 1;
      if (complete <= first ||
          (match.scores[visible[complete - 1]] ?? 0) < 70 ||
          (match.scores[visible[complete]] ?? 0) < 70) {
        return true;
      }
    }
    origin = start;
    current = match.current;
    inside = match.inside;
    _prefix
      ..clear()
      ..addAll(match._prefix);
    scores.addAll(match.scores);
    finished = match.finished;
    changed = true;
    return true;
  }

  void accept(
    List<Phone> heard, {
    required bool sliding,
    List<FlowPoint> Function()? visibleWords,
  }) {
    changed = false;
    if (mistake || finished || heard.length < 3) return;
    if (heard.where((p) => p.confidence > .6).length < heard.length * .62) {
      return;
    }
    var first = current;
    for (int k = 0; k < 10 && first != origin; k++) {
      first = step(first, -1)!;
    }
    final words = <FlowPoint>[];
    final ends = <int>[];
    var ref = '';
    int anchor = 0;
    FlowPoint? point = first;
    while (point != null && words.length < 24) {
      final (id, index) = point;
      final target = verses[id - 1];
      final bounds = target[1] as List;
      if (point == current) anchor = ref.length + inside;
      ref += (target[0] as String).substring(
        index == 0 ? 0 : bounds[index - 1],
        bounds[index],
      );
      ends.add(ref.length);
      words.add(point);
      point = step(point, 1);
    }
    final m = heard.length, n = ref.length;
    final costs = List.generate(m + 1, (j) => List.filled(n + 1, 0));
    for (int i = 1; i <= n; i++) {
      costs[0][i] = sliding ? math.max(0, i - anchor) : i;
    }
    for (int j = 1; j <= m; j++) {
      costs[j][0] = j;
      for (int i = 1; i <= n; i++) {
        costs[j][i] = math.min(
          costs[j - 1][i - 1] + (heard[j - 1].sound == ref[i - 1] ? 0 : 1),
          1 + math.min(costs[j - 1][i], costs[j][i - 1]),
        );
      }
    }
    int best = 0;
    for (int i = 1; i <= n; i++) {
      // A shorter held vowel can tie with dropping the last consonant.
      // Prefer an endpoint supported by the final observed phone.
      if (costs[m][i] < costs[m][best] ||
          (costs[m][i] == costs[m][best] &&
              heard.last.sound == ref[i - 1] &&
              (best == 0 || heard.last.sound != ref[best - 1]))) {
        best = i;
      }
    }
    if (!stopOnMistake &&
        visibleWords != null &&
        (_awaitingContext || best <= anchor || costs[m][best] > m * .24)) {
      final visible = visibleWords();
      if (_handleGap(heard, visible)) {
        _awaitingContext = !changed;
        return;
      }
      // Keep an unresolved tie across overlapping windows. A short, noisy
      // follow-up should not let the local matcher choose the nearer copy.
      if (_awaitingContext &&
          visible.isNotEmpty &&
          best > anchor &&
          best > ends[words.indexOf(current)]) {
        return;
      }
      _awaitingContext = costs[m][best] > m * .48;
    }
    final previous = words.indexOf(current);
    FlowPoint? candidate;
    if (costs[m][best] > m * .48) {
      // Unrelated, clearly voiced speech at the start of a prompt.
      // A poor alignment gives no reliable word position. Hold the last
      // detected word unless the user expressly requested guided retries.
      if (stopOnMistake &&
          !sliding &&
          m >= 7 &&
          best <= anchor + 2 &&
          costs[m][best] > m * .70) {
        final score = (100 * (m - costs[m][best]) / m).round();
        if (score < 30) {
          candidate = current;
          if (suspect == current) scores[current] = score;
        }
      }
    } else if (best >= anchor) {
      final errors = List.filled(words.length, 0);
      final observed = List.filled(words.length, false);
      final matches = List.generate(words.length, (_) => <int>{});
      int i = best, j = m;
      while (j > 0) {
        final word = ends.indexWhere((end) => end >= math.max(1, i));
        final sound = heard[j - 1];
        final same = i > 0 && sound.sound == ref[i - 1];
        if (i > 0 && costs[j][i] == costs[j - 1][i - 1] + (same ? 0 : 1)) {
          observed[word] = true;
          if (same) {
            matches[word].add(i - 1 - (word == 0 ? 0 : ends[word - 1]));
          } else if (sound.confidence > .78) {
            errors[word]++;
          }
          i--;
          j--;
        } else if (i > 0 && costs[j][i] == costs[j][i - 1] + 1) {
          errors[word]++;
          i--;
        } else {
          if (sound.confidence > .78) errors[word]++;
          j--;
        }
      }
      final last = ends.indexWhere((end) => end >= best);
      for (int k = math.max(0, previous - 1); k <= last; k++) {
        final start = k == 0 ? 0 : ends[k - 1];
        if (k == previous && i > start && i <= anchor) {
          matches[k].addAll(_prefix.where((offset) => offset < i - start));
        } else if (i > start) {
          continue;
        }
        if (best < ends[k] || (!stopOnMistake && !observed[k])) continue;
        final length = ends[k] - start;
        final score =
            (100 *
                    matches[k].length /
                    math.max(length, matches[k].length + errors[k]))
                .round();
        final key = words[k];
        if (stopOnMistake && score < 30) {
          candidate = key;
          if (suspect == key) scores[key] = score;
          break;
        }
        // Once past the word, a clipped window should not replace a better
        // alignment of the complete word.
        if (k < previous && (scores[key] ?? 0) >= score) continue;
        if (scores[key] != score) changed = true;
        scores[key] = score;
      }
      if (candidate == null && best > anchor && last >= previous) {
        changed = changed || current != words[last];
        _prefix
          ..clear()
          ..addAll(matches[last]);
        current = words[last];
        inside = best - (last == 0 ? 0 : ends[last - 1]);
        finished = best == n && point == null;
      }
    }
    if (candidate != null && suspect == candidate) {
      changed = true;
      current = candidate;
      mistake = true;
    }
    suspect = candidate;
  }
}
