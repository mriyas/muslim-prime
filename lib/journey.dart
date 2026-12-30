part of 'daily.dart';

extension _Journey on _DailyState {
  String get journey => strings.travelPilgrimage;
  String get mosques => strings.journeyNearbyMosques;
  String get scanner => strings.journeyHalalScanner;
  String get travel => strings.journeyTravelPlanner;
  String get umrah => strings.journeyUmrah;
  String get hajj => strings.journeyHajj;
  Widget journeyLink() => panel(
    PatternBanner(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const _RouteArt(),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    journey,
                    style: titleStyle.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    strings.journeyMosquesHalalScannerHajjUmrah,
                    style: const TextStyle(
                      color: gold,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    ),
    tap: openJourneys,
  );
  Future<void> openJourneys() async {
    final store = prefs ?? await SharedPreferences.getInstance();
    if (!mounted) return;
    await page(
      journey,
      (context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          _banner(
            strings.journeyExploreNearby,
            mosques,
            strings.journeyDistanceDirectionsAndSavedPlaces,
            button: _button(
              strings.journeyFindMosques,
              Icons.mosque_outlined,
              () => openMosques(store),
              light: true,
            ),
          ),
          gap,
          for (final (title, subtitle, icon, bg, action)
              in <(String, String, IconData, Color, VoidCallback)>[
                (
                  scanner,
                  strings.journeyCheckALabelOnThisDevice,
                  Icons.document_scanner_outlined,
                  context.colors.primaryContainer,
                  () => page(scanner, (_) => _Scanner(this)),
                ),
                (
                  travel,
                  strings.journeyDestinationPrayersAndQibla,
                  Icons.flight_takeoff_rounded,
                  context.colors.blueSurface,
                  () => page(travel, (_) => _Planner(this, store)),
                ),
                (
                  umrah,
                  strings.journeyRitesAndTwoSevenCountTrackers,
                  Icons.architecture_rounded,
                  context.colors.goldSurface,
                  () => page(umrah, (_) => _Pilgrimage(this, store, false)),
                ),
                (
                  hajj,
                  strings.journeyTamattuADayByDayGuide,
                  Icons.landscape_outlined,
                  context.colors.violetSurface,
                  () => page(hajj, (_) => _Pilgrimage(this, store, true)),
                ),
              ]) ...[
            panel(
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: context.colors.primary),
                ),
                title: Text(title, style: titleStyle),
                subtitle: Text(
                  subtitle,
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: action,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: openCompass,
                icon: const Icon(Icons.explore_outlined),
                label: Text(qibla),
              ),
              TextButton.icon(
                onPressed: () => readCollection(-1),
                icon: const Icon(Icons.menu_book_rounded),
                label: Text(duas),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void openMosques(SharedPreferences store, [Coordinates? destination]) =>
      page(mosques, (_) => _Mosques(this, store, destination));
  Widget _button(
    String name,
    IconData icon,
    VoidCallback? action, {
    bool light = false,
  }) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: light ? gold : pine,
      foregroundColor: light ? pine : Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    ),
    onPressed: action,
    icon: Icon(icon, size: 20),
    label: Text(name, textAlign: TextAlign.center),
  );
  Widget _banner(
    String top,
    String title,
    String info, {
    Widget? button,
    IconData? emblem,
  }) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: PatternBanner(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        top,
                        style: const TextStyle(
                          fontSize: 13,
                          color: gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 25,
                          height: 1.2,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _RouteArt(icon: emblem ?? Icons.explore_rounded),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              info,
              style: const TextStyle(height: 1.5, color: Color(0xffd6eee5)),
            ),
            if (button != null) ...[gap, button],
          ],
        ),
      ),
    ),
  );
  Widget _box(List<Widget> children) => panel(
    Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Future<void> external(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) {
      message(strings.journeyCouldNotOpenTheLink);
    }
  }
}

