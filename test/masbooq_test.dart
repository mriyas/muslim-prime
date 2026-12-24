import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/masbooq.dart';

void main() {
  test('Daily fard counts and the boundary at Rukoo for every school', () {
    expect(DailyFard.values.map((p) => p.units), [2, 4, 4, 3, 4]);
    var checked = 0;
    for (final school in WorshipSchool.values.skip(1)) {
      for (final p in DailyFard.values) {
        for (int r = 1; r <= p.units; r++) {
          for (final when in EntryPoint.values) {
            final plan = MasbooqPlan(school, p, r, when);
            final caught = p.units - r + (when == EntryPoint.afterBow ? 0 : 1);
            expect(plan.caught, caught);
            expect(plan.remaining + plan.caught, p.units);
            expect(plan.completion.length, plan.remaining);
            expect(plan.completion.where(plan.sitAfter), [
              if (caught < 2 && p.units > 2) 2,
              if (caught < p.units) p.units,
            ]);
            for (final n in plan.completion) {
              final reading = school == WorshipSchool.shafii ? n : n - caught;
              expect(plan.readingUnit(n), reading);
              if (p == DailyFard.dhuhr || p == DailyFard.asr || reading > 2) {
                expect(plan.volume(n), RecitationVolume.quiet);
              }
              if (n - caught > 2) {
                expect(plan.surah(n), ExtraSurah.none);
              }
              if (p != DailyFard.fajr || n != 2) {
                expect(plan.qunoot(n), FajrDua.none);
              }
            }
            checked++;
          }
        }
      }
    }
    expect(checked, 204);
  });
  test(
    'Last Maghrib unit caught, two more sittings and school-specific reading',
    () {
      for (final school in WorshipSchool.values.skip(1)) {
        final p = MasbooqPlan(school, DailyFard.maghrib, 3, EntryPoint.bowing);
        expect(p.completion.where(p.sitAfter), [2, 3]);
        expect(p.surah(2), ExtraSurah.include);
        expect(
          p.surah(3),
          school == WorshipSchool.shafii
              ? ExtraSurah.missedSunnah
              : ExtraSurah.include,
        );
        expect(p.volume(3), switch (school) {
          WorshipSchool.shafii => RecitationVolume.quiet,
          WorshipSchool.maliki => RecitationVolume.audible,
          _ => RecitationVolume.either,
        });
      }
    },
  );
  test('Qunoot after catching only the final Fajr unit or none', () {
    for (final s in WorshipSchool.values.skip(1)) {
      expect(
        MasbooqPlan(s, DailyFard.fajr, 2, EntryPoint.standing).qunoot(2),
        s == WorshipSchool.shafii ? FajrDua.afterBow : FajrDua.none,
      );
    }
    expect(
      MasbooqPlan(
        WorshipSchool.maliki,
        DailyFard.fajr,
        2,
        EntryPoint.afterBow,
      ).qunoot(2),
      FajrDua.beforeBow,
    );
  });
  test('Invalid inputs cannot produce a plan', () {
    expect(
      () => MasbooqPlan(
        WorshipSchool.general,
        DailyFard.fajr,
        1,
        EntryPoint.bowing,
      ),
      throwsArgumentError,
    );
    expect(
      () => MasbooqPlan(
        WorshipSchool.maliki,
        DailyFard.fajr,
        3,
        EntryPoint.bowing,
      ),
      throwsRangeError,
    );
  });
}
