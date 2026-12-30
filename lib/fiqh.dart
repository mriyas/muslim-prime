part of 'daily.dart';

extension _Fiqh on _AcademyState {
  String get fiqhTitle => strings.fiqhFiqhFasting;
  Widget studyLink(IconData icon, String title, VoidCallback open) => Builder(
    builder: (context) => home.panel(
      ListTile(
        leading: Icon(icon, color: context.colors.primary),
        title: Text(title, style: titleStyle),
        trailing: const Icon(Icons.chevron_right),
        onTap: open,
      ),
      color: context.colors.primaryContainer,
    ),
  );

  void openFiqh(_School selected) {
    var school = selected == _School.general ? _School.shafii : selected;
    final topics = [
      strings.fiqhNamaz,
      strings.fiqhWudu,
      strings.fiqhGhusl,
      strings.fiqhRamadanFasting,
    ];
    final labels = [
      strings.fiqhSharthConditions,
      strings.fiqhFarlEssentials,
      strings.fiqhSunnahRecommended,
      strings.fiqhWhatInvalidatesIt,
    ];
    const sources = [
      'Quran 2:144, 4:103 · Bukhari 757, 831 · Muslim 537a',
      'Quran 5:6 · Bukhari 135, 159, 185',
      'Quran 5:6 · Bukhari 248, 249',
      'Quran 2:183–187 · Bukhari 1923, 1933, 1957 · Abu Dawud 2380',
    ];
    home.page(
      fiqhTitle,
      (_) => StatefulBuilder(
        builder: (context, update) {
          final content = fiqhLessons(school);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (selected == _School.general) ...[
                heading(strings.fiqhCompareSchools),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final choice in _School.values.skip(1))
                      ChoiceChip(
                        label: Text(schoolName(choice)),
                        selected: school == choice,
                        onSelected: (_) => update(() => school = choice),
                      ),
                  ],
                ),
                gap,
              ],
              heading('${schoolName(school)} · ${strings.fiqhFiqh}'),
              const SizedBox(height: 6),
              text(strings.fiqhSelectedRulingsForOrdinaryCasesAskA),
              gap,
              for (final (i, topic) in topics.indexed) ...[
                home.panel(
                  ExpansionTile(
                    title: Text(topic, style: titleStyle),
                    children: [
                      for (final (j, label) in labels.indexed)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                label,
                                style: TextStyle(
                                  color: context.colors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 6),
                              text(content[i][j]),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '${fiqhReference(school)} · ${sources[i]}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                gap,
              ],
            ],
          );
        },
      ),
    );
  }

  String fiqhReference(_School school) => switch (school) {
    _School.shafii => 'Safinat al-Naja',
    _School.maliki => 'al-Akhdari · Ibn Abi Zayd, al-Risala',
    _School.hanafi => 'Nur al-Idah · Maraqi al-Falah',
    _School.hanbali => 'Zad al-Mustaqniʿ · al-Rawd al-Murbiʿ',
    _School.general => throw ArgumentError('Choose a fiqh school'),
  };

  List<List<String>> fiqhLessons(_School school) {
    final conditionsPrayer = strings.fiqhCheckThePrayerTimeHaveRitualPurity;
    final conditionsWudu = strings.fiqhUsePurifyingWaterRemoveAnythingThatStops;
    final conditionsBath =
        strings.fiqhForPurificationAfterMenstruationOrPostnatalBleeding;
    final conditionsFast = strings.fiqhAValidDayOfFastingRequiresIslam;
    final fastingSunnah = strings.fiqhTakeSuhoorCloseToDawnFinishingBefore;
    final bathSunnah = strings.fiqhSayBismillHWashHandsAndPrivate;
    final bathInvalid = strings.fiqhWithoutIntentionOrWithADryPatch;
    final fastDaily = strings.fiqhEachNightAfterSunsetAndBeforeTrue;
    final fastInvalid =
        strings.fiqhDeliberatelyEatingDrinkingHavingIntercourseInducingVomiting;
    return switch (school) {
      _School.general => throw ArgumentError('Choose a fiqh school'),
      _School.shafii => [
        [
          conditionsPrayer,
          strings.fiqhBeginWithIntentionAndOpeningTakbeerStand,
          strings.fiqhExamplesIncludeRaisingTheHandsAtThe,
          strings.fiqhLosingRitualPurityTurningTheChestAway,
        ],
        [
          conditionsWudu,
          strings.fiqh1IntendPurificationAsYouStartWashing,
          strings.fiqhBeginWithBismillHWashTheHands,
          strings.fiqhPassingWindUrineOrStoolLossOf,
        ],
        [
          conditionsBath,
          strings.fiqhIntendToLiftMajorRitualImpurityAs,
          bathSunnah,
          bathInvalid,
        ],
        [conditionsFast, fastDaily, fastingSunnah, fastInvalid],
      ],
      _School.hanafi => [
        [
          strings.fiqhAfterTheTimeEntersPurifyYourselfAnd,
          strings.fiqhOpenWithTakbeerStandIfAbleRecite,
          strings.fiqhRaiseTheHandsAtTheOpeningFold,
          strings.fiqhLosingPurityOrdinaryConversationEvenByMistake,
        ],
        [
          conditionsWudu,
          strings.fiqhWashTheFaceWashBothArmsIncluding,
          strings.fiqhIntendWuduSayBismillHWashHands,
          strings.fiqhExamplesIncludeUrineStoolWindFaintingSleep,
        ],
        [
          conditionsBath,
          strings.fiqhRinseTheEntireMouthRinseTheNose,
          strings.fiqhBeginWithIntentionAndBismillHWash,
          strings.fiqhIfYouMissedTheMouthNoseOr,
        ],
        [
          conditionsFast,
          strings.fiqhIntendEachRamadanDayAndAbstainFrom,
          fastingSunnah,
          strings
              .fiqhDeliberateEatingDrinkingIntercourseAndDeliberatelyVomiting,
        ],
      ],
      _School.maliki => [
        [
          conditionsPrayer,
          strings.fiqhIntendThePrayerAndGiveTheOpening,
          strings.fiqhExamplesIncludeASurahAfterAlFatihah,
          strings.fiqhLosingPurityAbandoningTheIntentionDeliberatelyAdding,
        ],
        [
          conditionsWudu,
          strings.fiqhSevenEssentialsAreIntentionWashingTheFace,
          strings.fiqhWashTheHandsAtTheBeginningRinse,
          strings.fiqhUrineStoolWindDeepSleepAndLoss,
        ],
        [
          conditionsBath,
          strings.fiqhIntendPurificationWashAllVisibleSkinWork,
          strings.fiqhWashTheHandsFirstRinseTheMouth,
          strings.fiqhMissingTheIntentionLeavingADryPatch,
        ],
        [
          conditionsFast,
          strings.fiqhOneIntentionOnTheFirstNightCan,
          fastingSunnah,
          strings.fiqhEatingDrinkingIntercourseDeliberateVomitingAndThe,
        ],
      ],
      _School.hanbali => [
        [
          conditionsPrayer,
          strings.fiqhBeginWithTheOpeningTakbeerStandingIf,
          strings.fiqhRaiseTheHandsAtTheOpeningBefore,
          strings.fiqhExamplesIncludeLosingPurityDeliberatelyLeavingA,
        ],
        [
          '$conditionsWudu\n\n${strings.fiqhIntentionIsAConditionSayBismillH}',
          strings.fiqhWashTheFaceIncludingTheMouthAnd,
          strings.fiqhUseTheSiwakBeginTheWashedLimbs,
          strings.fiqhExamplesIncludeUrineStoolWindLossOf,
        ],
        [
          '$conditionsBath\n\n${strings.fiqhIntendPurificationAndSayBismillHWhen}',
          strings.fiqhWashTheWholeBodyIncludingHairAnd,
          strings.fiqhWashTheHandsAndPrivatePartsPerform,
          '$bathInvalid\n\n${strings.fiqhAMissedMouthOrNoseRinseMust}',
        ],
        [
          conditionsFast,
          fastDaily,
          fastingSunnah,
          '$fastInvalid\n\n${strings.fiqhInTheTraditionalHanbaliRulingWetCupping}',
        ],
      ],
    };
  }
}