class _RouteArt extends StatelessWidget {
  final IconData icon;
  const _RouteArt({this.icon = Icons.explore_rounded});
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 58,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Positioned.fill(
          child: CustomPaint(painter: Rosette(Color(0x99ffe4ae))),
        ),
        CircleAvatar(
          radius: 19,
          backgroundColor: gold,
          child: Icon(icon, size: 28, color: pine),
        ),
      ],
    ),
  );
}

class _Mosques extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences store;
  final Coordinates? destination;
  const _Mosques(this.home, this.store, this.destination);
  @override
  State<_Mosques> createState() => _MosqueState();
}

class _MosqueState extends State<_Mosques> {
  _DailyState get h => widget.home;
  late Coordinates? origin = widget.destination ?? h.point;
  bool busy = false;
  double radius = 3;
  List<Mosque>? matches;
  String? error;
  late final saved = (widget.store.getStringList('journey.places') ?? []).map((
    s,
  ) {
    final x = jsonDecode(s);
    return Mosque(x[0], Coordinates(x[1], x[2]), 0);
  }).toList();
  String key(Mosque m) => '${m.position.latitude},${m.position.longitude}';
  void bookmark(Mosque m) {
    setState(() {
      if (saved.any((e) => key(e) == key(m))) {
        saved.removeWhere((e) => key(e) == key(m));
      } else {
        saved.add(m);
      }
    });
    widget.store.setStringList('journey.places', [
      for (final v in saved)
        jsonEncode([v.name, v.position.latitude, v.position.longitude]),
    ]);
  }

  Future<void> search(bool gps) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      matches = null;
    });
    var locating = gps;
    try {
      if (gps) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw StateError('access');
        }
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          ),
        );
        if (!mounted) return;
        origin = Coordinates(position.latitude, position.longitude);
        locating = false;
      }
      if (!mounted || origin == null) return;
      final result = await nearbyMosques(origin!, radius, h.lang);
      if (mounted) matches = result;
    } catch (_) {
      error = locating
          ? h.strings.journeyCheckLocationAccessOrUseADestination
          : h.strings.journeySearchUnavailableTryMapsOrASaved;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget place(Mosque m) {
    final d = origin == null ? null : distanceKm(origin!, m.position);
    final marked = saved.any((e) => key(e) == key(m));
    final strings = h.strings;
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: h.panel(
        ListTile(
          contentPadding: const EdgeInsetsDirectional.only(
            start: 14,
            end: 6,
            top: 5,
            bottom: 5,
          ),
          leading: const Seal(child: Icon(Icons.mosque_outlined, size: 21)),
          title: Text(
            m.name.isEmpty ? strings.journeyMosque : m.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${d == null ? "" : "${d.toStringAsFixed(2)} km  ·  "}${strings.journeyDirections} ↗',
          ),
          trailing: IconButton(
            tooltip: marked ? strings.journeyUnsave : strings.growthSave,
            icon: Icon(marked ? Icons.bookmark : Icons.bookmark_outline),
            onPressed: () => bookmark(m),
          ),
          onTap: () => h.external(
            Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'destination': key(m),
            }),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = h.strings;
    final point = origin;
    final location = point == null
        ? ''
        : '${point.latitude.toStringAsFixed(3)},${point.longitude.toStringAsFixed(3)}';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        h._banner(
          'OpenStreetMap',
          h.mosques,
          strings.journeySearchSendsRoundedCoordinatesToOverpassDistances,
        ),
        gap,
        h._box([
          Wrap(
            spacing: 6,
            children: [
              for (final n in [1, 3, 5])
                ChoiceChip(
                  label: Text('$n km'),
                  selected: n == radius,
                  showCheckmark: false,
                  backgroundColor: context.colors.surface,
                  onSelected: busy
                      ? null
                      : (_) => setState(() {
                          radius = n.toDouble();
                          matches = null;
                        }),
                ),
            ],
          ),
          gap,
          h._button(
            strings.journeySearchNearMe,
            Icons.my_location,
            busy ? null : () => search(true),
          ),
          if (point != null)
            TextButton(
              onPressed: busy ? null : () => search(false),
              child: Text('${strings.journeySearchAround} $location'),
            ),
          TextButton.icon(
            onPressed: () => h.external(
              Uri.https('www.google.com', '/maps/search/', {
                'api': '1',
                'query': point == null
                    ? 'mosque near me'
                    : 'mosque near $location',
              }),
            ),
            icon: const Icon(Icons.map_outlined),
            label: Text(strings.journeyOpenInGoogleMaps),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          if (matches?.isEmpty == true)
            Text(strings.journeyNoMappedPlacesHereIncreaseTheRadius),
        ]),
        if (matches != null) ...[
          gap,
          Text(
            '${matches!.length}  ·  ${strings.journeyNearby}',
            style: titleStyle,
          ),
          for (final m in matches!) place(m),
        ],
        if (saved.isNotEmpty) ...[
          gap,
          Text(strings.journeySavedMosques, style: titleStyle),
          for (final m in saved) place(m),
        ],
        TextButton(
          onPressed: () =>
              h.external(Uri.https('www.openstreetmap.org', '/copyright')),
          child: const Text('© OpenStreetMap contributors'),
        ),
      ],
    );
  }
}

