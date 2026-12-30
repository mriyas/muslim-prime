import 'dart:convert';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/generated/app_localizations.dart';

// Enum names are also storage keys, independent of the interface language.
enum Dhikr {
  subhan('سُبْحَانَ اللَّهِ', 'SubhanAllah', 33),
  hamd('الْحَمْدُ لِلَّهِ', 'Alhamdulillah', 33),
  takbir('اللَّهُ أَكْبَرُ', 'Allahu Akbar', 33),
  istighfar(
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    'Astaghfirullāha wa atūbu ilayh',
    100,
  ),
  salawat(
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'Allāhumma ṣalli wa sallim ‘alā nabiyyinā Muḥammad',
    0,
  ),
  praise('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'SubḥānAllāhi wa biḥamdih', 100),
  tahlil('لَا إِلَهَ إِلَّا اللَّهُ', 'Lā ilāha illallāh', 0),
  oneness(
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    'Lā ilāha illallāhu waḥdahu lā sharīka lah, lahu l-mulku wa lahu l-ḥamd, wa huwa ‘alā kulli shay’in qadīr',
    100,
  ),
  hawqala(
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'Lā ḥawla wa lā quwwata illā billāh',
    0,
  ),
  beloved(
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'SubḥānAllāhi wa biḥamdih, subḥānAllāhil-‘Aẓīm',
    0,
  ),
  four(
    'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
    'SubḥānAllāh, wal-ḥamdu lillāh, wa lā ilāha illallāh, wallāhu akbar',
    0,
  ),
  repentance(
    'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الْغَفُورُ',
    'Rabbighfir lī wa tub ‘alayya, innaka antat-Tawwābul-Ghafūr',
    100,
  ),
  yunus(
    'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    'Lā ilāha illā anta subḥānaka innī kuntu minaẓ-ẓālimīn',
    0,
  ),
  trust(
    'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
    'Ḥasbiyallāhu lā ilāha illā huwa, ‘alayhi tawakkaltu wa huwa Rabbul-‘Arshil-‘Aẓīm',
    0,
  ),
  creation(
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ',
    'SubḥānAllāhi wa biḥamdih, ‘adada khalqih, wa riḍā nafsih, wa zinata ‘arshih, wa midāda kalimātih',
    3,
  ),
  pardon(
    'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
    'Allāhumma innaka ‘afuwwun tuḥibbul-‘afwa fa‘fu ‘annī',
    0,
  );

  const Dhikr(this.arabic, this.latin, this.goal);
  final String arabic, latin;
  final int goal;

  String meaning(AppLocalizations s) => switch (this) {
    subhan => s.tasSubhan,
    hamd => s.tasHamd,
    takbir => s.tasTakbir,
    istighfar => s.tasForgiveness,
    salawat => s.tasBlessings,
    praise => s.tasPraise,
    tahlil => s.tasTahlil,
    oneness => s.tasOneness,
    hawqala => s.tasStrength,
    beloved => s.tasBeloved,
    four => '${s.tasSubhan}. ${s.tasHamd}. ${s.tasTahlil}. ${s.tasTakbir}.',
    repentance => s.tasRepentance,
    yunus => s.tasYunus,
    trust => s.tasTrust,
    creation => s.tasCreation,
    pardon => s.tasPardon,
  };
}

enum TasbeehSequence {
  // Muslim 597a, Muslim 596a, Abu Dawud 5065, Bukhari 6318.
  salah([
    (Dhikr.subhan, 33),
    (Dhikr.hamd, 33),
    (Dhikr.takbir, 33),
    (Dhikr.oneness, 1),
  ]),
  salah34([(Dhikr.subhan, 33), (Dhikr.hamd, 33), (Dhikr.takbir, 34)]),
  salah10([(Dhikr.subhan, 10), (Dhikr.hamd, 10), (Dhikr.takbir, 10)]),
  sleep([(Dhikr.subhan, 33), (Dhikr.hamd, 33), (Dhikr.takbir, 34)]),
  morning([(Dhikr.oneness, 10), (Dhikr.praise, 100), (Dhikr.istighfar, 100)]);

