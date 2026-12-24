import 'corpus.dart';
import 'lessons.dart';

String speechKey(String text) =>
    normalized(text)
        .replaceAll(RegExp('[^ء-ي]'), '')
        .replaceAll('الرحمان', 'الرحمن')
        .replaceAll('الصلوة', 'الصلاة')
        .replaceAll('الزكوة', 'الزكاة')
        .replaceAll('الحيوة', 'الحياة');

List<String> spokenWords(String line) => line
    .split(RegExp(r'[\s،,.؟!]+'))
    .where((s) => speechKey(s).isNotEmpty)
    .toList();

class WordCheck {
  final Set<int> matched, extra;
  WordCheck(this.matched, this.extra);
}

// Longest ordered match keeps a repeated or skipped word from shifting the rest.
WordCheck compareWords(List<String> words, List<String> heard) {
  final a = words.map(speechKey).toList(), b = heard.map(speechKey).toList();
  // A superscript alif in Uthmani spelling can be written as a full alif
  // or omitted in a modern Arabic transcript.
  final expanded = words.map((s) => speechKey(s.replaceAll('ٰ', 'ا'))).toList();
  bool equal(int i, int j) => a[i] == b[j] || expanded[i] == b[j];
  final lengths = List.generate(
    a.length + 1,
    (_) => List.filled(b.length + 1, 0),
  );
  for (int i = 1; i <= a.length; i++) {
    for (int j = 1; j <= b.length; j++) {
      final up = lengths[i - 1][j], left = lengths[i][j - 1];
      lengths[i][j] = equal(i - 1, j - 1)
          ? 1 + lengths[i - 1][j - 1]
          : up > left
          ? up
          : left;
    }
  }
  int i = a.length, j = b.length;
  final found = <int>{}, extra = Set.of(List.generate(j, (k) => k));
  while (i > 0 && j > 0) {
    if (equal(i - 1, j - 1)) {
      found.add(--i);
      extra.remove(--j);
    } else if (lengths[i - 1][j] > lengths[i][j - 1]) {
      i--;
    } else {
      j--;
    }
  }
  return WordCheck(found, extra);
}

List<Lesson> tutorPlan(
  int track,
  Set<String> completed,
  List<String> review,
  List<String> recent,
) {
  final pool = lessons.where((l) => l.track == track).toList();
  int priority(Lesson l) {
    if (review.contains(l.id)) return review.indexOf(l.id);
    if (!completed.contains(l.id)) return 100;
    return 200 + recent.indexOf(l.id);
  }

  pool.sort((a, b) {
    final diff = priority(a) - priority(b);
    return diff != 0 ? diff : lessons.indexOf(a) - lessons.indexOf(b);
  });
  return pool;
}
