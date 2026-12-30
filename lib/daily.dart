import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:clock/clock.dart' show clock;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'adhan_library.dart';
import 'adhan_sound.dart';
import 'ads.dart';
import 'app_language.dart';
import 'app_theme.dart';
import 'arabic_font.dart';
import 'challenge_questions.dart';
import 'challenge_round.dart';
import 'coach.dart';
import 'corpus.dart';
import 'divine_names.dart';
import 'dua_catalog.dart';
import 'giving.dart';
import 'hadith.dart';
import 'history.dart';
import 'journey_data.dart';
import 'l10n/generated/app_localizations.dart';
import 'lessons.dart';
import 'live.dart';
import 'localized_content.dart';
import 'masbooq.dart';
import 'ornament.dart';
import 'practice.dart';
import 'prayer_location.dart';
import 'prayers.dart';
import 'prophet_catalog.dart';
import 'prophets.dart';
import 'quran_data.dart' show surahStarts, surahTitles;
import 'quran_topics.dart';
import 'reader.dart';
import 'recitation.dart' show khatamRead, Recitations, surah, ayah, reference;
import 'sky.dart';
import 'stickers.dart';
import 'tasbeeh.dart';
import 'tasbeeh_voice.dart';
import 'verse_story.dart';
import 'voice.dart' show speech;

part 'alarm_guide.dart';
part 'daily_challenge.dart';
part 'devotions.dart';
part 'fiqh.dart';
part 'growth.dart';
part 'home_widgets.dart';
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
part 'tasbeeh_beads.dart';
part 'tasbeeh_options.dart';
part 'tasbeeh_screen.dart';
part 'worship.dart';
part 'worship_steps.dart';

enum _TilePalette {
  emerald(Color(0xff147263), Color(0xff073a36)),
  lapis(Color(0xff205c85), Color(0xff102d54)),
  amethyst(Color(0xff694880), Color(0xff38264e)),
  jade(Color(0xff187056), Color(0xff093e36)),
  copper(Color(0xff95502f), Color(0xff50291e)),
  turquoise(Color(0xff106e7b), Color(0xff103744)),
  rose(Color(0xff8f4164), Color(0xff4e243c)),
  sapphire(Color(0xff335f91), Color(0xff172e54)),
  olive(Color(0xff546f40), Color(0xff233e2b)),
  indigo(Color(0xff4b5697), Color(0xff272b5a)),
  saffron(Color(0xff935d20), Color(0xff57340f)),
  midnight(Color(0xff414a80), Color(0xff1e2247)),
  garnet(Color(0xff893d46), Color(0xff471c2a));

  const _TilePalette(this.highlight, this.base);
  final Color highlight;
  final Color base;
}

const titleStyle = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  letterSpacing: -.4,
);
const gap = SizedBox(height: 16);
const bridge = MethodChannel('prime/daily');

