import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'challenge_questions.dart';

int challengeDay(DateTime instant) =>
    instant.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

const challengeLength = 10;

/// Only the first round writes to preferences. A practice round is kept in
/// memory, so neither leaving early nor replaying changes the day's record.
class ChallengeRound {
  final int day;
  final AppLanguage language;
  final SharedPreferences? _store;
  final List<int> _answers;
  int? _hint;
  late final List<ChallengeQuestion> _items = challengeQuestions(
    day,
    language,
    textOnly: _store?.getBool('$_key.text') ?? false,
  );

  ChallengeRound(this.day, this.language, [this._store])
    : _answers = savedAnswers(_store, day),
      _hint = _store?.getInt('challenge.$day.hint');

  static List<int> savedAnswers(SharedPreferences? prefs, int day) {
    final values = prefs?.getStringList('challenge.$day') ?? [];
    if (values.length > challengeLength) return [];
    final answers = <int>[];
    for (final value in values) {
      final index = int.tryParse(value);
      if (index == null || index < 0 || index > 3) return [];
      answers.add(index);
    }
    return answers;
  }

  String get _key => 'challenge.$day';
  bool get practice => _store == null;
  int get answered => _answers.length;
  int get score => _answers.where((v) => v == 0).length;
  bool get finished => answered == challengeLength;
  ChallengeQuestion question(int index) => _items[index];
  int? answerAt(int index) => index < answered ? _answers[index] : null;
  bool get hintAvailable => _hint == null;

  late final int _previousDays = _countPreviousDays();
  int get streak => _previousDays + (finished && !practice ? 1 : 0);

  int _countPreviousDays() {
    var count = 0;
    while (savedAnswers(_store, day - count - 1).length == challengeLength) {
      count++;
    }
    return count;
  }

  List<int> order(int index) {
    final length = question(index).choices.length;
    final random = Random(day * challengeLength + index);
    final order = List.generate(length, (i) => i)..shuffle(random);
    if (_hint == index && length == 4) {
      final keep = random.nextInt(3) + 1;
      order.removeWhere((v) => v != 0 && v != keep);
    }
    return order;
  }

  void useHint(int index) {
    if (!hintAvailable ||
        index != answered ||
        finished ||
        question(index).choices.length != 4) {
      return;
    }
    _hint = index;
    _store?.setInt('$_key.hint', index);
  }

  void useTextQuestion(int index) {
    if (index != answered || finished || question(index).voice == null) return;
    _items[index] = challengeQuestions(day, language, textOnly: true)[index];
    _store?.setBool('$_key.text', true);
  }

  void answer(int index, int value) {
    if (index != answered || finished || !order(index).contains(value)) return;
    _answers.add(value);
    _store?.setStringList(_key, _answers.map((v) => '$v').toList());
  }
}
