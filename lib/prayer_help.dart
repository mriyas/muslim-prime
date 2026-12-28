part of 'daily.dart';

extension _PrayerHelp on _AcademyState {
  String get helpTitle => strings.prayerSujoodMasbooqMistakes;
  Widget prayerHelpLink(_School selected) => studyLink(
    Icons.checklist_rounded,
    helpTitle,
    () => openPrayerHelp(selected),
  );

  void openPrayerHelp(_School selected) {
    var school = selected == _School.general ? _School.shafii : selected;
    home.page(
      helpTitle,
      (_) => StatefulBuilder(
        builder: (context, update) {
          Widget link(
            String title,
            int art,
            List<_Instruction> steps,
            String reference,
          ) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: home.panel(
              ListTile(
                leading: _figure(art, 48),
                title: Text(title, style: titleStyle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openGuide(
                  title,
                  steps,
                  '${fiqhReference(school)} · $reference',
                  school: school,
                ),
              ),
            ),
          );
          final missed = strings.prayerMissedTheFirstSitting;
          final sahw = sahwSteps(school);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (selected == _School.general) ...[
                heading(strings.prayerChooseASchoolToStudy),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final s in _School.values.skip(1))
                      ChoiceChip(
                        label: Text(schoolName(s)),
                        selected: s == school,
                        onSelected: (_) => update(() => school = s),
                      ),
                  ],
                ),
              ] else
                heading(schoolName(school)),
              gap,
              text(strings.prayerTheCorrectionExamplesAssumeYouArePraying),
              gap,
              heading(strings.prayerSujoodSahw),
              gap,
              link(missed, 4, [
                _Instruction(
                  strings.prayerAlreadyStanding,
                  strings.prayerYouForgotTheSittingAfterTwoRak,
                ),
                ...sahw,
              ], 'Bukhari 1224 · Muslim 570'),
              link(
                strings.prayerThreeOrFourRakAhs,
                2,
                doubtSteps(school),
                'Muslim 571 · Bukhari 401',
              ),
              heading(strings.prayerSujoodTilawah),
              gap,
              for (final inside in [false, true])
                link(
                  inside
                      ? strings.prayerDuringNamaz
                      : strings.prayerOutsideNamaz,
                  3,
                  tilawahSteps(school, inside),
                  'Quran 32:15 · Bukhari 1075, 1077 · Muslim 575',
                ),
              heading(strings.prayerMasbooqJoiningLate),
              gap,
              link(
                strings.prayerJoiningDuringRukoo,
                2,
                joinSteps(school),
                'Bukhari 636, 783 · Abu Dawud 893',
              ),
              studyLink(
                Icons.format_list_numbered,
                masbooqTitle,
                () => openMasbooq(school),
              ),
              gap,
              heading(strings.prayerCommonMistakes),
              gap,
              link(
                strings.prayerMissedFajrQunoot,
                12,
                missedQunoot(school),
                'Abu Dawud 1443 · al-Nawawi, al-Majmuʿ · al-Dardir, al-Sharh al-Saghir',
              ),
              link(
                strings.prayerSkippedRukoo,
                2,
                skippedBow(school),
                'Bukhari 757 · Muslim 572',
              ),
              link(
                strings.prayerRushingThePostures,
                4,
                calmSteps(school),
                'Bukhari 757 · Muslim 397',
              ),
            ],
          );
        },
      ),
    );
  }

  List<_Instruction> sahwSteps(_School school, {bool addition = false}) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final after = maliki && addition;
    return [
      if (hanafi)
        _Instruction(
          strings.prayerOneSalamToTheRight,
          strings.prayerAtTheEndSitAndReciteThe,
          illustration: 5,
        )
      else if (after)
        _Instruction(
          strings.prayerAfterSalamBaDi,
          strings.prayerThisCaseInvolvesAPossibleOrActual,
          illustration: 5,
        )
      else
        _Instruction(
          strings.prayerBeforeSalam,
          school == _School.shafii
              ? strings.prayerAfterTheFinalTashahhudAndSalawatBefore
              : maliki
              ? strings.prayerThisOmissionCallsForQabliAfterThe
              : strings.prayerForThisCaseCompleteTheFinalTashahhud,
          illustration: 4,
        ),
      prostrationStep(strings.prayerFirstProstration),
      _Instruction(
        strings.prayerSitBetweenThem,
        strings.prayerSayAllHuAkbarAsYouRise,
        illustration: 4,
        arabic: 'رَبِّ اغْفِرْ لِي',
        reading: 'Rabbighfir lī',
      ),
      prostrationStep(strings.prayerSecondProstration),
      _Instruction(
        strings.prayerReturnToSitting,
        hanafi
            ? strings.prayerRiseWithTakbeerRepeatTheTashahhudRecite
            : maliki
            ? strings.prayerRiseWithTakbeerSitRepeatTheTashahhud
            : strings.prayerRiseWithTakbeerAndSitGiveSalam,
        illustration: 5,
      ),
    ];
  }

  _Instruction prostrationStep(String name) => _Instruction(
    name,
    strings.prayerSayAllHuAkbarAsYouGo,
    illustration: 3,
    arabic: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
    reading: 'Subḥāna rabbiyal-aʿlā',
  );

  List<_Instruction> doubtSteps(_School school) => [
    _Instruction(
      strings.prayerCheckTheSituation,
      strings.prayerDuringDhuhrYouRememberSittingAfterTwo,
    ),
    if (school == _School.hanafi) ...[
      _Instruction(
        strings.prayerFirstOrRepeatedDoubt,
        strings.prayerInThisHanafiAccountRestartForA,
      ),
      _Instruction(
        strings.prayerIfEquallyUnsure,
        strings.prayerCountThreeSitForTashahhudAfterThis,
      ),
    ] else
      _Instruction(
        strings.prayerCountThree,
        strings.prayerWithNeitherCountMoreLikelyTakeThree,
      ),
    ...sahwSteps(school, addition: true),
  ];

  List<_Instruction> tilawahSteps(_School school, bool inside) {
    final withSalam = school == _School.shafii || school == _School.hanbali;
    return [
      _Instruction(
        strings.prayerAVerseOfProstration,
        school == _School.hanafi
            ? strings.prayerWhenYouReciteAVerseOfProstration
            : strings.prayerWhenYouReciteAVerseOfProstration2,
      ),
      if (inside)
        _Instruction(
          strings.prayerWhileStanding,
          strings.prayerWhenPrayingAloneProstrateStraightAfterThe,
        )
      else ...[
        _Instruction(
          strings.prayerPrepare,
          strings.prayerAtAPermittedTimeHaveWuduCover,
        ),
        if (school == _School.shafii)
          _Instruction(
            strings.prayerOpeningTakbeer,
            strings.prayerWithYourIntentionSayTheOpeningTakbeer,
            illustration: 0,
            arabic: 'اللَّهُ أَكْبَرُ',
            reading: 'Allāhu akbar',
          ),
      ],
      prostrationStep(strings.prayerOneProstration),
      if (inside)
        _Instruction(
          strings.prayerResumeRecitation,
          strings.prayerRiseWithTakbeerAndStandUprightResume,
        )
      else
        _Instruction(
          strings.prayerRiseFromSujood,
          withSalam
              ? strings.prayerRiseWithTakbeerSitUprightAndGive
              : strings.prayerRiseWithTakbeerThisCompletesTheProstration,
          illustration: withSalam ? 5 : 4,
        ),
    ];
  }

  List<_Instruction> joinSteps(_School school) => [
    _Instruction(
      strings.prayerEnterCalmly,
      strings.prayerWalkToTheRowWithoutRunningFace,
      illustration: 0,
      arabic: 'اللَّهُ أَكْبَرُ',
      reading: 'Allāhu akbar',
    ),
    _Instruction(
      strings.prayerCatchTheBow,
      strings.prayerSayAnotherTakbeerAsYouBowIf,
      illustration: 2,
    ),
    _Instruction(
      strings.prayerJoiningLater,
      strings.prayerIfYouArriveInSujoodOrTashahhud,
    ),
    lateRule(school),
  ];

  _Instruction lateRule(_School school) =>
      _Instruction(strings.prayerWhatRemains, switch (school) {
        _School.shafii => strings.prayerCountWhatYouCaughtAsTheBeginning,
        _School.hanafi => strings.prayerWaitUntilTheImamFinishesBothSalams,
        _School.maliki => strings.prayerAfterTheImamSSalamContinueThe,
        _School.hanbali => strings.prayerWaitForBothSalamsInTheClassical,
        _School.general => throw ArgumentError('Choose a school'),
      });

  List<_Instruction> missedQunoot(_School school) => [
    _Instruction(strings.prayerSecondRakAhOfFajr, switch (school) {
      _School.shafii => strings.prayerIfYouAreStillStandingAfterRukoo,
      _School.maliki => strings.prayerThePreferredPlaceIsBeforeRukooIf,
      _ => strings.prayerRoutineFajrHasNoRegularQunootIn,
    }),
    if (school == _School.shafii) ...[
      _Instruction(
        strings.prayerContinueFajr,
        strings.prayerCompleteBothProstrationsWithTheSittingBetween,
        illustration: 4,
      ),
      ...sahwSteps(school),
    ] else
      _Instruction(
        strings.prayerFinishNormally,
        strings.prayerCompleteTheTwoProstrationsFinalSittingAnd,
        illustration: 4,
      ),
  ];

  List<_Instruction> skippedBow(_School school) => [
    _Instruction(
      strings.prayerRememberedInSujood,
      strings.prayerYouWentDirectlyFromRecitationToThe,
      illustration: 3,
    ),
    _Instruction(
      strings.prayerRestoreTheBow,
      school == _School.maliki
          ? strings.prayerRiseDirectlyIntoTheBowingPostureSettle
          : school == _School.hanafi
          ? strings.prayerReturnToStandingPerformTheMissedRukoo
          : strings.prayerReturnToTheMissedRukooBowCalmly,
      illustration: 2,
    ),
    _Instruction(
      strings.prayerRepeatWhatFollowed,
      strings.prayerPerformTwoProstrationsWithTheSittingBetween,
      illustration: 3,
    ),
    ...sahwSteps(school, addition: true),
  ];

  List<_Instruction> calmSteps(_School school) => [
    _Instruction(
      strings.prayerSettleInRukoo,
      school == _School.hanafi
          ? strings.prayerSteadinessIsWajibLetTheLimbsCome
          : strings.prayerStillnessIsAPillarPauseLongEnough,
      illustration: 2,
    ),
    _Instruction(
      strings.prayerStraightenFully,
      strings.prayerRiseFromBowingAndLetYourBody,
    ),
    _Instruction(
      strings.prayerSeparateTheProstrations,
      strings.prayerPauseInTheFirstSujoodSitUpright,
      illustration: 4,
    ),
  ];
}