Widget _prayerTime(
  DateTime time, {
  TextStyle style = titleStyle,
  double periodSize = 12,
  bool stacked = false,
}) => Text.rich(
  TextSpan(
    text: clockDigits(time),
    children: [
      TextSpan(
        text: '${stacked ? '\n' : ' '}${clockPeriod(time)}',
        style: TextStyle(
          fontSize: periodSize,
          fontWeight: FontWeight.w800,
          letterSpacing: .4,
        ),
      ),
    ],
  ),
  style: style,
  textDirection: TextDirection.ltr,
  textAlign: TextAlign.center,
  semanticsLabel: clockTime(time),
);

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
      home.strings.dailyRecitationCheck,
      (_) => _Academy(home, prefs, recitation: id, session: session),
      settings: const WithoutAppBanner(),
    );
  }

  final String? Function()? voicePath;
  final Future<String?> Function()? tasbeehModel;
  final Widget study;
  final int lang;
  final AppLanguage? language;
  final Corpus? corpus;
  final Future<Corpus>? libraryReady;
  final Speaker speak;
  final ValueChanged<Passage>? ask;
  final VoidCallback stop, quran, hadith;
  final bool homeWidgets;
  final ValueChanged<bool>? onDashboardChanged;
  final ValueChanged<AppLanguage>? onLanguage;
  final bool recording;
  final PrayerGeocoder geocoder;
  const Daily({
    super.key,
    this.geocoder = const PrayerGeocoder(),
    this.ask,
    this.voicePath,
    this.tasbeehModel,
    required this.study,
    required this.lang,
    this.language,
    required this.corpus,
    this.libraryReady,
    required this.speak,
    required this.stop,
    required this.onLanguage,
    required this.quran,
    this.homeWidgets = false,
    this.onDashboardChanged,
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
  Future<AdhanRecording>? _selectedAdhan;
  Coordinates? point;
  bool showPlaceName = true;
  Future<String?>? _placeName;
  SharedPreferences? prefs;
  late final AppLifecycleListener lifecycle;
  DateTime now = clock.now();
  late final Timer ticker;
  Schedule? get schedule =>
      point == null ? null : Schedule(point!, method, hanafi);
  int get lang => widget.lang;
  AppLanguage get selectedLanguage =>
      widget.language ?? AppLanguage.forContent(lang);
  AppLocalizations get strings => selectedLanguage.strings;
  TextDirection get dir => Directionality.of(context);
  String get prayers => strings.prayers;
  String get locate => strings.setLocation;
  String get qibla => strings.qibla;
  String get tasbeeh => strings.tasbeeh;
  String get calendar => strings.calendar;
  String get duas => strings.duas;
  String get morning => strings.morning;
  String get evening => strings.evening;
  String get settings => strings.settings;

  // Reuse the confirmed tutorial name offline in the selected language.
  Future<String?>? get placeName {
    if (point == null || !showPlaceName) return null;
    final saved = prefs?.getStringList('prayerPlace');
    if (saved != null &&
        saved.length == 2 &&
        saved.first == selectedLanguage.code) {
      return _placeName ??= Future.value(saved.last);
    }
    if (!widget.geocoder.available) return null;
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
          return Text(strings.findingPlace);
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
                label: Text(strings.retryPlaceLookup),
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
              Text(
                'Google Maps',
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: context.colors.onSurfaceVariant,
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
    if (widget.homeWidgets) {
      widgetBridge.setMethodCallHandler((call) async {
        if (call.method == 'widgetReady') await handleWidget();
      });
    }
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
    final date = clock.now();
    final changed = !DateUtils.isSameDay(date, now);
    if (changed ||
        challengeDay(date) != challengeDay(now) ||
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
    if (widget.homeWidgets) widgetBridge.setMethodCallHandler(null);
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
        showPlaceName = p.getBool('showPlaceName') ?? true;
      }
      method = p.getString('method') ?? method;
      hanafi = p.getBool('hanafi') ?? false;
      adjustment = p.getInt('adjust') ?? 0;
      sound = p.getBool('sound') ?? true;
      mask = p.getInt('alerts') ?? 0;
      lead = p.getInt('lead') ?? 0;
    });
    final saved = AppLanguage.restore(p);
    if (saved != selectedLanguage) widget.onLanguage?.call(saved);
    if (!p.containsKey(AppLanguage.preference) && p.containsKey('lang')) {
      await p.setString(AppLanguage.preference, saved.code);
    }
    refreshWidgets();
    await sync();
  }

  @override
  void didUpdateWidget(Daily old) {
    super.didUpdateWidget(old);
    if (old.corpus != widget.corpus ||
        old.lang != lang ||
        widget.language != old.language) {
      refreshWidgets();
    }
    if (lang != old.lang || widget.geocoder != old.geocoder) {
      _placeName = null;
    }
    if (widget.language != old.language || lang != old.lang) {
      prefs?.setString(AppLanguage.preference, selectedLanguage.code);
      sync();
    }
  }

  Future<void> sync() async {
    if (!Platform.isAndroid || prefs == null) return;
    try {
      final value = await bridge.invokeMethod<bool>('sync', {
        'events': jsonEncode(
          schedule?.events(
                DateTime.now(),
                lang,
                mask,
                lead,
                names: strings.prayerLabels,
                rtl: dir == TextDirection.rtl,
                includeToday: true,
              ) ??
              [],
        ),
        'sound': sound,
        'nextLabel': strings.nextPrayer,
        'openPrime': strings.openPrime,
        'adhanLabel': strings.notificationAdhan,
        'stopLabel': strings.stopAudio,
        'remindersLabel': strings.prayerReminders,
      });
      if (mounted && value != precise) setState(() => precise = value ?? false);
    } on PlatformException {
      if (mounted) message(strings.androidRemindersUnavailable);
    }
  }

  void message(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<Passage> readVerse(int id) async {
    final library = widget.corpus ?? await widget.libraryReady;
    if (library == null) throw StateError('Library unavailable');
    return (await library.ref(surah(id), ayah(id))).single;
  }

  Future<void> page(
    String name,
    WidgetBuilder body, {
    TextStyle style = titleStyle,
    RouteSettings? settings,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: settings,
        builder: (c) => Directionality(
          textDirection: dir,
          child: Scaffold(
            appBar: AppBar(title: Text(name, style: style)),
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

  Widget panel(Widget child, {Color? color, VoidCallback? tap}) => Builder(
    builder: (context) => Material(
      color: color ?? context.colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: color == null
            ? BorderSide(color: context.colors.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: tap, child: child),
    ),
  );
  Widget tool(String name, IconData icon, VoidCallback open, Color accent) =>
      Expanded(
        child: InkWell(
          onTap: open,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Container(
                width: 57,
                height: 57,
                decoration: BoxDecoration(
                  color: Color.lerp(
                    context.colors.brightness == Brightness.dark
                        ? Colors.black
                        : Colors.white,
                    accent,
                    .24,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, color: accent, size: 27),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.colors.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
  Widget get language => LanguagePicker(
    selectedLanguage,
    widget.onLanguage,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.colors.onSurface,
      fontSize: 13,
      fontWeight: FontWeight.w600,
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
      Expanded(
        child: Text(
          'Muslim Prime',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: context.colors.onSurface,
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: language,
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
    final names = strings.prayerLabels;
    final target = next?.$1;
    final scene = PrayerScene.forPrayer(target);
    final base = scene.base;
    final accent = scene.accent;
    final content = Container(
      alignment: AlignmentDirectional.centerStart,
      constraints: const BoxConstraints(minHeight: 202),
      padding: const EdgeInsets.all(21),
      child: FractionallySizedBox(
        widthFactor: .61,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.nextPrayer,
              style: TextStyle(
                fontSize: 12,
                color: accent,
                fontWeight: FontWeight.w700,
                letterSpacing: selectedLanguage == AppLanguage.english
                    ? 1.8
                    : 0,
              ),
            ),
            const SizedBox(height: 10),
            if (next == null) ...[
              Text(
                point == null
                    ? strings.prayerTimes
                    : strings.dailyTimesUnavailable,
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
                  foregroundColor: pine,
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
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _prayerTime(
                  next.$2,
                  style: const TextStyle(color: Colors.white, fontSize: 24),
                  periodSize: 16,
                ),
              ),
              gap,
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: base.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: accent.withValues(alpha: .38)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, size: 16, color: accent),
                      const SizedBox(width: 6),
                      Text(
                        '${strings.dailyIn}  ${two(remaining!.inHours)}:${two(remaining.inMinutes % 60)}:${two(remaining.inSeconds % 60)}',
                        style: TextStyle(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: accent,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Material(
      color: base,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: accent.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => select(1),
        child: Column(
          children: [
            CustomPaint(
              painter: Skyline(dir == TextDirection.rtl, scene),
              child: content,
            ),
            if (times != null) ...[
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: accent.withValues(alpha: .24),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Row(
                  children: [
                    for (final i in obligations)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            gradient: target == i
                                ? LinearGradient(
                                    colors: [
                                      Color.lerp(accent, Colors.white, .35)!,
                                      accent,
                                    ],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            children: [
                              Text(
                                names[i],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: target == i ? base : Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _prayerTime(
                                  target == i ? next!.$2 : times[i],
                                  style: TextStyle(
                                    color: target == i ? base : Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  periodSize: 11,
                                  stacked: true,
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
          ],
        ),
      ),
    );
  }

  Widget supportCard() => panel(
    Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            strings.dailyYourSupportHelpsUsMaintainMuslimPrime,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.onSurface, height: 1.5),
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
            label: Text(
              strings.studyBuyMeACoffee,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _homeGrid(List<Widget> cards) => StaggeredGrid.count(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    children: [
      for (final card in cards)
        StaggeredGridTile.fit(crossAxisCellCount: 1, child: card),
    ],
  );

  static const _goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffffedc2), Color(0xfff6cc78)],
  );

  Widget _goldBadge(
    _TilePalette palette, {
    required double size,
    IconData? icon,
    Widget? artwork,
  }) => Container(
    height: size,
    width: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .35),
      gradient: _goldGradient,
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
      ],
    ),
    child: artwork == null
        ? Icon(icon, color: palette.base, size: size * .57)
        : Padding(padding: const EdgeInsets.all(3), child: artwork),
  );

  Widget _tileSurface({
    required _TilePalette palette,
    required VoidCallback tap,
    required Widget child,
  }) {
    final radius = BorderRadius.circular(22);
    return Semantics(
      button: true,
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        color: palette.base,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: gold.withValues(alpha: .14)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topEnd,
              end: AlignmentDirectional.bottomStart,
              colors: [palette.highlight, palette.base],
            ),
          ),
          child: InkWell(
            onTap: tap,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                PositionedDirectional(
                  top: -59,
                  end: -41,
                  child: IgnorePointer(
                    child: CustomPaint(
                      size: const Size.square(154),
                      painter: Rosette(gold.withValues(alpha: .16)),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _homeCard({
    required String title,
    required String detail,
    required VoidCallback tap,
    IconData? icon,
    Widget? artwork,
    required _TilePalette palette,
    bool featured = false,
    (int, int)? progress,
  }) {
    assert((icon == null) != (artwork == null));
    return _tileSurface(
      palette: palette,
      tap: tap,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _goldBadge(
                  palette,
                  size: featured ? 56 : 42,
                  icon: icon,
                  artwork: artwork,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: progress == null
                        ? Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: gold,
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${progress.$1}/${progress.$2}',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
            SizedBox(height: featured ? 26 : 13),
            Text(
              title,
              style: titleStyle.copyWith(
                fontSize: featured ? 20 : 16,
                color: Colors.white,
                fontFamilyFallback: const ['NotoNaskh'],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              detail,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: const Color(0xfff0f1ec),
              ),
            ),
            if (progress != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: progress.$1 / progress.$2,
                    color: gold,
                    backgroundColor: gold.withValues(alpha: .15),
                    minHeight: 5,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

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
              Text(
                dateLabel(now),
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
              const Text('·'),
              Text(
                hijri(now, adjustment, lang, months: strings.hijriMonths),
                style: TextStyle(
                  color: context.colors.primary,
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
            context.colors.primary,
          ),
          tool(
            tasbeeh,
            Icons.blur_circular_rounded,
            openCounter,
            context.colors.brass,
          ),
          tool(
            duas,
            Icons.volunteer_activism_outlined,
            () => readCollection(-1),
            context.colors.violet,
          ),
          tool(
            calendar,
            Icons.calendar_month_outlined,
            openCalendar,
            context.colors.blue,
          ),
        ],
      ),
      const SizedBox(height: 24),
      _homeGrid([
        if (widget.homeWidgets) widgetCard(),
        _homeCard(
          palette: _TilePalette.emerald,
          title: strings.liveTitle,
          detail:
              '${strings.liveMakkah} · ${strings.liveMadinah} · ${strings.liveRadio} · ${strings.quran}',
          icon: Icons.sensors_rounded,
          featured: true,
          tap: () {
            widget.stop();
            page(
              strings.liveTitle,
              (_) => LiveScreen(strings),
              settings: const WithoutAppBanner(),
            );
          },
        ),
        if (prefs != null) growthLink(compact: true),
        challengeLink(),
        learningLink(),
        _homeCard(
          palette: _TilePalette.lapis,
          title: strings.quranTopics,
          detail: strings.topicsIntro,
          icon: Icons.menu_book_rounded,
          tap: () => page(
            strings.quranTopics,
            (_) => QuranTopics(
              language: selectedLanguage,
              voice: prefs?.getInt('q.voice') ?? 0,
              readVerse: readVerse,
            ),
            settings: const WithoutAppBanner(),
          ),
        ),
        _homeCard(
          palette: _TilePalette.amethyst,
          title: strings.hadithProphet,
          detail: strings.hadithIntro,
          icon: Icons.library_books_outlined,
          tap: openHadith,
        ),
        _homeCard(
          palette: _TilePalette.jade,
          title: strings.namesOfAllah,
          detail: strings.namesIntro,
          artwork: Image.asset('assets/stickers/mp_names_1.png'),
          tap: () => page(
            strings.namesOfAllah,
            (_) => NamesLibrary(
              language: selectedLanguage,
              voice: prefs?.getInt('q.voice') ?? 0,
              readVerse: readVerse,
            ),
          ),
        ),
        _homeCard(
          palette: _TilePalette.copper,
          title: 'Islamic History',
          detail:
              '${historyStories.length} stories · ${historyChapters.length} chapters\nAdam to Muhammad ﷺ · English',
          icon: Icons.history_edu_rounded,
          tap: () async {
            final store = prefs ?? await SharedPreferences.getInstance();
            if (mounted) {
              await page(
                'Islamic History',
                (_) => HistoryLibrary((story) async {
                  final library = widget.corpus;
                  if (library == null) {
                    throw StateError('Library unavailable');
                  }
                  return story.readSources(library.db);
                }, store),
              );
            }
          },
        ),
        _homeCard(
          palette: _TilePalette.turquoise,
          title: 'Prophets & their stories',
          detail:
              'Adam to Muhammad ﷺ\n${prophetStories.length} stories · English',
          icon: Icons.auto_stories_outlined,
          tap: () async {
            final store = prefs ?? await SharedPreferences.getInstance();
            if (mounted) {
              await page(
                'Prophets & their stories',
                (_) => ProphetLibrary(store),
              );
            }
          },
        ),
        if (!ramadanActive) seasonLink(),
        journeyLink(),
        if (Platform.isAndroid || Platform.isIOS)
          _homeCard(
            palette: _TilePalette.rose,
            title: 'Islamic stickers',
            detail: '14 packs · 299 stickers for WhatsApp',
            artwork: Image.asset('assets/stickers/mp_daily.png'),
            tap: () => page('Islamic stickers', (_) => const StickerLibrary()),
          ),
      ]),
      const SizedBox(height: 18),
      verse(),
      const SizedBox(height: 23),
      Text(strings.dailyAdhkar, style: titleStyle),
      const SizedBox(height: 11),
      panel(
        Column(
          children: [
            for (int i = 0; i < 2; i++) ...[
              if (i == 1)
                Divider(indent: 60, height: 1, color: context.colors.surface),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 19,
                  vertical: 5,
                ),
                leading: Icon(
                  i == 0 ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                  color: i == 0 ? context.colors.brass : context.colors.primary,
                ),
                title: Text(
                  i == 0 ? morning : evening,
                  style: TextStyle(
                    color: context.colors.onSurface,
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
  void openHadith() => page(
    strings.hadithProphet,
    (_) => HadithLibrary(
      language: selectedLanguage,
      study: widget.corpus == null ? null : widget.hadith,
    ),
    style: hadithTitleStyle,
  );

  void select(int i) {
    if (widget.recording) return;
    FocusScope.of(context).unfocus();
    widget.stop();
    if (i == 4) {
      openHadith();
    } else if (i == 3) {
      if (widget.corpus == null) {
        message(strings.libraryUnavailable);
        return;
      }
      widget.quran();
    } else {
      setState(() => tab = i);
      widget.onDashboardChanged?.call(i == 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      strings.homeTab,
      prayers,
      strings.askAI,
      strings.quran,
      strings.hadith,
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
            labelTextStyle: WidgetStatePropertyAll(
              TextStyle(
                color: context.colors.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            destinations: [
              for (int i = 0; i < icons.length; i++)
                NavigationDestination(
                  icon: Icon(icons[i], color: context.colors.primary),
                  label: labels[i],
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<DateTime>? get prayerTimes {
    try {
      return schedule?.times(now);
    } catch (_) {
      return null;
    }
  }

  Widget timetable() {
    final android = Theme.of(context).platform == TargetPlatform.android;
    final times = prayerTimes;
    final next = times == null
        ? null
        : obligations.where((i) => times[i].isAfter(now)).firstOrNull;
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
        Text(
          '${dateLabel(now)} · ${hijri(now, adjustment, lang, months: strings.hijriMonths)}',
        ),
        gap,
        panel(
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: locationLabel(point, placeName),
            subtitle: Text(
              '${strings.contentLabel(method)} · ${now.timeZoneName}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: configure,
          ),
        ),
        gap,
        if (android) ...[
          panel(
            ListTile(
              leading: Icon(Icons.alarm_rounded, color: context.colors.primary),
              title: Text(
                strings.alarmGuide,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${strings.alarmExact} · ${strings.alarmNotifications}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => page(strings.alarmGuide, (_) => _AlarmGuide(this)),
            ),
            color: context.colors.primaryContainer,
          ),
          gap,
        ],
        if (times == null)
          FilledButton(
            onPressed: configure,
            child: Text(
              point == null ? locate : strings.dailyTimesUnavailableHere,
            ),
          )
        else ...[
          panel(
            Column(
              children: [
                for (int i = 0; i < 6; i++)
                  ListTile(
                    contentPadding: const EdgeInsetsDirectional.only(
                      start: 14,
                      end: 6,
                    ),
                    horizontalTitleGap: 10,
                    minLeadingWidth: 34,
                    tileColor: i == next
                        ? context.colors.primaryContainer
                        : Colors.transparent,
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: i == next
                          ? context.colors.primary
                          : context.colors.surface,
                      child: Icon(
                        icons[i],
                        color: i == next
                            ? context.colors.onPrimary
                            : context.colors.primary,
                        size: 19,
                      ),
                    ),
                    title: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          strings.prayerLabels[i],
                          style: TextStyle(
                            fontWeight: i == next
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                        _prayerTime(times[i]),
                      ],
                    ),
                    trailing: i == 1 || !android
                        ? const SizedBox(width: 48)
                        : prayerBell(context, i),
                  ),
              ],
            ),
          ),
          gap,
          growthLink(),
          gap,
          if (android) ...[
            adhanSoundTile(context),
            ListTile(
              title: Text(strings.earlyReminder),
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
                child: Text(strings.dailyAllowExactAlarmsToPreventDelays),
              ),
            Text(
              strings.dailyTapABellForAlertsOpenThe,
              style: TextStyle(color: context.colors.onSurfaceVariant),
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

  Widget prayerBell(BuildContext context, int i, {VoidCallback? changed}) {
    final enabled = mask & (1 << i) != 0;
    return Semantics(
      toggled: enabled,
      label: strings.prayerLabels[i],
      child: IconButton(
        tooltip: strings.dailyToggleReminder,
        onPressed: () async {
          await toggle(i);
          changed?.call();
        },
        icon: Icon(
          enabled ? Icons.notifications_active : Icons.notifications_none,
          color: context.colors.primary,
        ),
      ),
    );
  }

  void _setAdhanSound(bool enabled) {
    setState(() => sound = enabled);
    prefs?.setBool('sound', enabled);
    sync();
  }

  Widget adhanSoundTile(BuildContext context, {VoidCallback? changed}) => panel(
    color: context.colors.primaryContainer,
    ListTile(
      leading: Icon(
        sound ? Icons.graphic_eq_rounded : Icons.volume_off_rounded,
        color: context.colors.primary,
      ),
      minLeadingWidth: 24,
      horizontalTitleGap: 10,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      title: Text(
        strings.adhanSound,
        style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant),
      ),
      subtitle: FutureBuilder<AdhanRecording>(
        future: _selectedAdhan ??= AdhanLibrary.currentRecording(),
        builder: (context, snapshot) => Text(
          snapshot.data?.title(strings) ??
              (snapshot.hasError ? strings.adhanUnknown : ''),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: context.colors.primary,
          ),
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: context.colors.primary),
      onTap: () async {
        widget.stop();
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                AdhanSound(initialSound: sound, onSoundChanged: _setAdhanSound),
          ),
        );
        if (!mounted) return;
        setState(() => _selectedAdhan = null);
        changed?.call();
      },
    ),
  );

  Future<void> toggle(int i) async {
    if (mask & (1 << i) == 0 &&
        await bridge.invokeMethod<bool>('enable') != true) {
      if (mounted) {
        message(strings.dailyEnableNotificationsInAndroidSettings);
      }
      return;
    }
    if (!mounted) return;
    setState(() => mask ^= 1 << i);
    prefs?.setInt('alerts', mask);
    await sync();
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
              update(() => error = strings.dailyEnterValidCoordinates);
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
              Text(strings.dailyUseYourCurrentLocationOnceOrEnter),
              if (widget.geocoder.available)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.showPlaceName),
                  subtitle: Text(
                    widget.geocoder.usesGoogleMaps
                        ? strings.googlePlaceNotice
                        : strings.devicePlaceNotice,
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
                      tooltip: strings.editCoordinates,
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
                          final location = await currentPrayerLocation();
                          if (!c.mounted) return;
                          selectPoint(location);
                        } catch (_) {
                          error = strings
                              .dailyCheckLocationAccessOrEnterCoordinatesBelow;
                        }
                        if (c.mounted) update(() => loading = false);
                      },
                icon: const Icon(Icons.my_location),
                label: Text(loading ? '…' : strings.useLocation),
              ),
              if (editing) ...[
                gap,
                Row(
                  children: [
                    field(lat, strings.latitude, (v) => lat = v),
                    const SizedBox(width: 10),
                    field(lon, strings.longitude, (v) => lon = v),
                  ],
                ),
                if (showName)
                  TextButton(
                    onPressed: loading
                        ? null
                        : () {
                            if (acceptCoordinates()) update(() {});
                          },
                    child: Text(strings.previewPlaceName),
                  ),
              ],
              gap,
              DropdownButtonFormField<String>(
                initialValue: choice,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: strings.dailyCalculationMethod,
                ),
                items: [
                  for (final m in methods.keys)
                    DropdownMenuItem(
                      value: m,
                      child: Text(strings.contentLabel(m)),
                    ),
                ],
                onChanged: (v) => choice = v!,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: asr,
                title: Text(strings.hanafiAsr),
                onChanged: (v) => update(() => asr = v),
              ),
              gap,
              if (error != null)
                Text(error!, style: TextStyle(color: c.colors.error)),
              FilledButton(
                onPressed: loading
                    ? null
                    : () {
                        if (editing && !acceptCoordinates()) return;
                        if (!showName ||
                            selected?.latitude != point?.latitude ||
                            selected?.longitude != point?.longitude) {
                          prefs?.remove('prayerPlace');
                        }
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
                child: Text(strings.save),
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
                      ?..remove('prayerPlace')
                      ..remove('lat')
                      ..remove('lon')
                      ..remove('showPlaceName')
                      ..remove('alerts');
                    sync();
                    Navigator.pop(c);
                  },
                  child: Text(strings.dailyClearLocationAndAlerts),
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
                style: TextStyle(fontSize: 40, color: context.colors.primary),
                textAlign: TextAlign.center,
              ),
              Text(
                strings.dailyClockwiseFromTrueNorth,
                textAlign: TextAlign.center,
              ),
              gap,
              Text(
                rotation == null
                    ? strings.dailyStaticBearingPointTheTopNorth
                    : strings.dailyHoldFlatInPortraitAwayFromMetal,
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
              child: Text(
                hijri(selected, adjustment, lang, months: strings.hijriMonths),
                style: titleStyle,
              ),
            ),
            CalendarDatePicker(
              initialDate: selected,
              firstDate: DateTime(1950),
              lastDate: DateTime(2070),
              onDateChanged: (v) => update(() => selected = v),
            ),
            ListTile(
              title: Text(strings.dailyMoonSightingAdjustment),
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
            ...calendarTimes(c, selected),
          ],
        ),
      ),
    );
  }

  List<Widget> calendarTimes(BuildContext context, DateTime day) {
    try {
      final list = schedule?.times(day);
      return [
        if (list != null)
          for (int i = 0; i < 6; i++)
            ListTile(
              title: Text(strings.prayerLabels[i]),
              trailing: _prayerTime(list[i]),
            ),
      ];
    } catch (_) {
      return [];
    }
  }
}
