/// The stored names are shared with the worship and purification selector.
enum WorshipSchool { general, shafii, hanafi, maliki, hanbali }

enum EntryPoint { standing, bowing, afterBow }

enum RecitationVolume { quiet, audible, either }

enum ExtraSurah { include, missedSunnah, none }

enum FajrDua { beforeBow, afterBow, none }

/// Daily fard prayers in the same order as obligations in prayers.dart.
enum DailyFard {
  fajr(2, true),
  dhuhr(4, false),
  asr(4, false),
  maghrib(3, true),
  isha(4, true);

  const DailyFard(this.units, this.audibleOpening);
  final int units;
  final bool audibleOpening;
}

class MasbooqPlan {
  final WorshipSchool school;
  final DailyFard prayer;
  final int joined;
  final EntryPoint entry;
  MasbooqPlan(this.school, this.prayer, this.joined, this.entry) {
    if (school == WorshipSchool.general) throw ArgumentError('Select a school');
    RangeError.checkValueInInterval(joined, 1, prayer.units, 'joined');
  }
  int get remaining => joined - (entry == EntryPoint.afterBow ? 0 : 1);
  int get caught => prayer.units - remaining;
  bool get shafii => school == WorshipSchool.shafii;
  // Physical units are counted continuously, including units behind the imam.
  // Recitation may instead follow the order of the missed opening units.
  Iterable<int> get completion sync* {
    for (int n = caught + 1; n <= prayer.units; n++) {
      yield n;
    }
  }

  int readingUnit(int n) => shafii ? n : n - caught;
  bool sitAfter(int n) => n == 2 || n == prayer.units;
  ExtraSurah surah(int n) {
    if (readingUnit(n) <= 2) return ExtraSurah.include;
    if (shafii && n - caught <= 2) return ExtraSurah.missedSunnah;
    return ExtraSurah.none;
  }

  RecitationVolume volume(int n) {
    if (!prayer.audibleOpening || readingUnit(n) > 2) {
      return RecitationVolume.quiet;
    }
    if (school == WorshipSchool.maliki) return RecitationVolume.audible;
    if (shafii) {
      return caught == 0 ? RecitationVolume.audible : RecitationVolume.quiet;
    }
    return RecitationVolume.either;
  }

  FajrDua qunoot(int n) {
    if (prayer != DailyFard.fajr || n != 2) return FajrDua.none;
    if (shafii) return FajrDua.afterBow;
    if (school == WorshipSchool.maliki && caught == 0) return FajrDua.beforeBow;
    return FajrDua.none;
  }
}