  const TasbeehSequence(this.steps);
  final List<(Dhikr, int)> steps;
  String get pattern => steps.map((step) => step.$2).join(' · ');
  int get total => steps.fold(0, (sum, step) => sum + step.$2);
  String title(AppLocalizations s) => switch (this) {
    sleep => s.tasSleep,
    morning => s.devotionsMorningAndEvening,
    _ => s.tasSalah,
  };
}

int tasbeehDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

Map<String, int> _numbers(Object? data) => {
  if (data is Map)
    for (final entry in data.entries)
      if (entry.value is int && entry.value >= 0)
        entry.key as String: entry.value as int,
};

class _Day {
  final Map<String, int> phrases, undoable;
  _Day([Map? data])
    : phrases = _numbers(data?['phrases']),
      undoable = _numbers(data?['undoable']);
  Map<String, Object> toJson() => {'phrases': phrases, 'undoable': undoable};
}

/// Each counter has its own position. A guided position is the number of
/// recitations across all its steps, so undo can cross a phrase boundary.
class Tasbeeh {
  static const storageKey = 'tasbeeh.v1';
  static const free = 'free';
  static const maxGoal = 999999;
  final SharedPreferences _prefs;
  final _days = <int, _Day>{};
  final custom = <String, String>{};
  final _counts = <String, int>{}, _goals = <String, int>{};
  final _completed = <String, int>{};
  String selected = TasbeehSequence.salah.name;
  bool sound = false, vibration = true;
  int lifetime = 0, dailyGoal = 100;
  String? dailyPhrase;
  int _serial = 0;

  Tasbeeh(this._prefs) {
    final raw = _prefs.get(storageKey);
    if (raw is String) {
      try {
        final data = jsonDecode(raw);
        if (data is Map<String, dynamic>) {
          _restore(data);
          return;
        }
      } on FormatException {
        // Fall back to the previous version's running count.
      }
    }
    if (_prefs.containsKey('count') || _prefs.containsKey('goal')) {
      selected = free;
      lifetime = _counts[free] = math.max(0, _prefs.getInt('count') ?? 0);
      _goals[free] = (_prefs.getInt('goal') ?? 33).clamp(0, maxGoal);
    }
  }

  void _restore(Map<String, dynamic> data) {
    final fields = _numbers(data);
    lifetime = fields['lifetime'] ?? 0;
    dailyGoal = (fields['dailyGoal'] ?? 100).clamp(0, maxGoal);
    _serial = fields['serial'] ?? 0;
    sound = data['sound'] == true;
    vibration = data['vibration'] != false;
    _counts.addAll(_numbers(data['counts']));
    _goals.addAll(_numbers(data['goals']));
    _completed.addAll(_numbers(data['completed']));
    if (data['custom'] case final Map entries) {
      for (final item in entries.entries) {
        if (item.value is String) custom[item.key] = item.value;
      }
    }
    if (data['days'] case final Map days) {
      for (final item in days.entries) {
        final date = int.tryParse(item.key);
        if (date != null && item.value is Map) _days[date] = _Day(item.value);
      }
    }
    if (singles.contains(data['dailyPhrase'])) {
      dailyPhrase = data['dailyPhrase'];
    }
    for (final sequence in TasbeehSequence.values) {
      if (countFor(sequence.name) > sequence.total) {
        _counts[sequence.name] = sequence.total;
      }
    }
    if (singles.contains(data['selected']) ||
        TasbeehSequence.values.any((s) => s.name == data['selected'])) {
      selected = data['selected'];
    }
  }

  Future<bool> save() => _prefs.setString(
    storageKey,
    jsonEncode({
      'selected': selected,
      'counts': _counts,
      'goals': _goals,
      'completed': _completed,
      'lifetime': lifetime,
      'dailyGoal': dailyGoal,
      'dailyPhrase': dailyPhrase,
      'sound': sound,
      'vibration': vibration,
      'custom': custom,
      'serial': _serial,
      'days': _days.map((day, value) => MapEntry('$day', value)),
    }),
  );

