import 'package:flutter/widgets.dart';

import 'app_language.dart';
import 'corpus.dart';
import 'l10n/generated/app_localizations.dart';

/// Standalone reader widgets can also be embedded outside the app shell.
AppLocalizations interfaceStrings(BuildContext context, int content) =>
    AppLocalizations.of(context) ?? AppLanguage.forContent(content).strings;

extension ContentLabels on AppLocalizations {
  String sourceLabel(Passage passage) => passage.quran
      ? '$quran ${passage.chapter}:${passage.number}'
      : passage.label;

  List<String> get prayerLabels => [
    ramadanFajr,
    prayerSunrise,
    prayerDhuhr,
    prayerAsr,
    prayerMaghrib,
    prayerIsha,
  ];
  List<String> get hijriMonths => [
    hijriMonth1,
    hijriMonth2,
    hijriMonth3,
    hijriMonth4,
    hijriMonth5,
    hijriMonth6,
    hijriMonth7,
    hijriMonth8,
    hijriMonth9,
    hijriMonth10,
    hijriMonth11,
    hijriMonth12,
  ];

  /// Static lesson, dua, method and example labels from the bundled data.
  /// Never apply this to scripture, user input or arbitrary search results.
  String contentLabel(String source) => switch (source) {
    'A blessed landing' => journeyABlessedLanding,
    'A child in Makkah' => studyAChildInMakkah,
    'A classmate gets a word wrong. You can offer to practise together. The Quran teaches us to avoid making fun of people.' =>
      studyAClassmateGetsAWordWrongYou,
    'A day' => studyADay,
    'A fatḥah above gives ba, a kasrah below gives bi and a ḍammah above gives bu. Read from right to left. Look at the first letter of Bismillah.' =>
      studyAFatAhAboveGivesBaA,
    'A greeting and permission' => studyAGreetingAndPermission,
    'A neighbour needs a meal. Ask an adult how you could help provide food while respecting the neighbour’s privacy.' =>
      studyANeighbourNeedsAMealAskAn,
    'A path' => studyAPath,
    'A word of praise' => studyAWordOfPraise,
    'Abu Bakr' => studyAbuBakr,
    'Abu Talib' => studyAbuTalib,
    'Acceptance of good deeds' => studyAcceptanceOfGoodDeeds,
    'Acknowledging wrongdoing' => studyAcknowledgingWrongdoing,
    'Adhan & mosque' => studyAdhanMosque,
    'After ablution' => studyAfterAblution,
    'After the Adhan' => studyAfterTheAdhan,
    'After the final tashahhud' => studyAfterTheFinalTashahhud,
    'Al-ḥamdu means praise. Read the first word, then the whole verse. Notice who receives all praise.' =>
      studyAlAmduMeansPraiseReadTheFirst,
    'An open heart' => studyAnOpenHeart,
    'Arabic' => studyArabic,
    'Asking for rain and relief' => studyAskingForRainAndRelief,
    'At dawn and dusk' => studyAtDawnAndDusk,
    'At the cave of Hira near Makkah, the angel Jibril brought the first revelation to Muhammad ﷺ. The opening verses of Al-‘Alaq begin with a call to read. Khadijah comforted him at home.' =>
      studyAtTheCaveOfHiraNearMakkah,
    'At the door' => studyAtTheDoor,
    'Badr' => studyBadr,
    'Bedtime remembrance' => studyBedtimeRemembrance,
    'Before eating' => studyBeforeEating,
    'Before sleep' => studyBeforeSleep,
    'Being thankful' => studyBeingThankful,
    'Being understood' => studyBeingUnderstood,
    'Bilal' => studyBilal,
    'Blessings on the Prophet ﷺ' => studyBlessingsOnTheProphet,
    'Can Allah forgive my sins?' => studyCanAllahForgiveMySins,
    'Can someone be forced to accept Islam?' =>
      studyCanSomeoneBeForcedToAcceptIslam,
    'Children' => studyChildren,
    'Clarity of speech' => studyClarityOfSpeech,
    'Distress & loss' => studyDistressLoss,
    'Does Allah hear my dua?' => studyDoesAllahHearMyDua,
    'Does a small act of charity matter?' => studyDoesASmallActOfCharityMatter,
    'Dubai' => studyDubai,
    'During & after prayer' => studyDuringAfterPrayer,
    'Ease in a task' => studyEaseInATask,
    'Egypt' => studyEgypt,
    'Eight years after the Hijrah, the Prophet ﷺ returned to Makkah with his followers. Read the opening of An-Naṣr, then look at how the surah links victory to praise and forgiveness.' =>
      studyEightYearsAfterTheHijrahTheProphet,
    'English' => studyEnglish,
    'Entering and leaving the mosque' => studyEnteringAndLeavingTheMosque,
    'Entering home and eating' => studyEnteringHomeAndEating,
    'Entering the washroom' => studyEnteringTheWashroom,
    'Establishing prayer' => studyEstablishingPrayer,
    'Everyday prayers' => studyEverydayPrayers,
    'Explain again calmly' => studyExplainAgainCalmly,
    'Facing a calamity' => studyFacingACalamity,
    'Faith & guidance' => studyFaithGuidance,
    'Family and children' => studyFamilyAndChildren,
    'Focus on the doubled nūn in innā. Its shaddah signals a nasal sound held for two counts. Listen for it before the long vowel.' =>
      studyFocusOnTheDoubledNNIn,
    'For parents' => studyForParents,
    'For someone who is ill' => studyForSomeoneWhoIsIll,
    'Forgetting gifts' => studyForgettingGifts,
    'Forgiveness and mercy' => studyForgivenessAndMercy,
    'Forgiveness for family and believers' =>
      studyForgivenessForFamilyAndBelievers,
    'Ghunnah' => coachGhunnah,
    'Give them a nickname' => studyGiveThemANickname,
    'Giving & generosity' => studyGivingGenerosity,
    'Glorifying Allah' => studyGlorifyingAllah,
    'Go away!' => studyGoAway,
    'Good in both worlds' => studyGoodInBothWorlds,
    'Good offspring' => studyGoodOffspring,
    'Gratitude & praise' => studyGratitudePraise,
    'Gratitude and righteous deeds' => studyGratitudeAndRighteousDeeds,
    'Gratitude for blessings' => studyGratitudeForBlessings,
    'Guidance and sound judgement' => studyGuidanceAndSoundJudgement,
    'Guidance and sufficiency' => studyGuidanceAndSufficiency,
    'Guide us' => studyGuideUs,
    'Health & healing' => studyHealthHealing,
    'Help in worship' => studyHelpInWorship,
    'Help pack a meal' => studyHelpPackAMeal,
    'Helping at home' => studyHelpingAtHome,
    'Her' => studyHer,
    'Him' => studyHim,
    'Hira' => studyHira,
    'How can I help?' => studyHowCanIHelp,
    'How long is this natural madd?' => studyHowLongIsThisNaturalMadd,
    'How should I treat my parents?' => studyHowShouldITreatMyParents,
    'How should Muslims treat their neighbors?' =>
      studyHowShouldMuslimsTreatTheirNeighbors,
    'Idghām' => studyIdghM,
    'Ihdinā means guide us. The ending nā refers to us. Read the verse and find what we are asking to be guided to.' =>
      studyIhdinMeansGuideUsTheEndingN,
    'Ikhfā' => studyIkhf,
    'In distress' => studyInDistress,
    'In need of good' => studyInNeedOfGood,
    'In prostration' => studyInProstration,
    'In wanḥar, a still nūn comes before the throat letter ḥā. Pronounce the nūn clearly before moving on to ḥā.' =>
      studyInWanArAStillNN,
    'Increase in knowledge' => studyIncreaseInKnowledge,
    'Inside a cave' => studyInsideACave,
    'Iẓhār' => studyIHR,
    'Karachi' => studyKarachi,
    'Kind words' => studyKindWords,
    'Kuwait' => studyKuwait,
    'Laugh loudly' => studyLaughLoudly,
    'Learning & speech' => studyLearningSpeech,
    'Learning together' => studyLearningTogether,
    'Leaving the washroom' => studyLeavingTheWashroom,
    'Listen to the first word. The kasrah leads into a long ī sound. Give this natural lengthening two counts at your recitation pace.' =>
      studyListenToTheFirstWordTheKasrah,
    'Look at the dots' => studyLookAtTheDots,
    'Madinah' => studyMadinah,
    'Makkah' => studyMakkah,
    'Meals & home' => studyMealsHome,
    'Mercy and a sound way forward' => studyMercyAndASoundWayForward,
    'Morning & evening' => studyMorningEvening,
    'Muhammad ﷺ lost his father before birth and his mother in childhood. His grandfather cared for him, then his uncle Abu Talib. Read how the verse recalls shelter.' =>
      studyMuhammadLostHisFatherBeforeBirthAnd,
    'Muslim World League' => studyMuslimWorldLeague,
    'Natural madd' => studyNaturalMadd,
    'North America' => studyNorthAmerica,
    'Notice the dāl with sukūn at the end of yalid. Release it with a slight bounce. Avoid adding a vowel. Listen for the second dāl when stopping at the verse end.' =>
      studyNoticeTheDLWithSukN,
    'Offer to practise' => studyOfferToPractise,
    'On a ship' => studyOnAShip,
    'One count' => studyOneCount,
    'Opening the door yourself' => studyOpeningTheDoorYourself,
    'Parents & children' => studyParentsChildren,
    'Patience & strength' => studyPatienceStrength,
    'Patience and firm steps' => studyPatienceAndFirmSteps,
    'Praise' => studyPraise,
    'Praise after food or drink' => studyPraiseAfterFoodOrDrink,
    'Preserving blessings' => studyPreservingBlessings,
    'Protection & evil eye' => studyProtectionEvilEye,
    'Protection from harm' => studyProtectionFromHarm,
    'Provision & livelihood' => studyProvisionLivelihood,
    'Purity of the soul' => studyPurityOfTheSoul,
    'Qalqalah' => coachQalqalah,
    'Read the two words together. Before shīn, conceal the still nūn with a nasal sound for two counts. Listen to the transition into shīn.' =>
      studyReadTheTwoWordsTogetherBeforeSh,
    'Refuge from evil whispers' => studyRefugeFromEvilWhispers,
    'Refuge from their presence' => studyRefugeFromTheirPresence,
    'Refuse to teach' => studyRefuseToTeach,
    'Remaining steadfast' => studyRemainingSteadfast,
    'Remembering Allah on waking' => studyRememberingAllahOnWaking,
    'Remembrance after prayer' => studyRemembranceAfterPrayer,
    'Repentance & forgiveness' => studyRepentanceForgiveness,
    'Responding to the Adhan' => studyRespondingToTheAdhan,
    'Returning to Makkah' => studyReturningToMakkah,
    'Returning to our Lord' => studyReturningToOurLord,
    'Riding a mount' => studyRidingAMount,
    'Rising from bowing' => studyRisingFromBowing,
    'Ruqyah for harm and envy' => studyRuqyahForHarmAndEnvy,
    'Rush her' => studyRushHer,
    'Seeking forgiveness' => studySeekingForgiveness,
    'Seeking refuge' => devotionsSeekingRefuge,
    'Seerah' => studySeerah,
    'Sharing food' => studySharingFood,
    'Short vowels' => studyShortVowels,
    'Singapore' => studySingapore,
    'Six counts' => studySixCounts,
    'Sleep & waking' => studySleepWaking,
    'Steadfastness' => studySteadfastness,
    'Stop bothering me!' => studyStopBotheringMe,
    'Stopping at a new place' => studyStoppingAtANewPlace,
    'Sukūn' => studySukN,
    'Taif' => studyTaif,
    'Tajweed' => coachTajweed,
    'Tell everyone their story' => studyTellEveryoneTheirStory,
    'The Hijrah' => studyTheHijrah,
    'The Prophet ﷺ and Abu Bakr left Makkah for Madinah. During the journey they sheltered in a cave. Read the reassurance the Prophet gave his companion.' =>
      studyTheProphetAndAbuBakrLeftMakkah,
    'The Prophet ﷺ and his companions set out for pilgrimage but were stopped near Makkah. The companions pledged loyalty under a tree. A truce followed at Hudaybiyyah.' =>
      studyTheProphetAndHisCompanionsSetOut,
    'The alif' => studyTheAlif,
    'The angels’ prayer for those who give' =>
      studyTheAngelsPrayerForThoseWhoGive,
    'The doubled nūn' => studyTheDoubledNN,
    'The first revelation' => studyTheFirstRevelation,
    'The hamzah' => studyTheHamzah,
    'The pledge at Hudaybiyyah' => studyThePledgeAtHudaybiyyah,
    'The prayer of Ayyub' => studyThePrayerOfAyyub,
    'The prayer of Musa' => studyThePrayerOfMusa,
    'The prayer of Yunus' => studyThePrayerOfYunus,
    'The return to Makkah' => studyTheReturnToMakkah,
    'The small sign over mīm means it has no vowel. Join it to the preceding la to read lam. Find the same word twice in the verse.' =>
      studyTheSmallSignOverMMMeans,
    'The straight path' => studyTheStraightPath,
    'These letters share a shape. Bā has one dot below, tā has two above and thā has three above. Find bā at the start of the verse.' =>
      studyTheseLettersShareAShapeBHas,
    'Think of water, a meal and someone who cares for you. Name three gifts in your own day and thank Allah for them.' =>
      studyThinkOfWaterAMealAndSomeone,
    'Three good things' => studyThreeGoodThings,
    'Travel & safe arrival' => studyTravelSafeArrival,
    'Two counts' => studyTwoCounts,
    'Two years after the Hijrah the Muslims faced a larger force at Badr. The verse recalls Allah’s help and invites the believers to be grateful.' =>
      studyTwoYearsAfterTheHijrahTheMuslims,
    'Under a tree' => studyUnderATree,
    'Us' => studyUs,
    'Visiting the sick' => studyVisitingTheSick,
    'Walking straight in' => studyWalkingStraightIn,
    'Wanting everything' => studyWantingEverything,
    'Washroom & wudu' => studyWashroomWudu,
    'Waste food' => studyWasteFood,
    'Well-being' => devotionsWellBeing,
    'What are the five pillars of Islam?' => studyWhatAreTheFivePillarsOfIslam,
    'What comes before entering?' => studyWhatComesBeforeEntering,
    'What could you do?' => studyWhatCouldYouDo,
    'What did the Prophet teach about anger?' =>
      studyWhatDidTheProphetTeachAboutAnger,
    'What does Islam say about backbiting?' =>
      studyWhatDoesIslamSayAboutBackbiting,
    'What does al-ḥamdu mean?' => studyWhatDoesAlAmduMean,
    'What does gratitude mean?' => studyWhatDoesGratitudeMean,
    'What does the Quran say about patience?' =>
      studyWhatDoesTheQuranSayAboutPatience,
    'What does the hadith say about doubtful matters?' =>
      studyWhatDoesTheHadithSayAboutDoubtful,
    'What helps your classmate?' => studyWhatHelpsYourClassmate,
    'What is tawhid?' => studyWhatIsTawhid,
    'What is the virtue of learning the Quran?' =>
      studyWhatIsTheVirtueOfLearningThe,
    'What should I wish for my brother in Islam?' =>
      studyWhatShouldIWishForMyBrother,
    'When feeling pain' => studyWhenFeelingPain,
    'When joining min to masad, the nūn merges into the following mīm. Hold the nasal sound for two counts. Follow the reciter slowly.' =>
      studyWhenJoiningMinToMasadTheN,
    'When the wind blows' => studyWhenTheWindBlows,
    'Where did revelation begin?' => studyWhereDidRevelationBegin,
    'Where did the companions make the pledge?' =>
      studyWhereDidTheCompanionsMakeThePledge,
    'Where is the nasal sound here?' => studyWhereIsTheNasalSoundHere,
    'Where were they heading?' => studyWhereWereTheyHeading,
    'Which action shows patience?' => studyWhichActionShowsPatience,
    'Which came first?' => studyWhichCameFirst,
    'Which event does this verse name?' => studyWhichEventDoesThisVerseName,
    'Which letter bounces in yalid?' => studyWhichLetterBouncesInYalid,
    'Which letter follows nūn here?' => studyWhichLetterFollowsNNHere,
    'Which letter has sukūn in لَمْ?' => studyWhichLetterHasSukNIn,
    'Which letter has three dots above?' => studyWhichLetterHasThreeDotsAbove,
    'Which letter receives the nūn?' => studyWhichLetterReceivesTheNN,
    'Which reply is kind?' => studyWhichReplyIsKind,
    'Which rule connects these words?' => studyWhichRuleConnectsTheseWords,
    'Which syllable reads bi?' => studyWhichSyllableReadsBi,
    'Which word means day?' => studyWhichWordMeansDay,
    'Who cared for him after his grandfather?' =>
      studyWhoCaredForHimAfterHisGrandfather,
    'Who is included in nā here?' => studyWhoIsIncludedInNHere,
    'Why do Muslims fast?' => studyWhyDoMuslimsFast,
    'Why do intentions matter in Islam?' => studyWhyDoIntentionsMatterInIslam,
    'Why is salah important?' => studyWhyIsSalahImportant,
    'Wind & rain' => studyWindRain,
    'Yawm means day. Here it is part of a phrase about the Day of Judgment. Find the word between the other two words.' =>
      studyYawmMeansDayHereItIsPart,
    'You are visiting a friend. Greet the people inside and ask to come in. Practise the greeting with someone at home.' =>
      studyYouAreVisitingAFriendGreetThe,
    'Your little sister is still learning a game. Give her time and show her again. We can remind each other to be patient.' =>
      studyYourLittleSisterIsStillLearningA,
    'Your parent calls while you are playing. Pause and answer gently. Think of one small job you can do to help today.' =>
      studyYourParentCallsWhileYouArePlaying,
    _ => source,
  };
}
