import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/mentions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Annotated proper names in three languages, repetitions and scope',
    () async {
      final index = await MentionIndex.load();
      final mary = index.count('How many times maryam mentioned in quran?')!;
      expect(mary.total, 34);
      expect(mary.refs, hasLength(31));
      for (final variant in ['Mary', 'Mariam', 'مريم', 'Maryam']) {
        expect(
          index
              .count('How many times is $variant mentioned in the Quran?')
              ?.refs,
          mary.refs,
        );
      }
      expect(index.count('كم مرة ذكرت مريم في القرآن؟')?.refs, mary.refs);
      for (final pair in [
        ('Musa', 'Moses'),
        ('Yusuf', 'Joseph'),
        ('Ibrāhīm', 'Abraham'),
      ]) {
        final actual = index.count(
          'How often is ${pair.$1} mentioned in the Quran?',
        );
        expect(actual, isNotNull, reason: pair.$1);
        expect(
          actual!.refs,
          index.count('How often is ${pair.$2} mentioned in the Quran?')!.refs,
        );
      }
      for (final (q, n) in [
        ('How many times Adam Mentioned in quran', 25),
        ('كم مرة ذكر موسى في القرآن؟', 136),
        ('How often is Mary mentioned in the Quran?', 34),
        ('How many times is Jesus mentioned in the Quran?', 25),
        ('ഖുർആനിൽ ആദം എത്ര തവണ പരാമർശിച്ചിട്ടുണ്ട്?', 25),
      ]) {
        final result = index.count(q);
        expect(result?.total, n, reason: q);
        expect(result!.refs.toSet(), hasLength(result.refs.length));
      }
      for (final q in [
        'How many times is Adam mentioned in hadith?',
        'How many times is Adam mentioned in Surah Al-Baqarah?',
        'How many times were the children of Adam mentioned in Quran?',
        'How many times are Jesus and Mary mentioned in Quran?',
        'Tell me about Adam',
      ]) {
        expect(index.count(q), isNull, reason: q);
      }
    },
  );
}
