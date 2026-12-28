import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'arabic_font.dart';
import 'corpus.dart';

class VerseFrame {
  const VerseFrame(
    this.arabic,
    this.translation,
    this.startMs, {
    this.second,
    this.verse,
  });
  final String? second;
  final Passage? verse;
  final String arabic, translation;
  final int startMs;
}

class VerseTimeline {
  VerseTimeline(this.frames, this.durationMs);
  final List<VerseFrame> frames;
  final int durationMs;

  int indexAt(Duration position) {
    final ms = position.inMilliseconds.clamp(0, durationMs);
    return frames.lastIndexWhere((frame) => frame.startMs <= ms);
  }

  static VerseTimeline join(List<VerseTimeline> parts) {
    var offset = 0;
    final lines = <VerseFrame>[];
    for (final part in parts) {
      for (final frame in part.frames) {
        lines.add(
          VerseFrame(
            frame.arabic,
            frame.translation,
            frame.startMs + offset,
            second: frame.second,
            verse: frame.verse,
          ),
        );
      }
      offset += part.durationMs;
    }
    return VerseTimeline(lines, offset);
  }

  static VerseTimeline build({
    required Passage verse,
    required int language,
    required String font,
    required double size,
    required int durationMs,
    List? timings,
    List<String>? translations,
  }) {
    final words = verse.text(2).trim().split(RegExp(r'\s+'));
    // The reader stores the chapter heading with verse one. EveryAyah
    // starts at the actual ayah, except in Al-Fatihah where it is verse 1.
    if (verse.number == 1 &&
        verse.chapter != 1 &&
        verse.chapter != 9 &&
        words.length > 4 &&
        words[3].contains('ٱلرَّحِيمِ')) {
      if (timings?.length == words.length) timings = timings!.sublist(4);
      words.removeRange(0, 4);
    }
    final translation =
        translations?.first ?? plainTranslation(verse, language);
    final breaks = _lineBreaks(words, font, size);
    final starts = _wordStarts(words.length, durationMs, timings);
    final frames = <VerseFrame>[];
    var first = 0;
    // Two languages share the same vertical space and change together.
    final other = translations != null && translations.length > 1
        ? translations[1]
        : null;
    final pages = other == null
        ? (translation.length / 110).ceil()
        : (math.max(translation.length, other.length) / 72).ceil();
    final captions = _captions(translation, breaks, words.length, pages);
    final second = other == null
        ? null
        : _captions(other, breaks, words.length, pages);
    for (final (index, end) in breaks.indexed) {
      frames.add(
        VerseFrame(
          words.sublist(first, end).join(' '),
          captions[index],
          starts[first],
          verse: verse,
          second: second?[index],
        ),
      );
      first = end;
    }
    return VerseTimeline(frames, durationMs);
  }
}

// Measure shaped words together so joining, diacritics and font fallback match
// the actual overlay. Never split a word, even when it needs scaling on its own.
List<int> _lineBreaks(List<String> words, String font, double size) {
  final painter = TextPainter(textDirection: TextDirection.rtl, maxLines: 1);
  bool fits(int start, int end) {
    painter.text = TextSpan(
      style: TextStyle(fontFamily: font, fontSize: size),
      children: readingSpans(font, words.sublist(start, end).join(' ')),
    );
    painter.layout();
    return painter.width <= 308;
  }

  try {
    final ends = <int>[];
    var first = 0;
    while (first < words.length) {
      var end = first + 1;
      while (end < words.length && fits(first, end + 1)) {
        end++;
      }
      if (end == words.length - 1 &&
          end - first >= 3 &&
          fits(end - 1, words.length)) {
        end--;
      }
      ends.add(end);
      first = end;
    }
    return ends;
  } finally {
    painter.dispose();
  }
}

String plainTranslation(Passage verse, int language) {
  final selected = verse.text(language == 1 ? 1 : 0);
  return cleanTranslation(selected.isEmpty ? verse.text(0) : selected);
}

String cleanTranslation(String text) {
  return text
      .split(RegExp(r'\n\s*\n'))
      .first
      .replaceAll(RegExp(r'\[\d+\]|\(\d+\)'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAllMapped(RegExp(r' ([.,;:!?])'), (m) => m[1]!)
      .trim();
}

final _punctuation = RegExp(r'''[.,;:!?،؛۔।…]["'”’)]?$''');

// Keep a short translation steady. Longer captions span multiple Arabic
// lines, with breaks near punctuation, not a word-for-word gloss.
List<String> _captions(
  String text,
  List<int> breaks,
  int total,
  int requestedPages,
) {
  final words = text.split(' ');
  final pages = math.min(
    math.min(words.length, breaks.length),
    math.max(1, requestedPages),
  );
  if (pages == 1) return List.filled(breaks.length, text);
  final result = <String>[];
  var start = 0;
  for (var page = 1; page <= pages; page++) {
    final endLine = (page * breaks.length / pages).round();
    var end = words.length;
    if (page < pages) {
      final high = words.length - (pages - page);
      final target = (breaks[endLine - 1] * words.length / total).round().clamp(
        start + 1,
        high,
      );
      end = target;
      final reach = (words.length ~/ pages ~/ 3).clamp(1, 6);
      for (final delta in [0, -1, 1, -2, 2, -3, 3, -4, 4, -5, 5, -6, 6]) {
        if (delta.abs() > reach) break;
        final i = target + delta;
        if (i > start + 1 && i <= high && _punctuation.hasMatch(words[i - 1])) {
          end = i;
          break;
        }
      }
    }
    result.addAll(
      List.filled(endLine - result.length, words.sublist(start, end).join(' ')),
    );
    start = end;
  }
  return result;
}

// Anchor line changes to verified word starts. Interpolate missing spans,
// including the whole recording when this reciter has no alignment data.
List<int> _wordStarts(int count, int durationMs, List? timings) {
  final times = List.filled(count + 1, 0);
  var previous = 0;
  for (var i = 1; i <= count; i++) {
    final span = i < count && timings?.length == count
        ? timings![i] as List?
        : null;
    final time = i == count ? durationMs : span?.first as int?;
    if (time == null ||
        time - times[previous] < i - previous ||
        durationMs - time < count - i) {
      continue;
    }
    for (var j = previous + 1; j <= i; j++) {
      times[j] =
          times[previous] +
          ((time - times[previous]) * (j - previous) / (i - previous)).round();
    }
    previous = i;
  }
  return times;
}
