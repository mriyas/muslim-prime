import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'arabic_font.dart';
import 'coach.dart';
import 'corpus.dart';
import 'dua_catalog.dart';
import 'giving.dart';
import 'journey_data.dart';
import 'languages.dart';
import 'lessons.dart';
import 'main.dart' show pine, ink, paper;
import 'masbooq.dart';
import 'ornament.dart';
import 'practice.dart';
import 'prayer_location.dart';
import 'prayers.dart';
import 'quran_data.dart' show surahStarts, surahTitles;
import 'reader.dart';
import 'recitation.dart' show khatamRead, Recitations, surah, ayah, reference;
import 'sky.dart';
import 'voice.dart' show speech;

part 'devotions.dart';
part 'fiqh.dart';
part 'growth.dart';
part 'journey.dart';
part 'learning.dart';
part 'masbooq_guide.dart';
part 'mentor.dart';
part 'pilgrimage.dart';
part 'prayer_help.dart';
part 'prayer_school.dart';
part 'prayer_types.dart';
part 'ramadan.dart';
part 'rehearsal.dart';
part 'shelves.dart';
part 'worship.dart';
part 'worship_steps.dart';

const gold = Color(0xffffdf9b), muted = Color(0xff57736d);
const titleStyle = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  color: ink,
  letterSpacing: -.4,
);
const gap = SizedBox(height: 16);
const bridge = MethodChannel('prime/daily');

class Daily extends StatefulWidget {
  static Future<void> recitation(
    GlobalKey<State<Daily>> key,
    SharedPreferences prefs,
    int id,
    PhoneSession session,
  ) async {
    final home = key.currentState as _DailyState?;
    if (home == null) return;
    await home.page(
      home.t('Recitation check', 'പാരായണ പരിശീലനം', 'مراجعة التلاوة'),
      (_) => _Academy(home, prefs, recitation: id, session: session),
    );
  }

  final String? Function()? voicePath;
  final Widget study;
  final int lang;
  final Corpus? corpus;
  final Speaker speak;
  final ValueChanged<Passage>? ask;
  final VoidCallback stop, quran, hadith;
  final ValueChanged<int>? onLanguage;
  final bool recording;
  final PrayerGeocoder geocoder;
  const Daily({
    super.key,
    this.geocoder = const PrayerGeocoder(),
    this.ask,
    this.voicePath,
    required this.study,
    required this.lang,
    required this.corpus,
    required this.speak,
    required this.stop,
    required this.onLanguage,
    required this.quran,
    required this.hadith,
    required this.recording,
  });
  @override
  State<Daily> createState() => _DailyState();
}

class _DailyState extends State<Daily> {
  void refreshSeason() {
    if (mounted) setState(() {});
  }

  int tab = 0, adjustment = 0, mask = 0, lead = 0;
  String method = methods.keys.first;
  bool hanafi = false, sound = true, precise = true;
  Coordinates? point;
  bool showPlaceName = true;
  Future<String?>? _placeName;
  SharedPreferences? prefs;
  late final AppLifecycleListener lifecycle;
  DateTime now = DateTime.now();
  late final Timer ticker;
  Schedule? get schedule =>
      point == null ? null : Schedule(point!, method, hanafi);
  int get lang => widget.lang;
  String t(String en, String ml, String ar) => [en, ml, ar][lang];
  TextDirection get dir => lang == 2 ? TextDirection.rtl : TextDirection.ltr;
  String get prayers => t('Prayers', 'നമസ്കാരം', 'الصلاة');
  String get locate => t('Set location', 'സ്ഥലം നൽകുക', 'حدد الموقع');
  String get qibla => t('Qibla', 'ഖിബ്‌ല', 'القبلة');
  String get tasbeeh => t('Tasbeeh', 'തസ്ബീഹ്', 'التسبيح');
  String get calendar => t('Calendar', 'കലണ്ടർ', 'التقويم');
  String get duas => t('Duas', 'ദുആകൾ', 'الأدعية');
  String get morning => t('Morning Adhkar', 'പ്രഭാത ദിക്റുകൾ', 'أذكار الصباح');
  String get evening => t('Evening Adhkar', 'സായാഹ്ന ദിക്റുകൾ', 'أذكار المساء');
  String get settings => t('Prayer settings', 'ക്രമീകരണം', 'إعدادات الصلاة');

