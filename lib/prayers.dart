import 'package:adhan/adhan.dart';
import 'package:hijri/hijri_array.dart';
import 'package:hijri/hijri_calendar.dart';

const methods = {
  'Muslim World League': CalculationMethod.muslim_world_league,
  'Karachi': CalculationMethod.karachi,
  'Dubai': CalculationMethod.dubai,
  'Egypt': CalculationMethod.egyptian,
  'North America': CalculationMethod.north_america,
  'Singapore': CalculationMethod.singapore,
  'Kuwait': CalculationMethod.kuwait,
};
const prayerNames = [
  ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'],
  ['സുബ്ഹ്', 'സൂര്യോദയം', 'ളുഹർ', 'അസർ', 'മഗ്‌രിബ്', 'ഇശാ'],
  ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'],
];
const obligations = [0, 2, 3, 4, 5];
String two(int n) => n.toString().padLeft(2, '0');
String clockDigits(DateTime d) {
  final hour = d.hour % 12;
  return '${hour == 0 ? 12 : hour}:${two(d.minute)}';
}

String clockPeriod(DateTime d) => d.hour < 12 ? 'AM' : 'PM';
String clockTime(DateTime d) => '${clockDigits(d)} ${clockPeriod(d)}';

// Keep the time together and left-to-right inside a translated sentence.
String inlineClockTime(DateTime d) =>
    '\u2066${clockDigits(d)}\u00a0${clockPeriod(d)}\u2069';

DateTime dayPlus(DateTime day, int offset) =>
    DateTime(day.year, day.month, day.day + offset);

class Schedule {
  final Coordinates point;
  final String method;
  final bool hanafi;
  Schedule(this.point, this.method, this.hanafi);
  List<DateTime> times(DateTime day, {Duration? utcOffset}) {
    final params = methods[method]!.getParameters()
      ..madhab = hanafi ? Madhab.hanafi : Madhab.shafi;
    final p = PrayerTimes(
      point,
      DateComponents.from(day),
      params,
      utcOffset: utcOffset,
    );
    return [p.fajr, p.sunrise, p.dhuhr, p.asr, p.maghrib, p.isha];
  }

  (int, DateTime) next(DateTime now) {
    final today = times(now);
    for (final i in obligations) {
      if (today[i].isAfter(now)) return (i, today[i]);
    }
    return (0, times(dayPlus(now, 1)).first);
  }

  List<Map<String, Object>> events(
    DateTime now,
    int lang,
    int mask,
    int lead, {
    List<String>? names,
    bool? rtl,
    bool includeToday = false,
  }) {
    final result = <Map<String, Object>>[];
    final labels = names ?? prayerNames[lang];
    final formatTime = (rtl ?? lang == 2) ? inlineClockTime : clockTime;
    for (int d = 0; d < 35; d++) {
      try {
        final list = times(dayPlus(now, d));
        for (final i in obligations) {
          final time = list[i];
          if (!includeToday && !time.isAfter(now)) continue;
          final enabled = mask & (1 << i) != 0;
          void add(int minutes) {
            final at = time.subtract(Duration(minutes: minutes));
            if (at.isAfter(now) || includeToday && minutes == 0) {
              result.add({
                'index': i,
                'at': at.millisecondsSinceEpoch,
                'title': '${labels[i]} · ${formatTime(time)}',
                'alert': enabled && at.isAfter(now),
                'early': minutes > 0,
              });
            }
          }

          if (enabled && lead > 0) add(lead);
          add(0);
        }
      } catch (_) {
        break;
      } // No sunrise or sunset at extreme latitudes.
    }
    result.sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
    return result;
  }
}

String hijri(DateTime date, int adjustment, int lang, {List<String>? months}) {
  final h = HijriCalendar.fromDate(dayPlus(date, adjustment));
  final month =
      months?[h.hMonth - 1] ??
      [
        h.longMonthName,
        'മുഹറം സഫർ റബീഉൽഅവ്വൽ റബീഉൽആഖിർ ജമാദുൽഊല ജമാദുൽആഖിർ റജബ് ശഅബാൻ റമദാൻ ശവ്വാൽ ദുൽഖഅദ ദുൽഹിജ്ജ'
            .split(' ')[h.hMonth - 1],
        arMonthNames[h.hMonth]!,
      ][lang];
  return '${h.hDay} $month ${h.hYear}';
}
