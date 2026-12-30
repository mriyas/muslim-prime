part of 'daily.dart';

extension _MasbooqGuide on _AcademyState {
  String get masbooqTitle => strings.masbooqMasbooqAllFivePrayers;
  String prayerLabel(DailyFard prayer) =>
      strings.prayerLabels[obligations[prayer.index]];
  String arrivalLabel(EntryPoint entry) => switch (entry) {
    EntryPoint.standing => strings.masbooqStandingICaughtRukoo,
    EntryPoint.bowing => strings.masbooqICaughtTheImamInRukoo,
    EntryPoint.afterBow => strings.masbooqIMissedThisRukoo,
  };
  String resultText(MasbooqPlan plan) {
    final c = plan.caught, m = plan.remaining;
    return strings.masbooqCCaughtMToComplete(c, m);
  }

  String nextAction(MasbooqPlan plan) {
    if (plan.remaining == 0) {
      return strings.masbooqFinishWithTheImamNoExtraRak;
    }
    if (plan.caught == 0) {
      return strings.masbooqJoinTheCurrentPostureBeforeSalamAfter;
    }
    return strings.masbooqStayWithTheImamThroughTheFinal;
  }

  void openMasbooq(_School school) {
    var prayer = DailyFard.fajr;
    var joined = 1;
    var entry = EntryPoint.standing;
    home.page(
      masbooqTitle,
      (_) => StatefulBuilder(
        builder: (context, update) {
          final plan = MasbooqPlan(school, prayer, joined, entry);
          final name = prayerLabel(prayer);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              panel([
                Text(
                  schoolName(school),
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                DropdownButton<DailyFard>(
                  isExpanded: true,
                  value: prayer,
                  items: [
                    for (final p in DailyFard.values)
                      DropdownMenuItem(
                        value: p,
                        child: Text(
                          '${prayerLabel(p)} · ${p.units}',
                          style: titleStyle,
                        ),
                      ),
                  ],
                  onChanged: (p) {
                    if (p != null && p != prayer) {
                      update(() {
                        prayer = p;
                        joined = 1;
                        entry = EntryPoint.standing;
                      });
                    }
                  },
                ),
                gap,
                heading(strings.masbooqWhichRakAhWasTheImamIn),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var r = 1; r <= prayer.units; r++)
                      ChoiceChip(
                        label: Text('$r'),
                        showCheckmark: false,
                        selected: r == joined,
                        onSelected: (_) => update(() => joined = r),
                      ),
                  ],
                ),
                gap,
                heading(strings.masbooqWhenDidYouJoin),
                for (final point in EntryPoint.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: entry == point,
                    leading: Icon(
                      entry == point
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    title: Text(arrivalLabel(point)),
                    onTap: () => update(() => entry = point),
                  ),
                text(strings.masbooqChooseMissedIfTheImamRoseBefore),
              ]),
              gap,
              home.panel(
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading(resultText(plan)),
                      gap,
                      text(nextAction(plan)),
                      gap,
                      FilledButton.icon(
                        icon: const Icon(Icons.format_list_numbered),
                        label: Text(strings.masbooqStepByStep),
                        onPressed: () => openGuide(
                          name,
                          masbooqSteps(plan),
                          '${schoolReference(school)} · Bukhari 636, 783 · Muslim 602 · Kuwaiti Fiqh Encyclopedia 37, Masbuq',
                          school: school,
                        ),
                      ),
                      for (final n in plan.completion) ...[
                        const Divider(height: 24),
                        Text(
                          strings.masbooqRakAhN(n),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.colors.primary,
                          ),
                        ),
                        text(unitSummary(plan, n)),
                      ],
                    ],
                  ),
                ),
                color: context.colors.primaryContainer,
              ),
              gap,
              text(strings.masbooqForFullLengthDailyFardPrayersJoining),
            ],
          );
        },
      ),
    );
  }

  String unitSummary(MasbooqPlan plan, int n) => [
    switch (plan.surah(n)) {
      ExtraSurah.include => strings.masbooqAlFatihahAndASurah,
      ExtraSurah.missedSunnah => strings.masbooqAlFatihahAndASurahIfMissed,
      ExtraSurah.none => strings.masbooqAlFatihah,
    },
    if (plan.qunoot(n) == FajrDua.afterBow) strings.masbooqQunootAfterRukoo,
    if (plan.qunoot(n) == FajrDua.beforeBow) strings.masbooqQunootBeforeRukoo,
    if (n == plan.prayer.units)
      strings.masbooqFinalSittingAndSalam
    else if (plan.sitAfter(n))
      strings.masbooqSitForTashahhudThenStand
    else
      strings.masbooqStandAfterTheSecondSujood,
  ].join(' · ');

  String followerReading(_School school) => switch (school) {
    _School.shafii => strings.masbooqBeginAlFatihahImmediatelyAndQuietlyEven,
    _School.hanafi => strings.masbooqLetTheImamReciteOnYourBehalf,
    _School.maliki => strings.masbooqListenDuringAudibleRecitationInSilentUnits,
    _School.hanbali => strings.masbooqListenWhileTheImamRecitesAloudRecite,
    _School.general => throw ArgumentError('Choose a school'),
  };

  List<_Instruction> masbooqSteps(MasbooqPlan plan) {
    final school = plan.school;
    final total = plan.prayer.units;
    final joined = plan.joined;
    final start = joinSteps(school);
    return [
      _Instruction(
        resultText(plan),
        '${prayerLabel(plan.prayer)} · ${strings.masbooqImamSRakAhJoined(joined)}\n${arrivalLabel(plan.entry)}\n\n${nextAction(plan)}',
      ),
      start.first,
      if (plan.entry == EntryPoint.bowing) start[1],
      if (plan.entry == EntryPoint.afterBow)
        _Instruction(
          strings.masbooqJoinWithoutCounting,
          strings.masbooqFollowTheCurrentPostureIncludingAnyRemaining(joined),
          illustration: joined == total ? 4 : null,
        ),
      for (int r = total - plan.caught + 1; r <= total; r++)
        _Instruction(
          strings.masbooqWithImamROfTotal(r, total),
          [
            strings.masbooqYourCountRPlanRemainingTotal(
              r - plan.remaining,
              total,
            ),
            if (r != joined || plan.entry == EntryPoint.standing)
              followerReading(school),
            strings.masbooqFollowTheImamInRukooRisingAnd,
            if (plan.prayer == DailyFard.fajr && r == 2)
              strings.masbooqIfTheImamPausesForQunootStay,
            if (r == total)
              strings.masbooqSitWithTheImamForTheFinal
            else if (r == 2)
              strings.masbooqSitForTashahhudWithTheImamEven
            else
              strings.masbooqStandForTheNextUnitWithThe,
          ].join('\n\n'),
          illustration: r == 2 || r == total ? 4 : 3,
        ),
      if (plan.remaining == 0)
        _Instruction(
          strings.masbooqFinishWithTheImam,
          strings.masbooqYouCaughtEveryRakAhCompleteThe,
          illustration: 5,
        )
      else ...[
        lateRule(school),
        ...prayerSteps(
          total,
          school: school,
          plan: plan,
          fajr: plan.prayer == DailyFard.fajr,
        ),
      ],
    ];
  }

  _Instruction completionNote(MasbooqPlan plan, int n) {
    final k = n - plan.caught;
    final m = plan.remaining;
    final finalUnit = n == plan.prayer.units;
    return _Instruction(
      strings.masbooqOnYourOwnKOfM(k, m),
      [
        strings.masbooqYourCountNPlanPrayerUnits(n, plan.prayer.units),
        if (k == 1) strings.masbooqStandWithoutRestartingThePrayer,
        switch (plan.volume(n)) {
          RecitationVolume.quiet => strings.masbooqReciteQuietly,
          RecitationVolume.audible =>
            strings.masbooqReciteAudiblyWithoutDisturbingOthers,
          RecitationVolume.either =>
            strings.masbooqYouMayReciteQuietlyOrAudiblyAvoid,
        },
        if (plan.prayer == DailyFard.fajr &&
            plan.caught == 1 &&
            plan.school == _School.shafii)
          strings.masbooqRepeatQunootAfterRukooEvenIfYou
        else if (plan.prayer == DailyFard.fajr &&
            plan.caught == 1 &&
            plan.school == _School.maliki)
          strings.masbooqThisExampleFollowsTheMalikiViewThat,
        if (finalUnit)
          strings.masbooqAfterBothProstrationsSitForTheFinal
        else if (plan.sitAfter(n))
          strings.masbooqAfterBothProstrationsSitForTashahhudBefore
        else
          strings.masbooqAfterTheSecondProstrationStandForThe,
      ].join('\n\n'),
    );
  }
}
