part of 'daily.dart';

enum _Form { daily, pair, eid, eclipse }

extension _PrayerTypes on _AcademyState {
  String get prayerTypesTitle => strings.prayerMorePrayersQunoot;

  _Instruction get fajrQunoot => _Instruction(
    strings.prayerFajrQunootShafiI,
    strings.prayerRemainStandingAfterTheSecondRukooBefore,
    illustration: 12,
    arabic: 'اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ، وَعَافِنِي فِيمَنْ عَافَيْتَ، وَتَوَلَّنِي فِيمَنْ تَوَلَّيْتَ، وَبَارِكْ لِي فِيمَا أَعْطَيْتَ، وَقِنِي شَرَّ مَا قَضَيْتَ، إِنَّكَ تَقْضِي وَلَا يُقْضَى عَلَيْكَ، وَإِنَّهُ لَا يَذِلُّ مَنْ وَالَيْتَ، وَلَا يَعِزُّ مَنْ عَادَيْتَ، تَبَارَكْتَ رَبَّنَا وَتَعَالَيْتَ',
    reading: 'Allāhumma ihdinī fīman hadayt, wa ʿāfinī fīman ʿāfayt, wa tawallanī fīman tawallayt, wa bārik lī fīmā aʿṭayt, wa qinī sharra mā qaḍayt. Innaka taqḍī wa lā yuqḍā ʿalayk. Wa innahū lā yadhillu man wālayt, wa lā yaʿizzu man ʿādayt. Tabārakta rabbanā wa taʿālayt.',
  );