class _Scanner extends StatefulWidget {
  final _DailyState home;
  const _Scanner(this.home);
  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  final field = TextEditingController();
  bool busy = false;
  bool scanned = false;
  bool submitted = false;
  _DailyState get h => widget.home;
  final scroll = ScrollController();
  String? error;
  @override
  void dispose() {
    field.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget onlineCheck() {
    final strings = h.strings;
    final text = field.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.open_in_new_rounded, size: 19),
          label: Text(
            text.isEmpty
                ? strings.journeyOpenHalalCheck
                : strings.journeyCopyCheckOnline,
            textAlign: TextAlign.center,
          ),
          onPressed: () async {
            if (text.isNotEmpty) {
              try {
                await Clipboard.setData(ClipboardData(text: text));
              } on PlatformException {
                if (mounted) {
                  h.message(strings.journeyCopyFailedEnterTheIngredientsOnThe);
                }
              }
            }
            if (mounted) {
              await h.external(
                Uri.https('halalcheck.app', '/halal-ingredient-checker/'),
              );
            }
          },
        ),
        if (text.isNotEmpty)
          Text(
            strings.journeyPasteTheCopiedTextIntoHalalCheck,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
      ],
    );
  }

  void showReport() {
    setState(() => submitted = true);
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
  }

  Future<void> scan(bool camera) async {
    final strings = h.strings;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final text = await bridge.invokeMethod<String>('scanLabel', camera);
      if (!mounted || text == null) return;
      field.text = text.trim();
      scanned = field.text.isNotEmpty;
      if (!scanned) {
        error = strings.journeyNoTextDetectedTryASharpClose;
      }
    } catch (e) {
      if (!mounted) return;
      field.clear();
      scanned = false;
      error = e is PlatformException && e.code == 'open'
          ? strings.journeyCouldNotOpenTheCameraOrFile
          : strings.journeyCouldNotReadTheImageTryA;
    } finally {
      if (mounted) {
        setState(() => busy = false);
        showReport();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = h.strings;
    final report = analyzeLabel(field.text);
    final active = field.text.trim().isNotEmpty;
    final groups = [
      ...report.flags,
      report.unknownCodes,
      report.claims,
      report.basics,
    ];
    final labels = [
      strings.journeyCheckForPorkOrPorkDerivatives,
      strings.journeyCheckAlcoholContentAndUse,
      strings.journeyCheckAnimalOrPlantOrigin,
      strings.journeyAskAboutAdditivesAndProcessing,
      strings.journeyCodesOutsideThisChecklist,
      strings.journeyLabelClaimsToVerify,
      strings.journeyOtherTermsRecognized,
    ];
    final title = report.flags.first.isNotEmpty
        ? strings.journeyPossiblePorkIngredient
        : report.review
        ? strings.journeySourceNeedsChecking
        : report.recognized
        ? strings.journeyNoFlaggedTermsFound
        : strings.journeyNoIngredientsRecognized;
    return SizedBox.expand(
      child: SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!busy &&
                error == null &&
                !(active && submitted) &&
                MediaQuery.viewInsetsOf(context).bottom == 0) ...[
              h._banner(
                strings.journeyOnDeviceReading,
                strings.journeyCheckIngredients,
                strings.journeyScanALabelToSpotIngredientsAnd,
                emblem: Icons.document_scanner_outlined,
              ),
              gap,
            ],
            if (busy) ...[
              Text(strings.journeyWaitingForImageOrReadingText),
              gap,
              const LinearProgressIndicator(),
              gap,
            ] else if (error != null) ...[
              Text(
                error!,
                style: TextStyle(color: context.colors.error, height: 1.5),
              ),
              onlineCheck(),
              gap,
            ] else if (active && submitted) ...[
              Semantics(
                liveRegion: true,
                child: h._box([
                  Text(
                    title,
                    style: titleStyle.copyWith(
                      color: report.flags.first.isNotEmpty
                          ? context.colors.error
                          : report.review
                          ? context.colors.brass
                          : context.colors.primary,
                    ),
                  ),
                  if (!report.recognized)
                    Text(strings.journeyUseTheFullIngredientListNotA),
                  if (!report.recognized || report.unknownCodes.isNotEmpty)
                    onlineCheck(),
                  for (final (i, list) in groups.indexed)
                    if (list.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            i < 2
                                ? Icons.warning_amber_rounded
                                : i < 5
                                ? Icons.help_outline
                                : Icons.notes_rounded,
                            size: 20,
                            color: i < 2
                                ? context.colors.error
                                : i < 5
                                ? context.colors.brass
                                : context.colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  labels[i],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  list.join(' · '),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  if (report.recognized && report.unknownCodes.isEmpty)
                    onlineCheck(),
                  const Divider(height: 24),
                  Text(
                    strings.journeyOnlyListedMatchesWereCheckedVerifyThe,
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ]),
              ),
              gap,
            ],
            KeyedSubtree(
              key: const ValueKey('labelInput'),
              child: h._box([
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    h._button(
                      strings.journeyCamera,
                      Icons.photo_camera_outlined,
                      busy ? null : () => scan(true),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => scan(false),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(strings.journeyPhoto),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  scanned
                      ? strings.journeyReviewTheExtractedTextAndCorrectAny
                      : strings.journeyUseACloseUpOfLatinScript,
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                gap,
                TextField(
                  controller: field,
                  enabled: !busy,
                  minLines: 2,
                  maxLines: 5,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => showReport(),
                  onChanged: (_) => setState(() {
                    submitted = false;
                    error = null;
                  }),
                  decoration: InputDecoration(
                    hintText: strings.journeyEnterIngredients,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        field.clear();
                        scanned = false;
                        error = null;
                      }),
                    ),
                  ),
                ),
                gap,
                h._button(
                  strings.journeyCheckIngredients,
                  Icons.fact_check_outlined,
                  active && !busy ? showReport : null,
                ),
              ]),
            ),
            TextButton(
              onPressed: () => h.external(
                Uri.parse(
                  'https://ifanca.org/resources/halal-shoppers-guide-to-ingredients/',
                ),
              ),
              child: const Text('IFANCA ↗'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Planner extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences store;
  const _Planner(this.home, this.store);
  @override
  State<_Planner> createState() => _PlannerState();
}

class _PlannerState extends State<_Planner> {
  _DailyState get h => widget.home;
  late String city = widget.store.getString('trip.city') ?? 'Makkah';
  late final lat = TextEditingController(
    text: widget.store.getString('trip.lat') ?? '21.3891',
  );
  late final lon = TextEditingController(
    text: widget.store.getString('trip.lon') ?? '39.8579',
  );
  late int offset = widget.store.getInt('trip.offset') ?? 180;
  late String method = widget.store.getString('trip.method') ?? h.method;
  DateTime? selected;
  @override
  void dispose() {
    lat.dispose();
    lon.dispose();
    super.dispose();
  }

  String zone(int minutes) =>
      'UTC${minutes < 0 ? "−" : "+"}${two(minutes.abs() ~/ 60)}:${two(minutes.abs() % 60)}';
  Coordinates? get point {
    final x = double.tryParse(lat.text), y = double.tryParse(lon.text);
    if (x == null ||
        !x.isFinite ||
        x.abs() > 90 ||
        y == null ||
        !y.isFinite ||
        y.abs() > 180) {
      return null;
    }
    return Coordinates(x, y);
  }

  Future<void> save() async {
    final store = widget.store;
    await Future.wait([
      store.setString('trip.city', city),
      store.setString('trip.lat', lat.text),
      store.setString('trip.lon', lon.text),
      store.setInt('trip.offset', offset),
      store.setString('trip.method', method),
    ]);
    if (mounted) {
      h.message(h.strings.journeyDestinationSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = h.strings;
    final dest = point;
    final date =
        selected ?? DateTime.now().toUtc().add(Duration(minutes: offset));
    final custom = strings.journeyCustomCoordinates;
    List<DateTime>? times;
    if (dest != null) {
      try {
        times = Schedule(
          dest,
          method,
          h.hanafi,
        ).times(date, utcOffset: Duration(minutes: offset));
      } catch (_) {}
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        h._banner(
          zone(offset),
          city.isEmpty ? custom : city,
          strings.journeyASeparatePreviewHomeTimesAndAlerts,
        ),
        gap,
        h._box([
          DropdownButton<String>(
            value: city,
            isExpanded: true,
            items: [
              for (final name in [...destinations.keys, ''])
                DropdownMenuItem(
                  value: name,
                  child: Text(name.isEmpty ? custom : name),
                ),
            ],
            onChanged: (v) => setState(() {
              city = v!;
              final data = destinations[v];
              if (data != null) {
                lat.text = data.$1.toString();
                lon.text = data.$2.toString();
                offset = data.$3;
              }
            }),
          ),
          if (city.isEmpty) ...[
            gap,
            for (final (controller, label) in [
              (lat, strings.latitude),
              (lon, strings.longitude),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: label),
                ),
              ),
            if (dest == null) Text(strings.journeyCheckCoordinates),
          ],
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: dayPlus(date, 0),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2070),
                    );
                    if (d != null && mounted) setState(() => selected = d);
                  },
                  icon: const Icon(Icons.calendar_today, size: 17),
                  label: Text(h.dateLabel(date)),
                ),
              ),
              DropdownButton<int>(
                value: offset,
                items: [
                  for (int n = -720; n <= 840; n += 15)
                    DropdownMenuItem(value: n, child: Text(zone(n))),
                ],
                onChanged: (v) => setState(() => offset = v!),
              ),
            ],
          ),
          DropdownButton<String>(
            value: method,
            isExpanded: true,
            items: [
              for (final m in methods.keys)
                DropdownMenuItem(value: m, child: Text(m)),
            ],
            onChanged: (v) => setState(() => method = v!),
          ),
          Text(
            strings.journeyCheckTheLocalUtcOffsetForYour,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
          gap,
          h._button(
            strings.journeySaveDestination,
            Icons.bookmark_outline,
            dest == null ? null : save,
          ),
        ]),
        if (dest != null) ...[
          gap,
          h._box([
            Text(
              '${h.qibla}  ·  ${Qibla(dest).direction.toStringAsFixed(1)}°',
              style: titleStyle,
            ),
            Text(
              strings.journeyClockwiseFromTrueNorth,
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
            const Divider(height: 24),
            if (times == null)
              Text(strings.dailyTimesUnavailable)
            else
              for (final (i, time) in times.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(h.strings.prayerLabels[i])),
                      _prayerTime(context, time),
                    ],
                  ),
                ),
            gap,
            h._button(
              h.mosques,
              Icons.mosque_outlined,
              () => h.openMosques(widget.store, dest),
            ),
            TextButton(
              onPressed: () =>
                  h.detail(strings.journeyABlessedLanding, (23, 29), 0, ''),
              child: Text('${h.duas} · 23:29'),
            ),
          ]),
        ],
      ],
    );
  }
}
