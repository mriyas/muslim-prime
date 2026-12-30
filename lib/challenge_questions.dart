import 'dart:math';

import 'app_language.dart';
import 'challenge_verses.dart';
import 'corpus.dart' show arabicNames;
import 'quran_data.dart' show surahTitles;
import 'recitation.dart' show ayah, reciters, surah;

/// Chapter zero refers to a report in the bundled HadeethEnc library.
typedef ChallengeSource = (int chapter, int number);

class ChallengeQuestion {
  final String topic, prompt;
  final String? sample;
  final List<String> choices;
  final ChallengeSource source;
  final int? end, voice;
  final bool arabicChoices;

  // Store answers by their original index (0 is correct), independently of the
  // display order. Switching the interface language preserves a saved round.
  ChallengeQuestion(
    this.topic,
    this.prompt,
    this.choices,
    this.source, {
    this.sample,
    this.end,
    this.voice,
    this.arabicChoices = false,
  });

  String get citation {
    final (chapter, number) = source;
    if (chapter == 0) return 'HadeethEnc #$number';
    return '${surahTitles[chapter - 1]} $chapter:$number${end == null ? '' : '–$end'}';
  }
}

/// Draw one question from each topic. Rotate through the entire pool for a
/// topic before reusing it. Randomness is seeded only by the UTC day, never
/// the clock time, UI language, progress or the device.
List<ChallengeQuestion> challengeQuestions(
  int day,
  AppLanguage language, {
  bool textOnly = false,
}) {
  final s = language.strings;
  final rtl = language == AppLanguage.arabic || language == AppLanguage.urdu;
  final random = Random(day);
  final titles = rtl ? (arabicNames.split(' ')..[2] = 'آل عمران') : surahTitles;
  String name(String latin, String arabic) => rtl ? arabic : latin;
  List<String> choices(String answer, Iterable<String> pool) {
    final others = pool.where((item) => item != answer).toList()
      ..shuffle(random);
    return [answer, ...others.take(3)];
  }

  List<String> chapters(int n) => choices(titles[n - 1], titles);
  final verseIndex = day * 31 % challengeVerses.length;
  final (id, verse, _) = challengeVerses[verseIndex];
  final sequence = (verseIndex + 37) % challengeVerses.length;
  final (first, before, after) = challengeVerses[sequence];
  final next = day.isEven;
  final sequenceOptions = choices(next ? after : before, [
    for (final (start, a, b) in challengeVerses)
      if (start != id && start != first) next ? b : a,
  ]);

  final prophets = [
    (s.challengeCradle, name('Isa', 'عيسى'), (19, 29), 34),
    (s.challengeArk, name('Nuh', 'نوح'), (11, 36), 38),
    (s.challengeFish, name('Yunus', 'يونس'), (37, 139), 142),
    (s.challengeStaff, name('Musa', 'موسى'), (20, 17), 20),
    (s.challengeAnt, name('Sulayman', 'سليمان'), (27, 18), 19),
    (s.challengeStars, name('Yusuf', 'يوسف'), (12, 4), null),
    (s.challengeFire, name('Ibrahim', 'إبراهيم'), (21, 69), null),
    (s.challengeIron, name('Dawud', 'داود'), (34, 10), null),
    (s.challengeNamesTaught, name('Adam', 'آدم'), (2, 31), null),
    (s.challengeBrother, name('Harun', 'هارون'), (20, 29), 30),
    (s.challengeFoundations, name('Ismail', 'إسماعيل'), (2, 127), null),
    (s.challengeGuardian, name('Zakariyya', 'زكريا'), (3, 37), null),
  ];
  final (story, prophet, passage, last) = prophets[day % prophets.length];
  final names = [
    ('الْعَلِيّ', 'Al-Aliyy', s.challengeExalted, (2, 255)),
    ('الْعَلِيم', 'Al-Alim', s.challengeKnowing, (2, 32)),
    ('السَّمِيع', 'As-Sami‘', s.challengeHearing, (42, 11)),
    ('الْبَصِير', 'Al-Basir', s.challengeSeeing, (42, 11)),
    ('الْغَفُور', 'Al-Ghafur', s.challengeForgiving, (39, 53)),
    ('الْحَكِيم', 'Al-Hakim', s.challengeWise, (2, 32)),
    ('الرَّزَّاق', 'Ar-Razzaq', s.challengeProvider, (51, 58)),
    ('الْخَالِق', 'Al-Khaliq', s.challengeCreator, (59, 24)),
    ('الْحَيّ', 'Al-Hayy', s.challengeLiving, (2, 255)),
    ('الْأَوَّل', 'Al-Awwal', s.challengeFirst, (57, 3)),
    ('الْآخِر', 'Al-Akhir', s.challengeLast, (57, 3)),
    ('الْوَدُود', 'Al-Wadud', s.challengeLoving, (85, 14)),
    ('الْمَلِك', 'Al-Malik', s.challengeKing, (59, 23)),
    ('الْكَرِيم', 'Al-Karim', s.challengeGenerous, (82, 6)),
    ('السَّلَام', 'As-Salam', s.challengePeace, (59, 23)),
    ('الْقَوِيّ', 'Al-Qawiyy', s.challengeStrong, (22, 40)),
  ];
  final (arabic, latin, meaning, ref) = names[day * 7 % names.length];
  final pillars = [
    s.challengeShahada,
    s.challengeSalah,
    s.ramadanZakat,
    s.ramadanFasting,
    s.journeyHajj,
  ];
  final prayers = [
    s.ramadanFajr,
    s.prayerDhuhr,
    s.prayerAsr,
    s.prayerMaghrib,
    s.prayerIsha,
  ];
  final worship = [
    (s.challengeFirstPillar, choices(pillars[0], pillars), (0, 66512)),
    (s.challengeObligatory, ['5', '3', '4', '6'], (0, 4968)),
    (
      s.challengeNoWater,
      [s.worshipTayammum, s.fiqhWudu, s.fiqhGhusl, s.pilgrimageTawaf],
      (5, 6),
    ),
    (s.challengePrayerPillar, choices(pillars[1], pillars), (22, 77)),
    (s.challengeHowMany, ['5', '4', '6', '7'], (0, 66512)),
    (s.challengeSleep, choices(prayers.first, prayers), (0, 10616)),
    (s.challengeCharityPillar, choices(pillars[2], pillars), (9, 60)),
    (
      s.challengeFriday,
      [s.prayerJumuAh, s.prayerWitr, s.prayerTaraweeh, s.prayerTahajjud],
      (62, 9),
    ),
    (s.challengeTravelPillar, choices(pillars[4], pillars), (3, 97)),
    (s.challengeFastingPillar, choices(pillars[3], pillars), (2, 187)),
  ];
  final battles = [
    name('Badr', 'بدر'),
    name('Hunayn', 'حنين'),
    name('Uhud', 'أحد'),
    name('Khaybar', 'خيبر'),
  ];
  final life = [
    (
      s.challengeConduct,
      [
        s.challengeCharacter,
        s.challengeVoiceQuality,
        s.challengeStrength,
        s.challengeSpeed,
      ],
      (68, 4),
    ),
    (s.challengeBadr, choices(battles.first, battles), (3, 123)),
    (s.challengeCave, chapters(9), (9, 40)),
    (s.challengeRevelation, chapters(96), (96, 1)),
    (
      s.challengeNightJourney,
      [
        name('Al-Aqsa', 'المسجد الأقصى'),
        name('Quba', 'مسجد قباء'),
        name('Mina', 'منى'),
        name('Arafat', 'عرفات'),
      ],
      (17, 1),
    ),
    (s.challengePledge, chapters(48), (48, 18)),
    (s.challengeHunayn, choices(battles[1], battles), (9, 25)),
    (s.challengeOrphan, chapters(93), (93, 6)),
    (s.challengeSeal, chapters(33), (33, 40)),
    (s.challengeMercy, chapters(21), (21, 107)),
  ];
  final family = [
    s.challengeMother,
    s.challengeFather,
    s.challengeGuest,
    s.challengeNeighbour,
  ];
  final virtues = [
    s.challengePurity,
    s.challengePatience,
    s.ramadanCharity,
    s.challengeSalah,
  ];
  final reports = [
    (
      s.challengeScale,
      [
        'سُبْحَانَ اللَّهِ الْعَظِيمِ\nسُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
        'الْحَمْدُ لِلَّهِ\nاللَّهُ أَكْبَرُ',
        'أَسْتَغْفِرُ اللَّهَ\nأَتُوبُ إِلَيْهِ',
        'بِسْمِ اللَّهِ\nتَوَكَّلْتُ عَلَى اللَّهِ',
      ],
      (0, 5507),
    ),
    (s.challengeGoodCompany, family, (0, 4182)),
    (s.challengeHalfFaith, virtues, (0, 66526)),
    (s.challengeRiver, ['5', '2', '3', '4'], (0, 4968)),
    (s.challengeFridayFajr, chapters(32), (0, 5320)),
    (s.challengeProof, choices(s.ramadanCharity, virtues), (0, 66526)),
    (s.challengeJibril, choices(s.challengeNeighbour, family), (0, 4965)),
    (s.challengeIftarJoy, ['2', '3', '4', '5'], (0, 3546)),
    (s.challengeLight, choices(s.challengeSalah, virtues), (0, 66526)),
    (
      s.challengeGoodDeed,
      [s.ramadanCharity, s.ramadanFasting, s.pilgrimageTawaf, s.fiqhWudu],
      (0, 5346),
    ),
  ];

  final words = [
    ('شَمْس', s.challengeSun, (91, 1)),
    ('قَمَر', s.challengeMoon, (91, 2)),
    ('لَيْل', s.challengeNight, (92, 1)),
    ('نَهَار', s.challengeDaylight, (92, 2)),
    ('أَرْض', s.challengeEarth, (88, 20)),
    ('سَمَاء', s.challengeSky, (88, 18)),
    ('مَاء', s.challengeWater, (78, 14)),
    ('جِبَال', s.challengeMountains, (78, 7)),
    ('قَلَم', s.challengePen, (96, 4)),
    ('كِتَاب', s.challengeBook, (2, 2)),
    ('قَلْب', s.challengeHeart, (26, 89)),
    ('عَيْنَيْن', s.challengeEyes, (90, 8)),
    ('تِين', s.challengeFig, (95, 1)),
    ('زَيْتُون', s.challengeOlive, (95, 1)),
    ('نَجْم', s.challengeStar, (53, 1)),
    ('بَحْر', s.challengeSea, (26, 63)),
    ('فِيل', s.challengeElephant, (105, 1)),
    ('طَيْر', s.challengeBirds, (105, 3)),
    ('بَيْت', s.challengeHouse, (106, 3)),
    ('صِرَاط', s.challengeRoad, (1, 6)),
  ];
  final (word, translation, location) = words[day * 3 % words.length];
  // In Arabic test recall of the ayah instead of translating into Arabic.
  final recall = language == AppLanguage.arabic;
  final wordPool = words.where((w) => w.$3 != location);
  final wordQuestion = ChallengeQuestion(
    s.challengeWords,
    recall
        ? s.challengeWordAt(
            '${titles[location.$1 - 1]} ${location.$1}:${location.$2}',
          )
        : s.challengeMeaning,
    choices(
      recall ? word : translation,
      wordPool.map((w) => recall ? w.$1 : w.$2),
    ),
    location,
    sample: recall ? null : word,
    arabicChoices: recall,
  );

  final months = [s.hijriMonth9, s.hijriMonth7, s.hijriMonth8, s.hijriMonth10];
  final sites = [
    name('Marwah', 'المروة'),
    name('Kaaba', 'الكعبة'),
    name('Arafat', 'عرفات'),
    s.pilgrimageMina,
  ];
  final ramadan = [
    (s.challengeThousand, ['1000', '100', '500', '10000'], (97, 3)),
    (s.challengeFastStart, choices(prayers.first, prayers), (2, 187)),
    (s.challengeRevealed, months, (2, 185)),
    (s.challengeLastNights, ['10', '5', '7', '15'], (0, 4540)),
    (s.challengeGateMonth, months, (0, 10107)),
    (s.challengeFastEnd, choices(s.prayerMaghrib, prayers), (2, 187)),
  ];
  final hajj = [
    (s.challengeSafa, sites, (2, 158)),
    (
      s.challengeStation,
      [
        name('Ibrahim', 'إبراهيم'),
        name('Musa', 'موسى'),
        name('Yusuf', 'يوسف'),
        name('Dawud', 'داود'),
      ],
      (2, 125),
    ),
    (s.challengeArafat, choices(sites[2], sites), (2, 198)),
    (s.challengeTawaf, choices(sites[1], sites), (22, 29)),
  ];

  ChallengeQuestion pick(
    String topic,
    (String, List<String>, ChallengeSource) entry,
  ) => ChallengeQuestion(
    topic,
    entry.$1,
    entry.$2,
    entry.$3,
    arabicChoices: entry.$3 == (0, 5507),
  );
  final audioId =
      challengeVerses[(verseIndex + 13) % challengeVerses.length].$1;
  final voice = random.nextInt(reciters.length);
  final chapter = day * 29 % (titles.length - 1) + 1;
  return [
    ChallengeQuestion(s.quran, s.challengeSurah, chapters(surah(id)), (
      surah(id),
      ayah(id),
    ), sample: verse),
    ChallengeQuestion(
      s.challengeProphets,
      story,
      choices(prophet, prophets.map((p) => p.$2)),
      passage,
      end: last,
    ),
    ChallengeQuestion(
      s.challengeNames,
      rtl ? s.challengeName : '${s.challengeName} ($latin)',
      choices(meaning, names.map((n) => n.$3)),
      ref,
      sample: arabic,
    ),
    pick(s.challengePillars, worship[day % worship.length]),
    ChallengeQuestion(
      s.challengeVerseOrder,
      next ? s.challengeNext : s.challengePrevious,
      sequenceOptions,
      (surah(first), ayah(first)),
      end: ayah(first) + 1,
      sample: next ? before : after,
      arabicChoices: true,
    ),
    pick(s.learningLifeOfTheProphet, life[day * 3 % life.length]),
    pick(s.hadith, reports[(day + 3) % reports.length]),
    wordQuestion,
    if (day.isEven)
      pick(s.hijriMonth9, ramadan[(day ~/ 2) % ramadan.length])
    else
      pick(s.journeyHajj, hajj[(day ~/ 2) % hajj.length]),
    if (textOnly)
      ChallengeQuestion(
        s.quranSurahs,
        s.challengeAfter(titles[chapter - 1]),
        choices(
          titles[chapter],
          titles.where((title) => title != titles[chapter - 1]),
        ),
        (chapter + 1, 1),
      )
    else
      ChallengeQuestion(
        s.quranReciter,
        s.challengeVoice,
        choices(reciters.keys.elementAt(voice), reciters.keys),
        (surah(audioId), ayah(audioId)),
        voice: voice,
      ),
  ];
}