  void openPrayerTypes(_School school) {
    Widget group(String name) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: heading(name),
    );
    Widget entry(String name, String body, String source, {_Form? form}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: home.panel(
            ExpansionTile(
              key: PageStorageKey(name),
              title: Text(name, style: titleStyle),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                text(body),
                gap,
                Builder(
                  builder: (context) => Text(
                    source,
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                    textDirection: TextDirection.ltr,
                  ),
                ),
                if (form != null)
                  TextButton.icon(
                    icon: const Icon(Icons.view_carousel_outlined),
                    label: Text(strings.prayerWalkThroughTwoRakAhs),
                    onPressed: () => openGuide(
                      name,
                      prayerSteps(2, form: form, school: school),
                      '$source · ${schoolReference(school)}',
                    ),
                  ),
              ],
            ),
          ),
        );
    Widget pair(String name, String body, String source) =>
        entry(name, body, source, form: _Form.pair);
    home.page(
      prayerTypesTitle,
      (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          studyLink(
            Icons.front_hand_outlined,
            strings.prayerQunootFajrWitr,
            () => openGuide(
              strings.prayerQunoot,
              [
                if (school == _School.maliki)
                  malikiQunoot
                else if (school == _School.hanafi || school == _School.hanbali)
                  _Instruction(
                    '${schoolName(school)} · ${strings.prayerLabels[0]}',
                    strings.prayerThisSchoolOmitsRoutineQunootInFajr,
                  )
                else
                  fajrQunoot,
                if (school == _School.general) malikiQunoot,
                _Instruction(
                  strings.prayerWitrQunoot,
                  strings.prayerInTheShafiISchoolReciteIt,
                  arabic: school == _School.maliki ? null : fajrQunoot.arabic,
                  reading: school == _School.maliki ? null : fajrQunoot.reading,
                ),
                _Instruction(
                  strings.prayerQunootAlNazilah,
                  strings.prayerInACalamityTheImamMaySupplicate,
                ),
              ],
              'Abu Dawud 1425, 1443 · Tirmidhi 464 · SeekersGuidance, What Is the Qunut and How to Perform It?',
            ),
          ),
          gap,
          prayerHelpLink(school),
          group(strings.prayerInCongregation),
          entry(
            strings.prayerJamaAh,
            strings.prayerFormStraightRowsIntendToFollowThe,
            'Bukhari 636, 722',
          ),
          entry(
            strings.prayerJumuAh,
            strings.prayerOnFridayAtDhuhrTimeListenQuietly,
            'Quran 62:9 · Bukhari 928, 934 · Nasa’i 1420',
          ),
          group(strings.prayerSunnahVoluntary),
          pair(
            strings.prayerRawatib,
            strings.prayerOneTwelveRakAhScheduleInPairs,
            'Tirmidhi 415',
          ),
          entry(
            strings.prayerWitr,
            school == _School.hanafi
                ? strings.prayerPrayThreeRakAhsAfterIshaBefore
                : strings.prayerAfterIshaAndBeforeDawnEndThe,
            'Bukhari 990, 998 · Tirmidhi 464',
          ),
          pair(
            strings.prayerTahajjud,
            strings.prayerWakeAfterSleepAndPrayInPairs,
            'Bukhari 990, 1145 · Abu Dawud 1439',
          ),
          pair(
            strings.prayerTaraweeh,
            strings.prayerOnRamadanNightsAfterIshaPrayIn,
            'Bukhari 37, 2010 · Tirmidhi 806',
          ),
          pair(
            strings.prayerDuhaIshraqAwwabin,
            strings.prayerPrayTwoOrMoreInPairsAfter,
            'Muslim 720, 748a, 831',
          ),
          pair(
            strings.prayerTahiyyatulMasjid,
            strings.prayerOnEnteringAMosquePrayTwoBefore,
            'Bukhari 444 · Muslim 710',
          ),
          pair(
            strings.prayerAfterWudu,
            strings.prayerAfterCompletingWuduPrayTwoAttentiveRak,
            'Bukhari 159',
          ),
          pair(
            strings.prayerIstikhara,
            strings.prayerForAPermissibleChoicePrayTwoVoluntary,
            'Bukhari 1166',
          ),
          pair(
            strings.prayerTawbah,
            strings.prayerLeaveTheSinRegretItResolveTo,
            'Quran 3:135 · Abu Dawud 1521',
          ),
          pair(
            strings.prayerHajat,
            strings.prayerForANeedYouMayPrayTwo,
            'Tirmidhi 479',
          ),
          entry(
            strings.prayerSalatAlTasbeeh,
            strings.prayerScholarsDisputeThisReportItDescribesFour,
            'Abu Dawud 1297',
          ),
          group(strings.prayerSpecialOccasions),
          entry(
            strings.prayerEidAlFitrEidAlAdha,
            strings.prayerOnEitherEidMorningAfterTheSun,
            'Bukhari 963 · Abu Dawud 1151 · al-Nawawi, al-Majmuʿ',
            form: _Form.eid,
          ),
          entry(
            strings.prayerKusufKhusufEclipses,
            school == _School.hanafi
                ? strings.prayerForASolarEclipsePrayTwoUnits
                : strings.prayerDuringASolarOrLunarEclipsePray,
            'Bukhari 1046 · Muslim 901',
            form: _Form.eclipse,
          ),
          entry(
            strings.prayerIstisqaRain,
            strings.prayerDuringDroughtGatherHumblySeekForgivenessAnd,
            'Bukhari 1024 · Tirmidhi 558',
            form: _Form.eid,
          ),
          group(strings.prayerSpecialCircumstances),
          entry(
            strings.prayerTravelQasrJam,
            strings.prayerOnQualifyingJourneysShortenDhuhrAsrAnd,
            'Quran 4:101 · Muslim 686, 705 · Safinat al-Naja',
          ),
          entry(
            strings.prayerIllnessSittingOrLyingDown,
            strings.prayerStandForAsMuchOfTheObligatory,
            'Bukhari 1117 · al-Nawawi, al-Majmuʿ',
          ),
          entry(
            strings.prayerAircraftVehicles,
            strings.prayerPlanASafeStopWithinPrayerTime,
            'Bukhari 400 · SeekersGuidance, Moving vehicle (Shafi‘i)',
          ),
          entry(
            strings.prayerQadaMissedPrayers,
            strings.prayerIfYouSleptThroughAPrayerOr,
            'Bukhari 597 · Muslim 684',
          ),
          entry(
            strings.prayerPrayerDuringFear,
            strings.prayerWhenDangerPreventsNormalPrayerPrayAs,
            'Quran 2:239, 4:102–103',
          ),
        ],
      ),
    );
  }
}