  // Resolve only when a location label is shown. Share the request across
  // the timetable, settings and live compass without storing the address.
  Future<String?>? get placeName {
    if (point == null || !showPlaceName || !widget.geocoder.available) {
      return null;
    }
    return _placeName ??= widget.geocoder.lookup(point!, lang);
  }

  Widget locationLabel(
    Coordinates? location,
    Future<String?>? name, {
    bool center = false,
    VoidCallback? retry,
  }) {
    if (location == null) return Text(locate);
    final coordinates = Text(
      '${location.latitude.toStringAsFixed(3)}°, ${location.longitude.toStringAsFixed(3)}°',
      textDirection: TextDirection.ltr,
    );
    if (name == null) return coordinates;
    return FutureBuilder<String?>(
      future: name,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Text(
            t('Finding place…', 'സ്ഥലം കണ്ടെത്തുന്നു…', 'جارٍ تحديد الموقع…'),
          );
        }
        final label = snapshot.data;
        if (label == null) {
          if (retry == null) return coordinates;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              coordinates,
              TextButton.icon(
                icon: const Icon(Icons.refresh),
                onPressed: retry,
                label: Text(
                  t(
                    'Retry place lookup',
                    'വീണ്ടും തിരയുക',
                    'إعادة البحث عن المكان',
                  ),
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(label, textAlign: center ? TextAlign.center : TextAlign.start),
            if (widget.geocoder.usesGoogleMaps)
              const Text(
                'Google Maps',
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Color(0xff5e5e5e),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    restore();
    lifecycle = AppLifecycleListener(
      onResume: () {
        tick();
        sync();
      },
    );
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  void tick() {
    final date = DateTime.now();
    final changed = !DateUtils.isSameDay(date, now);
    if (changed ||
        tab == 0 && point != null ||
        tab == 1 && date.minute != now.minute) {
      setState(() => now = date);
    } else {
      now = date;
    }
    if (changed) sync();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    ticker.cancel();
    super.dispose();
  }

  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      prefs = p;
      if (p.containsKey('lat') && p.containsKey('lon')) {
        point = Coordinates(p.getDouble('lat')!, p.getDouble('lon')!);
        // Previously saved coordinates were for on-device calculations only.
        showPlaceName = p.getBool('showPlaceName') ?? false;
      }
      method = p.getString('method') ?? method;
      hanafi = p.getBool('hanafi') ?? false;
      adjustment = p.getInt('adjust') ?? 0;
      sound = p.getBool('sound') ?? true;
      mask = p.getInt('alerts') ?? 0;
      lead = p.getInt('lead') ?? 0;
    });
    final l = p.getInt('lang') ?? 0;
    if (l != lang) widget.onLanguage?.call(l);
    await sync();
  }

  @override
  void didUpdateWidget(Daily old) {
    super.didUpdateWidget(old);
    if (lang != old.lang || widget.geocoder != old.geocoder) {
      _placeName = null;
    }
    if (lang != old.lang) {
      prefs?.setInt('lang', lang);
      sync();
    }
  }

  Future<void> sync() async {
    if (!Platform.isAndroid || prefs == null) return;
    try {
      final value = await bridge.invokeMethod<bool>('sync', {
        'events': jsonEncode(
          schedule?.events(DateTime.now(), lang, mask, lead) ?? [],
        ),
        'sound': sound,
      });
      if (mounted && value != precise) setState(() => precise = value ?? false);
    } on PlatformException {
      if (mounted) message('Android reminders unavailable');
    }
  }

  void message(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  Future<void> page(String name, WidgetBuilder body) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (c) => Directionality(
          textDirection: dir,
          child: Scaffold(
            appBar: AppBar(title: Text(name, style: titleStyle)),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Builder(builder: body),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    widget.stop();
    if (mounted) setState(() {});
  }

  Widget panel(Widget child, {Color color = Colors.white, VoidCallback? tap}) =>
      Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: color == Colors.white
                ? const Color(0xffe3eae3)
                : Colors.transparent,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: tap, child: child),
      );
  Widget tool(
    String name,
    IconData icon,
    VoidCallback open,
    Color bg,
    Color fg,
  ) => Expanded(
    child: InkWell(
      onTap: open,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 57,
            height: 57,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: fg, size: 27),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
  Widget get language => DropdownButtonHideUnderline(
    child: DropdownButton<int>(
      value: lang,
      style: const TextStyle(
        color: ink,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      items: [
        for (int i = 0; i < 3; i++)
          DropdownMenuItem(value: i, child: Text(languages[i])),
      ],
      onChanged: widget.onLanguage == null
          ? null
          : (v) => widget.onLanguage!(v!),
    ),
  );
  Widget header() => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/prime_launcher.png',
          width: 38,
          height: 38,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 9),
      const Expanded(
        child: Text(
          'Muslim Prime',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: ink,
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: DropdownButtonHideUnderline(child: language),
        ),
      ),
    ],
  );
  String dateLabel(DateTime d) =>
      MaterialLocalizations.of(context).formatMediumDate(d);
  Widget hero() {
    (int, DateTime)? next;
    List<DateTime>? times;
    try {
      next = schedule?.next(now);
      times = schedule?.times(now);
    } catch (_) {
      next = null;
    }
    final remaining = next?.$2.difference(now);
    final names = prayerNames[lang];
    final target = next?.$1;
    return panel(
      Column(
        children: [
          CustomPaint(
            painter: Skyline(lang == 2),
            child: Container(
              alignment: AlignmentDirectional.centerStart,
              constraints: const BoxConstraints(minHeight: 202),
              padding: const EdgeInsets.all(21),
              child: FractionallySizedBox(
                widthFactor: .61,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('NEXT PRAYER', 'അടുത്ത നമസ്കാരം', 'الصلاة القادمة'),
                      style: TextStyle(
                        fontSize: 12,
                        color: gold,
                        fontWeight: FontWeight.w700,
                        letterSpacing: lang == 0 ? 1.8 : 0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (next == null) ...[
                      Text(
                        point == null
                            ? t('Prayer times', 'നമസ്കാര സമയം', 'مواقيت الصلاة')
                            : t(
                                'Times unavailable',
                                'സമയം ലഭ്യമല്ല',
                                'الأوقات غير متاحة',
                              ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      gap,
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: ink,
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                        ),
                        onPressed: configure,
                        icon: const Icon(Icons.location_on_outlined, size: 17),
                        label: Text(locate),
                      ),
                    ] else ...[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          names[next.$1],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 37,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      Text(
                        clockTime(next.$2),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                        ),
                      ),
                      gap,
                      Text(
                        '${t("In", "ശേഷം", "بعد")}  ${two(remaining!.inHours)}:${two(remaining.inMinutes % 60)}:${two(remaining.inSeconds % 60)}',
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: gold,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (times != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 0, 9, 15),
              child: Row(
                children: [
                  for (final i in obligations)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: target == i ? gold : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            Text(
                              names[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: target == i ? ink : Colors.white70,
                              ),
                            ),
                            Text(
                              clockTime(times[i]),
                              style: TextStyle(
                                color: target == i ? ink : Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      color: const Color(0xff073e41),
      tap: () => select(1),
    );
  }

  Widget supportCard() => panel(
    Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            t(
              'Your support helps us maintain Muslim Prime and reach more of the Ummah. May Allah reward your generosity.',
              'മുസ്‌ലിം പ്രൈമിന്റെ പരിപാലനത്തിനും ഉമ്മത്തിലെ കൂടുതൽ പേരിലേക്ക് ആപ്പ് എത്തിക്കാനും നിങ്ങളുടെ സഹായം ഉപകരിക്കും. അല്ലാഹു നിങ്ങൾക്ക് അർഹമായ പ്രതിഫലം നൽകട്ടെ.',
              'بدعمكم نواصل صيانة تطبيق مسلم برايم ونصل إلى المزيد من أبناء أمتنا. جزاكم الله خيرًا.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: ink, height: 1.5),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () =>
                external(Uri.https('buymeacoffee.com', '/muslimprime')),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffffdd00),
              foregroundColor: Colors.black,
              minimumSize: const Size(0, 48),
            ),
            icon: const Icon(Icons.coffee_outlined),
            label: const Text(
              'Buy me a coffee',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );

  Widget today() => ListView(
    key: const PageStorageKey('today'),
    padding: const EdgeInsets.fromLTRB(18, 9, 18, 24),
    children: [
      header(),
      InkWell(
        onTap: openCalendar,
        child: Padding(
          padding: const EdgeInsets.only(top: 3, bottom: 16),
          child: Wrap(
            spacing: 7,
            children: [
              Text(dateLabel(now), style: const TextStyle(color: muted)),
              const Text('·'),
              Text(
                hijri(now, adjustment, lang),
                style: const TextStyle(
                  color: pine,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      hero(),
      if (ramadanActive) ...[gap, seasonLink()],
      const SizedBox(height: 23),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tool(
            qibla,
            Icons.explore_outlined,
            openCompass,
            const Color(0xffd4ebe2),
            pine,
          ),
          tool(
            tasbeeh,
            Icons.blur_circular_rounded,
            openCounter,
            const Color(0xfff6e6c8),
            const Color(0xff935c1b),
          ),
          tool(
            duas,
            Icons.volunteer_activism_outlined,
            () => readCollection(-1),
            const Color(0xffe6e3f6),
            const Color(0xff5b548d),
          ),
          tool(
            calendar,
            Icons.calendar_month_outlined,
            openCalendar,
            const Color(0xffdcebf5),
            const Color(0xff2d607b),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [growthLink(), gap, learningLink()],
      ),
      if (!ramadanActive) ...[gap, seasonLink()],
      gap,
      journeyLink(),
      const SizedBox(height: 18),
      verse(),
      const SizedBox(height: 23),
      Text(
        t('Daily Adhkar', 'ദിവസേനയുള്ള ദിക്റുകൾ', 'الأذكار اليومية'),
        style: titleStyle,
      ),
      const SizedBox(height: 11),
      panel(
        Column(
          children: [
            for (int i = 0; i < 2; i++) ...[
              if (i == 1) const Divider(indent: 60, height: 1, color: paper),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 19,
                  vertical: 5,
                ),
                leading: Icon(
                  i == 0 ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                  color: i == 0 ? const Color(0xffb87929) : pine,
                ),
                title: Text(
                  i == 0 ? morning : evening,
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => readCollection(i),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      supportCard(),
    ],
  );
  Future<void> preview() async {
    if (await bridge.invokeMethod<bool>('preview', true) != true || !mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('Adhan preview', 'ബാങ്ക് കേൾക്കുക', 'معاينة الأذان')),
        content: const SingleChildScrollView(
          child: SelectableText(
            'Azan.ogg · Andrewler (2022)\nWikimedia Commons · CC BY-SA 4.0\nhttps://commons.wikimedia.org/wiki/File:Azan.ogg\nhttps://creativecommons.org/licenses/by-sa/4.0/',
          ),
        ),
        actions: [
          FilledButton.icon(
            onPressed: () => Navigator.pop(c),
            icon: const Icon(Icons.stop),
            label: Text(t('Stop', 'നിർത്തുക', 'إيقاف')),
          ),
        ],
      ),
    );
    await bridge.invokeMethod<bool>('preview', false);
  }

  void select(int i) {
    if (widget.recording) return;
    FocusScope.of(context).unfocus();
    widget.stop();
    if (i > 2) {
      if (widget.corpus == null) {
        message(
          t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'),
        );
        return;
      }
      (i == 3 ? widget.quran : widget.hadith)();
    } else {
      setState(() => tab = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      t('Today', 'ഇന്ന്', 'اليوم'),
      prayers,
      t('Ask AI', 'AI', 'اسأل'),
      t('Quran', 'ഖുർആൻ', 'القرآن'),
      t('Hadith', 'ഹദീസ്', 'الحديث'),
    ];
    const icons = [
      Icons.home_rounded,
      Icons.mosque_outlined,
      Icons.auto_awesome,
      Icons.menu_book_rounded,
      Icons.library_books_outlined,
    ];
    return Directionality(
      textDirection: dir,
      child: PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) select(0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: tab == 2 ? 1 : 0,
            children: [
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: tab == 1 ? timetable() : today(),
                  ),
                ),
              ),
              widget.study,
            ],
          ),
          bottomNavigationBar: NavigationBar(
            height: 70,
            selectedIndex: tab,
            onDestinationSelected: select,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            labelTextStyle: const WidgetStatePropertyAll(
              TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            destinations: [
              for (int i = 0; i < icons.length; i++)
                NavigationDestination(
                  icon: Icon(icons[i], color: pine),
                  label: labels[i],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget timetable() {
    List<DateTime>? times;
    try {
      times = schedule?.times(now);
    } catch (_) {}
    final next = times == null
        ? null
        : obligations.where((i) => times![i].isAfter(now)).firstOrNull;
    const icons = [
      Icons.wb_twilight,
      Icons.wb_sunny_outlined,
      Icons.light_mode,
      Icons.sunny_snowing,
      Icons.wb_twilight_rounded,
      Icons.nightlight_outlined,
    ];
    return ListView(
      key: const PageStorageKey('prayers'),
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Expanded(child: Text(prayers, style: titleStyle)),
            IconButton(
              tooltip: settings,
              onPressed: configure,
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
        Text('${dateLabel(now)} · ${hijri(now, adjustment, lang)}'),
        gap,
        panel(
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: locationLabel(point, placeName),
            subtitle: Text('$method · ${now.timeZoneName}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: configure,
          ),
        ),
        gap,
        if (times == null)
          FilledButton(
            onPressed: configure,
            child: Text(
              point == null
                  ? locate
                  : t(
                      'Times unavailable here',
                      'സമയം ലഭ്യമല്ല',
                      'الأوقات غير متاحة',
                    ),
            ),
          )
        else ...[
          panel(
            Column(
              children: [
                for (int i = 0; i < 6; i++)
                  ListTile(
                    tileColor: i == next
                        ? const Color(0xffe2f3eb)
                        : Colors.transparent,
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: i == next ? pine : paper,
                      child: Icon(
                        icons[i],
                        color: i == next ? gold : pine,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      prayerNames[lang][i],
                      style: TextStyle(
                        fontWeight: i == next
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(clockTime(times[i]), style: titleStyle),
                        if (i == 1 || !Platform.isAndroid)
                          const SizedBox(width: 48)
                        else
                          IconButton(
                            tooltip: t(
                              'Toggle reminder',
                              'ഓർമ്മപ്പെടുത്തൽ',
                              'تبديل التذكير',
                            ),
                            onPressed: () => toggle(i),
                            icon: Icon(
                              mask & (1 << i) == 0
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: pine,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          gap,
          growthLink(),
          gap,
          if (Platform.isAndroid) ...[
            SwitchListTile(
              secondary: IconButton(
                tooltip: t('Preview', 'കേൾക്കുക', 'معاينة'),
                icon: const Icon(Icons.play_circle_outline),
                onPressed: preview,
              ),
              title: Text(t('Adhan sound', 'ബാങ്ക് ശബ്ദം', 'صوت الأذان')),
              subtitle: Text(
                t(
                  'Off uses your notification tone',
                  'ഓഫ് ചെയ്താൽ അറിയിപ്പ് ശബ്ദം',
                  'عند الإيقاف تستخدم نغمة الإشعارات',
                ),
              ),
              value: sound,
              onChanged: (v) {
                setState(() => sound = v);
                prefs?.setBool('sound', v);
                sync();
              },
            ),
            ListTile(
              title: Text(
                t('Early reminder', 'മുൻകൂർ അറിയിപ്പ്', 'تذكير مبكر'),
              ),
              trailing: DropdownButton<int>(
                value: lead,
                items: [
                  for (final n in [0, 10, 15, 30])
                    DropdownMenuItem(
                      value: n,
                      child: Text(n == 0 ? '—' : '$n min'),
                    ),
                ],
                onChanged: (v) {
                  setState(() => lead = v!);
                  prefs?.setInt('lead', lead);
                  sync();
                },
              ),
            ),
            if (!precise)
              TextButton(
                onPressed: () => bridge.invokeMethod('exact'),
                child: Text(
                  t(
                    'Allow exact alarms to prevent delays',
                    'കൃത്യ സമയത്തിന് അനുമതി നൽകുക',
                    'اسمح بالمنبهات الدقيقة لتجنب التأخير',
                  ),
                ),
              ),
            Text(
              t(
                'Tap a bell for alerts. Open the app every 35 days and after traveling to refresh times. Android may shorten audio.',
                'ബെൽ അമർത്തി അറിയിപ്പുകൾ നേടുക. യാത്രയ്ക്ക് ശേഷവും 35 ദിവസത്തിലൊരിക്കലും ആപ്പ് തുറക്കുക.',
                'اضغط الجرس للتنبيهات. افتح التطبيق كل ٣٥ يوماً وبعد السفر لتحديث الأوقات.',
              ),
              style: const TextStyle(color: muted),
            ),
          ],
        ],
        gap,
        OutlinedButton.icon(
          onPressed: configure,
          icon: const Icon(Icons.tune),
          label: Text(settings),
        ),
      ],
    );
  }

  Future<void> toggle(int i) async {
    if (mask & (1 << i) == 0 &&
        await bridge.invokeMethod<bool>('enable') != true) {
      if (mounted) {
        message(
          t(
            'Enable notifications in Android settings',
            'അറിയിപ്പുകൾ അനുവദിക്കുക',
            'فعّل الإشعارات في الإعدادات',
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => mask ^= 1 << i);
    prefs?.setInt('alerts', mask);
    sync();
  }

  Future<void> configure() async {
    var selected = point, editing = point == null;
    var showName = showPlaceName && widget.geocoder.available;
    var lat = point?.latitude.toString() ?? '',
        lon = point?.longitude.toString() ?? '';
    var preview = placeName;
    var choice = method, asr = hanafi, loading = false;
    String? error;

    void selectPoint(Coordinates value) {
      if (selected?.latitude != value.latitude ||
          selected?.longitude != value.longitude) {
        preview = null;
      }
      selected = value;
      lat = value.latitude.toString();
      lon = value.longitude.toString();
      if (showName) preview ??= widget.geocoder.lookup(value, lang);
      editing = false;
      error = null;
    }

    await page(
      settings,
      (c) => StatefulBuilder(
        builder: (c, update) {
          bool acceptCoordinates() {
            final a = double.tryParse(lat), b = double.tryParse(lon);
            if (a == null ||
                b == null ||
                !a.isFinite ||
                !b.isFinite ||
                a.abs() > 90 ||
                b.abs() > 180) {
              update(
                () => error = t(
                  'Enter valid coordinates',
                  'ശരിയായ സ്ഥലം നൽകുക',
                  'أدخل إحداثيات صحيحة',
                ),
              );
              return false;
            }
            selectPoint(Coordinates(a, b));
            return true;
          }

          Widget field(
            String value,
            String label,
            ValueChanged<String> onChanged,
          ) => Expanded(
            child: TextFormField(
              initialValue: value,
              onChanged: onChanged,
              textDirection: TextDirection.ltr,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: label,
                border: const OutlineInputBorder(),
              ),
            ),
          );
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                t(
                  'Use your current location once or enter coordinates. Times use the phone’s time zone.',
                  'സ്ഥലം കണ്ടെത്തുക അല്ലെങ്കിൽ അക്ഷാംശവും രേഖാംശവും നൽകുക. ഫോണിലെ സമയ മേഖല ഉപയോഗിക്കുന്നു.',
                  'استخدم موقعك مرة واحدة أو أدخل الإحداثيات. الأوقات حسب منطقة الهاتف الزمنية.',
                ),
              ),
              if (widget.geocoder.available)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    t(
                      'Show place name',
                      'സ്ഥലത്തിന്റെ പേര് കാണിക്കുക',
                      'عرض اسم المكان',
                    ),
                  ),
                  subtitle: Text(
                    widget.geocoder.usesGoogleMaps
                        ? t(
                            'Sends coordinates to Google Maps to find the place name.',
                            'സ്ഥലത്തിന്റെ പേര് കണ്ടെത്താൻ അക്ഷാംശവും രേഖാംശവും Google Maps-ലേക്ക് അയയ്ക്കും.',
                            'يرسل الإحداثيات إلى خرائط Google لمعرفة اسم المكان.',
                          )
                        : t(
                            'Your phone’s location service may look up coordinates online.',
                            'ഫോണിലെ ലൊക്കേഷൻ സേവനം ഓൺലൈനായി സ്ഥലം തിരഞ്ഞേക്കാം.',
                            'قد تبحث خدمة الموقع في هاتفك عن الإحداثيات عبر الإنترنت.',
                          ),
                  ),
                  value: showName,
                  onChanged: (value) => update(() {
                    showName = value;
                    if (showName && !editing) selectPoint(selected!);
                  }),
                ),
              if (!editing)
                panel(
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: locationLabel(
                      selected,
                      showName ? preview : null,
                      retry: () => update(() {
                        preview = widget.geocoder.lookup(selected!, lang);
                      }),
                    ),
                    trailing: IconButton(
                      tooltip: t(
                        'Edit coordinates',
                        'സ്ഥാനം തിരുത്തുക',
                        'تعديل الإحداثيات',
                      ),
                      onPressed: () => update(() => editing = true),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                ),
              gap,
              FilledButton.icon(
                onPressed: loading
                    ? null
                    : () async {
                        update(() {
                          loading = true;
                          error = null;
                        });
                        try {
                          var permission = await Geolocator.checkPermission();
                          if (permission == LocationPermission.denied) {
                            permission = await Geolocator.requestPermission();
                          }
                          if (permission != LocationPermission.whileInUse &&
                              permission != LocationPermission.always) {
                            throw StateError('permission');
                          }
                          final pos = await Geolocator.getCurrentPosition(
                            locationSettings: const LocationSettings(
                              accuracy: LocationAccuracy.high,
                              timeLimit: Duration(seconds: 20),
                            ),
                          );
                          if (!c.mounted) return;
                          selectPoint(
                            Coordinates(
                              double.parse(pos.latitude.toStringAsFixed(4)),
                              double.parse(pos.longitude.toStringAsFixed(4)),
                              validate: true,
                            ),
                          );
                        } catch (_) {
                          error = t(
                            'Check location access or enter coordinates below.',
                            'സ്ഥല അനുമതി പരിശോധിക്കുക',
                            'تحقق من إذن الموقع أو أدخل الإحداثيات',
                          );
                        }
                        if (c.mounted) update(() => loading = false);
                      },
                icon: const Icon(Icons.my_location),
                label: Text(
                  loading
                      ? '…'
                      : t('Use my location', 'എന്റെ സ്ഥലം', 'استخدم موقعي'),
                ),
              ),
              if (editing) ...[
                gap,
                Row(
                  children: [
                    field(
                      lat,
                      t('Latitude', 'അക്ഷാംശം', 'خط العرض'),
                      (v) => lat = v,
                    ),
                    const SizedBox(width: 10),
                    field(
                      lon,
                      t('Longitude', 'രേഖാംശം', 'خط الطول'),
                      (v) => lon = v,
                    ),
                  ],
                ),
                if (showName)
                  TextButton(
                    onPressed: loading
                        ? null
                        : () {
                            if (acceptCoordinates()) update(() {});
                          },
                    child: Text(
                      t(
                        'Preview place name',
                        'സ്ഥലത്തിന്റെ പേര് നോക്കുക',
                        'معاينة اسم المكان',
                      ),
                    ),
                  ),
              ],
              gap,
              DropdownButtonFormField<String>(
                initialValue: choice,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: t(
                    'Calculation method',
                    'കണക്കാക്കുന്ന രീതി',
                    'طريقة الحساب',
                  ),
                ),
                items: [
                  for (final m in methods.keys)
                    DropdownMenuItem(value: m, child: Text(m)),
                ],
                onChanged: (v) => choice = v!,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: asr,
                title: Text(t('Hanafi Asr', 'ഹനഫി അസർ', 'العصر الحنفي')),
                onChanged: (v) => update(() => asr = v),
              ),
              gap,
              if (error != null)
                Text(error!, style: const TextStyle(color: Colors.red)),
              FilledButton(
                onPressed: loading
                    ? null
                    : () {
                        if (editing && !acceptCoordinates()) return;
                        setState(() {
                          point = selected;
                          showPlaceName = showName;
                          _placeName = showName ? preview : null;
                          method = choice;
                          hanafi = asr;
                          now = DateTime.now();
                        });
                        prefs
                          ?..setDouble('lat', selected!.latitude)
                          ..setDouble('lon', selected!.longitude)
                          ..setBool('showPlaceName', showName)
                          ..setString('method', method)
                          ..setBool('hanafi', hanafi);
                        sync();
                        Navigator.pop(c);
                      },
                child: Text(t('Save', 'സംരക്ഷിക്കുക', 'حفظ')),
              ),
              if (point != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      point = null;
                      _placeName = null;
                      showPlaceName = true;
                      mask = 0;
                    });
                    prefs
                      ?..remove('lat')
                      ..remove('lon')
                      ..remove('showPlaceName')
                      ..remove('alerts');
                    sync();
                    Navigator.pop(c);
                  },
                  child: Text(
                    t(
                      'Clear location and alerts',
                      'സ്ഥലവും അറിയിപ്പുകളും നീക്കുക',
                      'حذف الموقع والتنبيهات',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> openCompass() async {
    if (point == null) await configure();
    if (point == null || !mounted) return;
    final angle = Qibla(point!).direction;
    final stream = Platform.isAndroid
        ? const EventChannel('prime/compass')
              .receiveBroadcastStream([point!.latitude, point!.longitude])
        : null;
    await page(
      qibla,
      (c) => StreamBuilder<dynamic>(
        stream: stream,
        builder: (context, data) {
          final heading = data.data as double?;
          final rotation =
              MediaQuery.orientationOf(context) == Orientation.portrait
              ? heading
              : null;
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(28),
            children: [
              Center(
                child: Container(
                  width: 248,
                  height: 248,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: pine,
                    border: Border.all(
                      width: 7,
                      color: const Color(0xffe7d8b6),
                    ),
                  ),
                  child: Transform.rotate(
                    angle: (angle - (rotation ?? 0)) * math.pi / 180,
                    child: const Icon(
                      Icons.navigation_rounded,
                      size: 125,
                      color: gold,
                    ),
                  ),
                ),
              ),
              gap,
              Text(
                '${angle.toStringAsFixed(1)}°',
                style: const TextStyle(fontSize: 40, color: pine),
                textAlign: TextAlign.center,
              ),
              Text(
                t(
                  'Clockwise from true north',
                  'വടക്കുനിന്ന് ഘടികാരദിശയിൽ',
                  'مع عقارب الساعة من الشمال الحقيقي',
                ),
                textAlign: TextAlign.center,
              ),
              gap,
              Text(
                rotation == null
                    ? t(
                        'Static bearing · point the top north.',
                        'മുകൾഭാഗം വടക്കോട്ട് വയ്ക്കുക',
                        'اتجاه ثابت · وجّه الأعلى شمالاً',
                      )
                    : t(
                        'Hold flat in portrait, away from metal. Calibrate with a figure eight.',
                        'ഫോൺ പരന്ന നിലയിൽ പിടിക്കുക. എട്ട് വരച്ച് കാലിബ്രേറ്റ് ചെയ്യുക.',
                        'أمسك الهاتف أفقياً بوضع رأسي بعيداً عن المعادن وحرّكه على شكل ٨.',
                      ),
                textAlign: TextAlign.center,
              ),
              gap,
              Center(child: locationLabel(point, placeName, center: true)),
            ],
          );
        },
      ),
    );
  }

  void openCalendar() {
    var selected = now;
    page(
      calendar,
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Center(
              child: Text(hijri(selected, adjustment, lang), style: titleStyle),
            ),
            CalendarDatePicker(
              initialDate: selected,
              firstDate: DateTime(1950),
              lastDate: DateTime(2070),
              onDateChanged: (v) => update(() => selected = v),
            ),
            ListTile(
              title: Text(
                t(
                  'Moon sighting adjustment',
                  'ചന്ദ്രദർശന വ്യത്യാസം',
                  'تعديل الرؤية',
                ),
              ),
              trailing: DropdownButton<int>(
                value: adjustment,
                items: [
                  for (int i = -2; i <= 2; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) {
                  setState(() => adjustment = v!);
                  prefs?.setInt('adjust', adjustment);
                  update(() {});
                },
              ),
            ),
            Center(
              child: Text(
                MaterialLocalizations.of(c).formatFullDate(selected),
                style: titleStyle,
              ),
            ),
            ...calendarTimes(selected),
          ],
        ),
      ),
    );
  }

  List<Widget> calendarTimes(DateTime day) {
    try {
      final list = schedule?.times(day);
      return [
        if (list != null)
          for (int i = 0; i < 6; i++)
            ListTile(
              title: Text(prayerNames[lang][i]),
              trailing: Text(clockTime(list[i])),
            ),
      ];
    } catch (_) {
      return [];
    }
  }
}
