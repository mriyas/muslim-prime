part of 'daily.dart';

extension _Journey on _DailyState {
  String get journey =>
      t('Travel & pilgrimage', 'യാത്രയും തീർത്ഥാടനവും', 'السفر والمناسك');
  String get mosques => t('Nearby mosques', 'അടുത്ത പള്ളികൾ', 'مساجد قريبة');
  String get scanner => t('Halal scanner', 'ഹലാൽ സ്കാനർ', 'فاحص المكونات');
  String get travel => t('Travel planner', 'യാത്രാ പദ്ധതി', 'مخطط السفر');
  String get umrah => t('Umrah', 'ഉംറ', 'العمرة');
  String get hajj => t('Hajj', 'ഹജ്ജ്', 'الحج');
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
                    t(
                      'Mosques · Halal scanner · Hajj · Umrah',
                      'പള്ളികൾ · ഹലാൽ സ്കാനർ · ഹജ്ജ് · ഉംറ',
                      'المساجد · المكونات · الحج · العمرة',
                    ),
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
      (_) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          _banner(
            t('Explore nearby', 'സമീപത്ത് തിരയാം', 'استكشف محيطك'),
            mosques,
            t(
              'Distance, directions and saved places',
              'ദൂരം, വഴികൾ, സൂക്ഷിച്ച സ്ഥലങ്ങൾ',
              'المسافة والاتجاهات والأماكن المحفوظة',
            ),
            button: _button(
              t('Find mosques', 'പള്ളികൾ കണ്ടെത്തുക', 'ابحث عن مساجد'),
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
                  t(
                    'Check a label on this device',
                    'ഫോണിൽ ലേബൽ പരിശോധിക്കുക',
                    'افحص الملصق على جهازك',
                  ),
                  Icons.document_scanner_outlined,
                  const Color(0xffd8f2e6),
                  () => page(scanner, (_) => _Scanner(this)),
                ),
                (
                  travel,
                  t(
                    'Destination prayers and Qibla',
                    'ലക്ഷ്യസ്ഥാനത്തെ നമസ്കാരവും ഖിബ്‌ലയും',
                    'الصلاة والقبلة في وجهتك',
                  ),
                  Icons.flight_takeoff_rounded,
                  const Color(0xffdbeafc),
                  () => page(travel, (_) => _Planner(this, store)),
                ),
                (
                  umrah,
                  t(
                    'Rites and two seven-count trackers',
                    'കർമങ്ങളും ത്വവാഫ്, സഅ്‌യ് കൗണ്ടറുകളും',
                    'المناسك وعدّادا الطواف والسعي',
                  ),
                  Icons.architecture_rounded,
                  const Color(0xfffce8c8),
                  () => page(umrah, (_) => _Pilgrimage(this, store, false)),
                ),
                (
                  hajj,
                  t(
                    'Tamattuʿ · A day-by-day guide',
                    'തമത്തുഅ് · ദിവസേനയുള്ള വഴികാട്ടി',
                    'التمتع · دليل يومي',
                  ),
                  Icons.landscape_outlined,
                  const Color(0xffe7e2fa),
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
                  child: Icon(icon, color: pine),
                ),
                title: Text(title, style: titleStyle),
                subtitle: Text(
                  subtitle,
                  style: const TextStyle(color: muted, height: 1.4),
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
      foregroundColor: light ? ink : Colors.white,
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
      message(
        t(
          'Could not open the link',
          'ലിങ്ക് തുറക്കാനായില്ല',
          'تعذر فتح الرابط',
        ),
      );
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
          ? h.t(
              'Check location access or use a destination.',
              'സ്ഥലാനുമതി പരിശോധിക്കുക അല്ലെങ്കിൽ ലക്ഷ്യസ്ഥാനം ഉപയോഗിക്കുക.',
              'تحقق من إذن الموقع أو استخدم وجهة.',
            )
          : h.t(
              'Search unavailable. Try Maps or a saved place.',
              'തിരയാനായില്ല. മാപ്പോ സൂക്ഷിച്ച സ്ഥലമോ ഉപയോഗിക്കുക.',
              'تعذر البحث. جرب الخرائط أو مكانا محفوظا.',
            );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget place(Mosque m) {
    final d = origin == null ? null : distanceKm(origin!, m.position);
    final marked = saved.any((e) => key(e) == key(m));
    final t = h.t;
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
            m.name.isEmpty ? t('Mosque', 'പള്ളി', 'مسجد') : m.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${d == null ? "" : "${d.toStringAsFixed(2)} km  ·  "}${t("Directions", "വഴി", "الاتجاهات")} ↗',
          ),
          trailing: IconButton(
            tooltip: marked
                ? t('Unsave', 'നീക്കുക', 'إلغاء الحفظ')
                : t('Save', 'സൂക്ഷിക്കുക', 'حفظ'),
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
    final t = h.t;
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
          t(
            'Search sends rounded coordinates to Overpass. Distances are straight lines.',
            'ഏകദേശ സ്ഥാനം Overpass-ലേക്ക് അയയ്ക്കും. നേർരേഖാ ദൂരം കാണിക്കുന്നു.',
            'يرسل البحث إحداثيات تقريبية إلى Overpass. المسافات بخط مستقيم.',
          ),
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
                  backgroundColor: paper,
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
            t('Search near me', 'എന്റെ സമീപം തിരയുക', 'ابحث بالقرب مني'),
            Icons.my_location,
            busy ? null : () => search(true),
          ),
          if (point != null)
            TextButton(
              onPressed: busy ? null : () => search(false),
              child: Text(
                '${t("Search around", "ഇവിടെ തിരയുക", "ابحث حول")} $location',
              ),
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
            label: Text(
              t(
                'Open in Google Maps',
                'Google Maps തുറക്കുക',
                'فتح خرائط Google',
              ),
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!),
          if (matches?.isEmpty == true)
            Text(
              t(
                'No mapped places here. Increase the radius.',
                'തിരച്ചിൽ പരിധി കൂട്ടുക.',
                'لا نتائج. زد نطاق البحث.',
              ),
            ),
        ]),
        if (matches != null) ...[
          gap,
          Text(
            '${matches!.length}  ·  ${t("Nearby", "സമീപം", "بالقرب منك")}',
            style: titleStyle,
          ),
          for (final m in matches!) place(m),
        ],
        if (saved.isNotEmpty) ...[
          gap,
          Text(
            t('Saved mosques', 'സൂക്ഷിച്ച പള്ളികൾ', 'المساجد المحفوظة'),
            style: titleStyle,
          ),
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
    final t = h.t;
    final text = field.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.open_in_new_rounded, size: 19),
          label: Text(
            text.isEmpty
                ? t(
                    'Open Halal Check',
                    'Halal Check തുറക്കുക',
                    'افتح Halal Check',
                  )
                : t(
                    'Copy & check online',
                    'പകർത്തി ഓൺലൈനിൽ പരിശോധിക്കുക',
                    'انسخ وافحص عبر الإنترنت',
                  ),
            textAlign: TextAlign.center,
          ),
          onPressed: () async {
            if (text.isNotEmpty) {
              try {
                await Clipboard.setData(ClipboardData(text: text));
              } on PlatformException {
                if (mounted) {
                  h.message(
                    t(
                      'Copy failed. Enter the ingredients on the site.',
                      'പകർത്താനായില്ല. സൈറ്റിൽ ചേരുവകൾ നൽകുക.',
                      'تعذر النسخ. أدخل المكونات في الموقع.',
                    ),
                  );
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
            t(
              'Paste the copied text into Halal Check in your browser. Your photo stays on this device.',
              'ബ്രൗസറിൽ Halal Check തുറക്കുമ്പോൾ പകർത്തിയ വാക്കുകൾ ഒട്ടിക്കുക. ചിത്രം ഫോണിൽ തുടരും.',
              'الصق النص في Halal Check في المتصفح. تبقى الصورة على جهازك.',
            ),
            style: const TextStyle(color: muted, height: 1.4),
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
    final t = h.t;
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
        error = t(
          'No text detected. Try a sharp close-up of the English ingredients or type them below.',
          'അക്ഷരങ്ങൾ വായിക്കാനായില്ല. ഇംഗ്ലീഷ് ചേരുവകളുടെ വ്യക്തമായ ചിത്രമെടുക്കുക അല്ലെങ്കിൽ ടൈപ്പ് ചെയ്യുക.',
          'لم يظهر نص. صوّر المكونات بالإنجليزية عن قرب أو اكتبها.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      field.clear();
      scanned = false;
      error = e is PlatformException && e.code == 'open'
          ? t(
              'Could not open the camera or file picker. Try the other option.',
              'ക്യാമറയോ ഫയലോ തുറക്കാനായില്ല. മറ്റേ മാർഗം ഉപയോഗിക്കൂ.',
              'تعذر فتح الكاميرا أو الملفات. جرّب الخيار الآخر.',
            )
          : t(
              'Could not read the image. Try a local JPEG or PNG, or enter the ingredients.',
              'ചിത്രം വായിക്കാനായില്ല. JPEG അല്ലെങ്കിൽ PNG ഉപയോഗിക്കൂ.',
              'تعذرت قراءة الصورة. جرّب ملف JPEG أو PNG أو أدخل المكونات.',
            );
    } finally {
      if (mounted) {
        setState(() => busy = false);
        showReport();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = h.t;
    final report = analyzeLabel(field.text);
    final active = field.text.trim().isNotEmpty;
    final groups = [
      ...report.flags,
      report.unknownCodes,
      report.claims,
      report.basics,
    ];
    final labels = [
      t(
        'Check for pork or pork derivatives',
        'പന്നിയുമായി ബന്ധപ്പെട്ടവ പരിശോധിക്കുക',
        'تحقق من وجود مشتقات الخنزير',
      ),
      t(
        'Check alcohol content and use',
        'മദ്യത്തിന്റെ സാന്നിധ്യം പരിശോധിക്കുക',
        'تحقق من نوع الكحول واستخدامه',
      ),
      t(
        'Check animal or plant origin',
        'ഉറവിടം പരിശോധിക്കുക',
        'تحقق من المصدر الحيواني أو النباتي',
      ),
      t(
        'Ask about additives and processing',
        'അഡിറ്റീവുകളുടെ ഉറവിടം അന്വേഷിക്കുക',
        'اسأل عن الإضافات والتصنيع',
      ),
      t(
        'Codes outside this checklist',
        'ലിസ്റ്റിൽ ഇല്ലാത്ത കോഡുകൾ',
        'رموز خارج قائمة الفحص',
      ),
      t(
        'Label claims to verify',
        'ലേബലിലെ അവകാശവാദങ്ങൾ',
        'ادعاءات تحتاج إلى تحقق',
      ),
      t(
        'Other terms recognized',
        'തിരിച്ചറിഞ്ഞ മറ്റു വാക്കുകൾ',
        'كلمات أخرى معروفة',
      ),
    ];
    final title = report.flags.first.isNotEmpty
        ? t(
            'Possible pork ingredient',
            'പന്നിയുടെ അംശം ഉണ്ടാകാം',
            'مكوّن قد يكون من الخنزير',
          )
        : report.review
        ? t('Source needs checking', 'ഉറവിടം പരിശോധിക്കണം', 'تحقق من المصدر')
        : report.recognized
        ? t(
            'No flagged terms found',
            'സംശയകരമായ വാക്കുകൾ കണ്ടെത്തിയില്ല',
            'لم تظهر كلمات تستدعي التنبيه',
          )
        : t(
            'No ingredients recognized',
            'ചേരുവകൾ തിരിച്ചറിഞ്ഞില്ല',
            'لم نتعرف على مكونات',
          );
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
                t('On-device reading', 'ഫോണിൽ വായിക്കുന്നു', 'قراءة محلية'),
                t('Check ingredients', 'ചേരുവകൾ പരിശോധിക്കുക', 'افحص المكونات'),
                t(
                  'Scan a label to spot ingredients and additive codes that may need a closer look.',
                  'ചേരുവകളും അഡിറ്റീവ് കോഡുകളും സ്കാൻ ചെയ്ത് ഏതൊക്കെ കൂടുതൽ പരിശോധിക്കണമെന്ന് അറിയാം.',
                  'امسح الملصق للتعرّف على المكونات ورموز الإضافات التي تحتاج إلى مراجعة.',
                ),
                emblem: Icons.document_scanner_outlined,
              ),
              gap,
            ],
            if (busy) ...[
              Text(
                t(
                  'Waiting for image or reading text…',
                  'ചിത്രം തിരഞ്ഞെടുത്ത ശേഷം വായിക്കുന്നു…',
                  'بانتظار الصورة أو قراءة النص…',
                ),
              ),
              gap,
              const LinearProgressIndicator(),
              gap,
            ] else if (error != null) ...[
              Text(
                error!,
                style: const TextStyle(color: Color(0xffa34022), height: 1.5),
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
                          ? const Color(0xffa34022)
                          : report.review
                          ? const Color(0xff895306)
                          : pine,
                    ),
                  ),
                  if (!report.recognized)
                    Text(
                      t(
                        'Use the full ingredient list, not a product name or barcode. Check any text read from the photo.',
                        'ഉൽപ്പന്നത്തിന്റെ പേരിനു പകരം ചേരുവകൾ നൽകുക. ചിത്രത്തിലെ വാക്കുകൾ പരിശോധിക്കുക.',
                        'أدخل قائمة المكونات كاملة بدلاً من اسم المنتج أو الرمز وراجع النص.',
                      ),
                    ),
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
                                ? const Color(0xffa34022)
                                : i < 5
                                ? const Color(0xff895306)
                                : muted,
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
                    t(
                      'Only listed matches were checked. Verify the halal seal and any unclear sources with the manufacturer.',
                      'കാണിച്ച വാക്കുകൾ മാത്രം പരിശോധിച്ചു. ഹലാൽ മുദ്രയും ഉറവിടവും നിർമാതാവുമായി ഉറപ്പാക്കുക.',
                      'شمل الفحص الكلمات المعروضة فقط. تحقق من شهادة الحلال والمصادر مع المصنّع.',
                    ),
                    style: const TextStyle(color: muted, height: 1.45),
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
                      t('Camera', 'ക്യാമറ', 'الكاميرا'),
                      Icons.photo_camera_outlined,
                      busy ? null : () => scan(true),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => scan(false),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(t('Photo', 'ചിത്രം', 'صورة')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  scanned
                      ? t(
                          'Review the extracted text and correct any mistakes.',
                          'വായിച്ച വാക്കുകളിലെ തെറ്റുകൾ തിരുത്തുക.',
                          'راجع النص وصحح الأخطاء.',
                        )
                      : t(
                          'Use a close-up of Latin-script ingredients or paste the list below.',
                          'ഇംഗ്ലീഷ് ചേരുവകളുടെ അടുത്ത ചിത്രം എടുക്കുക അല്ലെങ്കിൽ താഴെ ടൈപ്പ് ചെയ്യുക.',
                          'صوّر المكونات بحروف لاتينية عن قرب أو الصقها هنا.',
                        ),
                  style: const TextStyle(color: muted, height: 1.4),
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
                    hintText: t(
                      'Enter ingredients',
                      'ചേരുവകൾ നൽകുക',
                      'أدخل المكونات',
                    ),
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
                  t(
                    'Check ingredients',
                    'ചേരുവകൾ പരിശോധിക്കുക',
                    'افحص المكونات',
                  ),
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
      h.message(h.t('Destination saved', 'സ്ഥലം സൂക്ഷിച്ചു', 'حفظت الوجهة'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = h.t;
    final dest = point;
    final date =
        selected ?? DateTime.now().toUtc().add(Duration(minutes: offset));
    final custom = t('Custom coordinates', 'മറ്റൊരു സ്ഥലം', 'إحداثيات مخصصة');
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
          t(
            'A separate preview. Home times and alerts stay unchanged.',
            'വീട്ടിലെ സമയവും അറിയിപ്പുകളും മാറ്റില്ല.',
            'معاينة منفصلة دون تغيير أوقات وتنبيهات المنزل.',
          ),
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
              (lat, t('Latitude', 'അക്ഷാംശം', 'خط العرض')),
              (lon, t('Longitude', 'രേഖാംശം', 'خط الطول')),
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
            if (dest == null)
              Text(
                t(
                  'Check coordinates',
                  'സ്ഥാനം പരിശോധിക്കുക',
                  'تحقق من الإحداثيات',
                ),
              ),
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
            t(
              'Check the local UTC offset for your date, including daylight saving, and confirm times with a local mosque.',
              'തീയതിക്കുള്ള UTC വ്യത്യാസവും പ്രാദേശിക പള്ളി സമയവും പരിശോധിക്കുക.',
              'تحقق من فرق التوقيت الصيفي وأوقات المسجد المحلي.',
            ),
            style: const TextStyle(color: muted),
          ),
          gap,
          h._button(
            t('Save destination', 'സ്ഥലം സൂക്ഷിക്കുക', 'حفظ الوجهة'),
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
              t(
                'Clockwise from true north',
                'യഥാർഥ വടക്കിൽ നിന്ന് ഘടികാരദിശയിൽ',
                'مع عقارب الساعة من الشمال الحقيقي',
              ),
              style: const TextStyle(color: muted),
            ),
            const Divider(height: 24),
            if (times == null)
              Text(t('Times unavailable', 'സമയം ലഭ്യമല്ല', 'الأوقات غير متاحة'))
            else
              for (final (i, time) in times.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(prayerNames[h.lang][i])),
                      Text(clockTime(time), style: titleStyle),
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
              onPressed: () => h.detail(
                t('A blessed landing', 'അനുഗൃഹീതമായ ഇറക്കം', 'النزول المبارك'),
                (23, 29),
                0,
                '',
              ),
              child: Text('${h.duas} · 23:29'),
            ),
          ]),
        ],
      ],
    );
  }
}