  Iterable<String> get singles => [
    free,
    ...Dhikr.values.map((d) => d.name),
    ...custom.keys,
  ];
  TasbeehSequence? get sequence =>
      TasbeehSequence.values.where((s) => s.name == selected).firstOrNull;
  int countFor(String key) => _counts[key] ?? 0;
  int get count => countFor(selected);
  int get completed => _completed.values.fold(0, (a, b) => a + b);
  int goalFor(String key) =>
      (_goals[key] ??
              Dhikr.values.where((d) => d.name == key).firstOrNull?.goal ??
              33)
          .clamp(0, maxGoal);
  void setGoal(int goal) {
    if (sequence == null) _goals[selected] = goal.clamp(0, maxGoal);
  }

  void addPhrase(String text, int goal) {
    if (text.trim().isEmpty || custom.length >= 20) return;
    selected = 'personal${++_serial}';
    custom[selected] = text.trim();
    setGoal(goal);
  }

  void removePhrase(String id) {
    if (custom.remove(id) == null) return;
    if (dailyPhrase == id) dailyPhrase = null;
    if (selected == id) selected = free;
    _goals.remove(id);
    _counts.remove(id);
    for (final day in _days.values) {
      day.undoable.remove(id);
    }
  }

  bool get finished => count == sequence?.total;
  int get step {
    final steps = sequence?.steps;
    if (steps == null) return 0;
    var remaining = count;
    for (var i = 0; i < steps.length - 1; i++) {
      remaining -= steps[i].$2;
      if (remaining < 0) return i;
    }
    return steps.length - 1;
  }

  Dhikr? get phrase =>
      sequence?.steps[step].$1 ??
      Dhikr.values.where((d) => d.name == selected).firstOrNull;
  int get goal => sequence?.steps[step].$2 ?? goalFor(selected);
  int get round => goal == 0 || count == 0 ? 1 : (count - 1) ~/ goal + 1;
  int get progress {
    final guided = sequence;
    if (guided == null) return count - (round - 1) * goal;
    return count -
        guided.steps.take(step).fold<int>(0, (sum, part) => sum + part.$2);
  }

  int dayCount(int date, [String? phrase]) {
    final entries = _days[date]?.phrases;
    if (entries == null) return 0;
    return phrase == null
        ? entries.values.fold(0, (a, b) => a + b)
        : entries[phrase] ?? 0;
  }

  int get today => tasbeehDay(clock.now());
  int get dailyProgress => dayCount(today, dailyPhrase);

  /// Returns true at the last bead of a phrase or round.
  bool increment() {
    if (finished) return false;
    final date = today;
    _days.removeWhere((key, _) => key < date - 29);
    final day = _days.putIfAbsent(date, _Day.new);
    final key = phrase?.name ?? selected;
    final boundary = progress + 1 == goal || goal == 1;
    day.phrases[key] = (day.phrases[key] ?? 0) + 1;
    day.undoable[selected] = (day.undoable[selected] ?? 0) + 1;
    lifetime++;
    _counts[selected] = count + 1;
    if (finished) _completed[selected] = (_completed[selected] ?? 0) + 1;
    return boundary;
  }

  void undo() {
    if (count == 0) return;
    if (finished) {
      _completed[selected] = math.max(0, (_completed[selected] ?? 0) - 1);
    }
    _counts[selected] = count - 1;
    lifetime = math.max(0, lifetime - 1);
    // Use the phrase *after* stepping back. Only adjust the day on which
    // this session recorded the tap, even if the app was closed overnight.
    final key = phrase?.name ?? selected;
    for (final day in _days.values.toList().reversed) {
      if ((day.undoable[selected] ?? 0) == 0) continue;
      day.undoable[selected] = day.undoable[selected]! - 1;
      day.phrases[key] = math.max(0, (day.phrases[key] ?? 0) - 1);
      break;
    }
  }

  void reset() {
    _counts.remove(selected);
    for (final day in _days.values) {
      day.undoable.remove(selected);
    }
  }
}
