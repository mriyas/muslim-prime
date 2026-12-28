part of 'daily.dart';

extension _SchoolNotes on _AcademyState {
  String schoolReference(_School s) => switch (s) {
    _School.general => 'Bukhari 735, 739 · Abu Dawud 1425',
    _School.shafii => 'al-Nawawi, al-Majmuʿ',
    _School.hanafi => 'al-Shurunbulali, Nur al-Idah',
    _School.maliki => 'Ibn Abi Zayd, al-Risala',
    _School.hanbali => 'Ibn Qudamah, al-Mughni',
  };

  _Instruction posture(_School s) =>
      _Instruction('${strings.prayerQiyam} · ${schoolName(s)}', switch (s) {
        _School.general => strings.prayerStandCalmlyOneExampleIsToRest,
        _School.shafii => strings.prayerRestYourRightHandOverTheLeft,
        _School.hanafi => strings.prayerACommonPracticeForMenIsTo,
        _School.maliki => strings.prayerOneCommonPracticeIsToLetThe,
        _School.hanbali => strings.prayerPlaceTheRightHandOverTheLeft,
      });

  _Instruction get openingDua => _Instruction(
    strings.prayerOpeningDuaSunnah,
    strings.prayerBeforeAlFatihahGlorifyAllahAndPraise,
    arabic: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
    reading: 'Subḥānaka Allāhumma wa biḥamdika, wa tabārakasmuka, wa taʿālā jadduka, wa lā ilāha ghayruk.',
  );
  _Instruction get beforeSalam => _Instruction(
    strings.prayerDuaBeforeSalamSunnah,
    strings.prayerAskForGoodInThisWorldAnd,
    arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    reading: 'Rabbanā ātinā fid-dunyā ḥasanatan wa fil-ākhirati ḥasanatan wa qinā ʿadhāban-nār.',
  );
  _Instruction get afterSalam => _Instruction(
    strings.prayerAfterSalamSunnah,
    strings.prayerPrayerIsCompleteAskForgivenessThreeTimes,
    arabic: 'أَسْتَغْفِرُ اللَّهَ\nاللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
    reading: 'Astaghfirullāh × 3\nAllāhumma antas-salāmu wa minkas-salām, tabārakta yā dhal-jalāli wal-ikrām.',
  );

  _Instruction get malikiQunoot => _Instruction(
    strings.prayerFajrQunootMaliki,
    strings.prayerInTheSecondRakAhQuietlyMake,
    arabic: beforeSalam.arabic,
    reading: beforeSalam.reading,
  );
}
