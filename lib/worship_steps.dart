part of 'daily.dart';

extension _WorshipLessons on _AcademyState {
  _Instruction get blessings => _Instruction(
    strings.worshipSalawat,
    strings.worshipAskAllahToBlessMuhammadAndHis,
    arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
    reading: 'Allāhumma ṣalli ʿalā Muḥammadin wa ʿalā āli Muḥammad, kamā ṣallayta ʿalā Ibrāhīma wa ʿalā āli Ibrāhīm, innaka ḥamīdun majīd. Allāhumma bārik ʿalā Muḥammadin wa ʿalā āli Muḥammad, kamā bārakta ʿalā Ibrāhīma wa ʿalā āli Ibrāhīm, innaka ḥamīdun majīd.',
  );

  _Instruction fatiha(String prefix, {bool showHands = true}) => _Instruction(
    '$prefix · ${strings.masbooqAlFatihah}',
    strings.worshipStandStillAndReciteAllSevenVerses,
    illustration: showHands ? 1 : null,
    chapter: 1,
  );

  List<_Instruction> prayerSteps(
    int count, {
    _Form form = _Form.daily,
    bool fajr = false,
    MasbooqPlan? plan,
    required _School school,
  }) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final showHands = school == _School.general || school == _School.shafii;
    final qunootAfterBow =
        fajr && (school == _School.shafii || school == _School.general);
    final steps = <_Instruction>[
      if (plan == null) ...[
        if (form == _Form.daily)
          _Instruction(
            strings.worshipBeforePrayerSharth,
            strings.worshipCheckThatTheTimeHasBegunPurify,
          ),
        _Instruction(
          strings.prayerOpeningTakbeer,
          form != _Form.daily
              ? strings.worshipFaceTheQiblaInAStateOf
              : strings.worshipStandIfAbleIntendThisObligatoryPrayer,
          illustration: 0,
          arabic: 'اللَّهُ أَكْبَرُ',
          reading: 'Allāhu akbar',
        ),
        posture(school),
        if (!maliki && form != _Form.eid) openingDua,
      ],
    ];
    for (int r = (plan?.caught ?? 0) + 1; r <= count; r++) {
      final extra = hanafi
          ? 3
          : r == 2
          ? 5
          : (maliki || school == _School.hanbali)
          ? 6
          : 7;
      final reading =
          plan?.surah(r) ?? (r <= 2 ? ExtraSurah.include : ExtraSurah.none);
      final unit = strings.worshipRakAhR(r);
      final bow = _Instruction(
        '$unit · ${strings.worshipRukoo}',
        strings.worshipSayAllHuAkbarAndBowRest,
        illustration: 2,
        arabic: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
        reading: 'Subḥāna rabbiyal-ʿaẓīm',
      );
      _Instruction prostrate(int n) => _Instruction(
        '$unit · ${strings.worshipSujood} $n',
        strings.worshipSayAllHuAkbarPlaceYourForehead,
        illustration: 3,
        arabic: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
        reading: 'Subḥāna rabbiyal-aʿlā',
      );
      steps.addAll([
        if (form == _Form.eid && (!hanafi || r == 1))
          _Instruction(
            strings.worshipExtraTakbeers,
            strings.worshipBeforeRecitationSayAllHuAkbarExtra(extra),
            illustration: 0,
          ),
        if (plan != null) completionNote(plan, r),
        fatiha(unit, showHands: showHands),
        if (reading != ExtraSurah.none)
          _Instruction(
            strings.worshipAnotherSurah,
            reading == ExtraSurah.missedSunnah
                ? strings.worshipIfYouMissedTheExtraSurahWith
                : strings.worshipReciteAShortSurahSuchAsAl,
            chapter: 112,
            illustration: showHands ? 1 : null,
          ),
        if (form == _Form.eid && hanafi && r == 2)
          _Instruction(
            strings.worshipExtraTakbeers,
            strings.worshipAfterRecitationSayThreeExtraTakbeersThen,
            illustration: 0,
          ),
        if (plan == null
            ? fajr && r == 2 && maliki
            : plan.qunoot(r) == FajrDua.beforeBow)
          malikiQunoot,
        if (form == _Form.eclipse && !hanafi) ...[
          bow,
          _Instruction(
            strings.worshipRiseForASecondRecitation,
            strings.worshipRisePraisingAllahReciteAlFatihahAnd,
            chapter: 1,
            illustration: showHands ? 1 : null,
          ),
        ],
        bow,
        _Instruction(
          strings.worshipITidal,
          strings.worshipRiseSayingTheFirstPhraseStandUpright,
          arabic: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ\nرَبَّنَا وَلَكَ الْحَمْدُ',
          reading: 'Samiʿa Allāhu liman ḥamidah. Rabbanā wa lakal-ḥamd.',
        ),
        if (plan == null
            ? qunootAfterBow && r == 2
            : plan.qunoot(r) == FajrDua.afterBow)
          fajrQunoot,
        prostrate(1),
        _Instruction(
          strings.worshipBetweenProstrations,
          strings.worshipSayAllHuAkbarAndSitUpright,
          illustration: 4,
          arabic: 'رَبِّ اغْفِرْ لِي',
          reading: 'Rabbighfir lī',
        ),
        prostrate(2),
        if (plan?.sitAfter(r) ?? (r == 2 || r == count))
          _Instruction(
            '$unit · ${strings.worshipTashahhud}',
            strings.worshipSayAllHuAkbarAndSitRest,
            illustration: 4,
            arabic: 'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
            reading: 'At-taḥiyyātu lillāhi waṣ-ṣalawātu waṭ-ṭayyibāt. As-salāmu ʿalayka ayyuhan-nabiyyu wa raḥmatullāhi wa barakātuh. As-salāmu ʿalaynā wa ʿalā ʿibādillāhiṣ-ṣāliḥīn. Ashhadu an lā ilāha illallāh wa ashhadu anna Muḥammadan ʿabduhū wa rasūluh.',
          ),
        if (r == 2 && r < count && school == _School.shafii)
          _Instruction(
            strings.worshipFirstSittingSunnah,
            strings.worshipSendBlessingsOnTheProphetBeforeStanding,
            arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
            reading: 'Allāhumma ṣalli ʿalā Muḥammad.',
          ),
        if (r < count)
          _Instruction(
            strings.worshipStandAgain,
            strings.worshipSayAllHuAkbarAsYouStand,
            illustration: showHands ? 1 : null,
          ),
      ]);
    }
    return [
      ...steps,
      blessings,
      beforeSalam,
      _Instruction(
        strings.worshipSalam,
        maliki
            ? strings.worshipWhenPrayingAloneGiveOneSalamTurning
            : strings.worshipAfterYourDuaTurnYourHeadRight,
        illustration: 5,
        arabic: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
        reading: 'As-salāmu ʿalaykum wa raḥmatullāh',
      ),
      if (form == _Form.daily) afterSalam,
    ];
  }

  List<_Instruction> funeralSteps(_School school) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final supplication = _Instruction(
      strings.worshipDuaForTheDeceased,
      strings.worshipAskForMercyAfterEachTakbeerUse,
      arabic: 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ\nاللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا',
      reading: 'Allāhummaghfir lahū warḥamh.\nAllāhummaghfir lahā warḥamhā.',
    );
    return [
      _Instruction(
        school != _School.general
            ? '${strings.worshipJanazah} · ${schoolName(school)}'
            : strings.worshipJanazahShafiIExample,
        strings.worshipForAnAdultPrepareAsForPrayer,
      ),
      _Instruction(
        strings.worshipFirstTakbeer,
        strings.worshipRaiseYourHandsAndSayTheTakbeer,
        illustration: 0,
        arabic: 'اللَّهُ أَكْبَرُ',
        reading: 'Allāhu akbar',
      ),
      if (maliki)
        supplication
      else if (hanafi)
        _Instruction(
          strings.worshipThana,
          strings.worshipPraiseAllahAfterTheFirstTakbeer,
          arabic: openingDua.arabic,
          reading: openingDua.reading,
        )
      else
        fatiha('1'),
      _Instruction(
        strings.worshipSecondTakbeer,
        maliki
            ? strings.worshipSayAllHuAkbarAndPrayFor
            : strings.worshipSayAllHuAkbarThenReciteSalawat,
        illustration: hanafi || maliki ? null : 0,
      ),
      if (!maliki) blessings else supplication,
      _Instruction(
        strings.worshipThirdTakbeer,
        strings.worshipSayAllHuAkbarAskAllahTo,
        illustration: 1,
        arabic: 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ\nاللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا',
        reading: 'Allāhummaghfir lahū warḥamh.\nAllāhummaghfir lahā warḥamhā.',
      ),
      _Instruction(
        strings.worshipFourthTakbeerSalam,
        maliki
            ? strings.worshipSayAllHuAkbarRepeatTheDua
            : strings.worshipSayAllHuAkbarRemainStandingAnd,
        arabic: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
        reading: 'As-salāmu ʿalaykum wa raḥmatullāh',
      ),
    ];
  }

  List<_Instruction> wuduSteps(_School school) {
    final note = switch (school) {
      _School.general => strings.worshipSchoolsDifferOnTheMinimumArea,
      _School.shafii => strings.worshipWipingPartOfTheHeadSuffices,
      _School.hanafi => strings.worshipWipeAtLeastAQuarterOfThe,
      _School.maliki || _School.hanbali => strings.worshipWipeTheWholeHead,
    };
    return [
      _Instruction(
        strings.worshipIntentionHands,
        strings.worshipUseCleanPurifyingWaterRemoveBarriersSuch,
        illustration: 6,
      ),
      _Instruction(
        strings.worshipMouthNose,
        strings.worshipRinseYourMouthGentlyDrawWaterInto,
      ),
      _Instruction(
        strings.worshipFace,
        strings.worshipKeepTheIntentionAsYouBeginWashing,
        illustration: 7,
      ),
      _Instruction(
        strings.worshipHandsArms,
        strings.worshipWashFromFingertipsThroughTheElbowsIncluding,
        illustration: 8,
      ),
      _Instruction(
        strings.worshipHeadEars,
        '${strings.worshipWithWetHandsWipeFromTheFront}\n\n${schoolName(school)} · $note',
        illustration: 9,
      ),
      _Instruction(
        strings.worshipFeet,
        strings.worshipWashBothFeetIncludingAnklesHeelsAnd,
        illustration: 10,
      ),
    ];
  }

  List<_Instruction> ghuslSteps() => [
    _Instruction(
      strings.worshipWhenToBathe,
      strings.worshipGhuslIsRequiredAfterIntercourseOrEmission,
    ),
    _Instruction(
      strings.worshipCleanPerformWudu,
      strings.worshipSayBismillHWashHandsAndPrivate,
      illustration: 6,
    ),
    _Instruction(
      strings.worshipHairScalp,
      strings.worshipWorkWaterThroughTheHairToThe,
      illustration: 9,
    ),
    _Instruction(
      strings.worshipWholeBody,
      strings.worshipLetWaterFlowOverTheEntireBody,
    ),
  ];

  List<_Instruction> drySteps(_School school) {
    final elbows = school == _School.hanafi || school == _School.shafii;
    return [
      _Instruction(
        strings.worshipWhenWaterCannotBeUsed,
        strings.worshipIfWaterCannotBeFoundAfterSearching,
      ),
      _Instruction(
        strings.worshipIntentionFace,
        strings.worshipSayBismillHIntendPermissionToPerform,
        illustration: 11,
      ),
      _Instruction(
        schoolName(school),
        elbows
            ? strings.worshipTouchFreshDustAgainWipeBothHands
            : school == _School.general
            ? strings.worshipWipeBothHandsIncludingBetweenTheFingers
            : strings.worshipWipeBothHandsThroughTheWristsIncluding,
      ),
    ];
  }
}
