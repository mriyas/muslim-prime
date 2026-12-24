part of 'daily.dart';

bool ramadanMode(int mode, DateTime date, int adjustment) =>
    mode == 1 ||
    mode == 0 && HijriCalendar.fromDate(dayPlus(date, adjustment)).hMonth == 9;

(DateTime, DateTime)? fastTimes(Schedule? schedule, DateTime day) {
  if (schedule == null) return null;
  try {
    final times = schedule.times(day);
    if (times[4].isAfter(times[0]) &&
        DateUtils.isSameDay(times[0], day) &&
        DateUtils.isSameDay(times[4], day)) {
      return (times[0], times[4]);
    }
  } catch (_) {}
  return null;
}

extension _SeasonLink on _DailyState {
  bool get ramadanActive =>
      ramadanMode(prefs?.getInt('ramadan.mode') ?? 0, now, adjustment);
  String get seasonTitle =>
      t('Fasting & giving', 'നോമ്പും ദാനവും', 'الصيام والعطاء');
  Widget seasonLink() {
    final active = ramadanActive;
    final times = active ? fastTimes(schedule, now) : null;
    final label = active
        ? t('Ramadan mode', 'റമദാൻ മോഡ്', 'وضع رمضان')
        : seasonTitle;
    final detail = times == null
        ? t(
            'Ramadan · Zakat · Charity',
            'റമദാൻ · സകാത്ത് · ദാനം',
            'رمضان · الزكاة · الصدقة',
          )
        : '${t("Fajr", "സുബ്ഹ്", "الفجر")}  ${clockTime(times.$1)}   ·   ${t("Iftar", "ഇഫ്താർ", "الإفطار")}  ${clockTime(times.$2)}';
    final content = Padding(
      padding: const EdgeInsets.all(17),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? gold : const Color(0xffffefd0),
            ),
            child: const Icon(
              Icons.nights_stay_rounded,
              color: Color(0xff895718),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: titleStyle.copyWith(
                    color: active ? Colors.white : ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(color: active ? gold : muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: active ? gold : pine,
          ),
        ],
      ),
    );
    return panel(
      active ? PatternBanner(child: content) : content,
      tap: () async {
        final p = prefs ?? await SharedPreferences.getInstance();
        if (mounted) await page(seasonTitle, (_) => _Season(this, p));
      },
    );
  }
}

class _Season extends StatefulWidget {
  final _DailyState host;
  final SharedPreferences prefs;
  const _Season(this.host, this.prefs);
  @override
  State<_Season> createState() => _SeasonState();
}

class _SeasonState extends State<_Season> {
  SharedPreferences get p => widget.prefs;
  _DailyState get home => widget.host;
  String t(String en, String ml, String ar) => home.t(en, ml, ar);
  int tab = 0;
  late int mode = p.getInt('ramadan.mode') ?? 0;
  late String currency = p.getString('giving.unit') ?? 'AED';
  final fields = List.generate(5, (_) => TextEditingController());
  final form = GlobalKey<FormState>();
  bool year = false;
  ZakatEstimate? estimate;
  DateTime? chosen;
  late DateTime now = DateTime.now();
  late final Timer clock;
  late final gifts = (p.getStringList('giving.entries') ?? [])
      .map((e) => Gift.fromJson(jsonDecode(e)))
      .toList();
  DateTime get day => chosen ?? dayPlus(now, 0);
  String get save => t('Save', 'സൂക്ഷിക്കുക', 'حفظ');
  String get fasting => t('Fasting', 'നോമ്പ്', 'الصيام');
  String get zakat => t('Zakat', 'സകാത്ത്', 'الزكاة');
  String get charity => t('Charity', 'ദാനം', 'الصدقة');
  String get invalid => t(
    'Use digits and up to two decimals',
    'രണ്ട് ദശാംശം വരെ നൽകുക',
    'أدخل رقما بمنزلتين عشريتين كحد أقصى',
  );
  String date(DateTime d) =>
      MaterialLocalizations.of(context).formatMediumDate(d);
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 15), (_) {
      final current = DateTime.now();
      if ((tab == 0 && current.minute != now.minute) ||
          !DateUtils.isSameDay(current, now)) {
        setState(() => now = current);
      }
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    clock.cancel();
    for (final c in fields) {
      c.dispose();
    }
    super.dispose();
  }

  Widget card(List<Widget> items) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xffe4ebe5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: items,
        ),
      ),
    ),
  );
  Widget hero(String label, String value, String info, {Widget? extra}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: PatternBanner(
            child: Stack(
              children: [
                if (tab == 0)
                  const PositionedDirectional(
                    end: 14,
                    top: 0,
                    child: CustomPaint(size: Size(56, 86), painter: Lanterns()),
                  ),
                Padding(
                  padding: const EdgeInsets.all(21),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: tab == 0 ? 58 : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 14,
                                color: gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              value,
                              style: const TextStyle(
                                fontSize: 29,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        info,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Color(0xffc9ebe0),
                        ),
                      ),
                      if (extra != null) ...[gap, extra],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  Widget hint(String text) => Text(
    text,
    style: const TextStyle(fontSize: 13, height: 1.45, color: muted),
  );
  Future<DateTime?> pick(DateTime initial) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime.now(),
  );
  List<String> get states => [
    t('Fasted', 'നോറ്റു', 'صمت'),
    t('Make-up fast', 'ഖദാ നോമ്പ്', 'صيام قضاء'),
    t('To make up', 'വീട്ടാനുണ്ട്', 'للقضاء'),
    t('Exempt', 'ഒഴിവ്', 'معذور'),
  ];
  String fastKey(DateTime d) => 'fast.${_day(d)}';
  void choose(DateTime d) =>
      setState(() => chosen = DateUtils.isSameDay(d, now) ? null : d);
  Widget timeline() {
    final times = fastTimes(home.schedule, day);
    final active = ramadanMode(mode, day, home.adjustment);
    final title = hijri(day, home.adjustment, home.lang);
    if (times == null) {
      return hero(
        active ? t('Ramadan mode', 'റമദാൻ മോഡ്', 'وضع رمضان') : fasting,
        title,
        t(
          'Use your local prayer settings for Fajr and Iftar.',
          'സുബ്ഹും ഇഫ്താറും കാണാൻ സ്ഥലം നൽകൂ.',
          'اضبط الموقع لعرض الفجر والإفطار.',
        ),
        extra: FilledButton.tonalIcon(
          onPressed: () async {
            await home.configure();
            if (mounted) setState(() {});
          },
          icon: const Icon(Icons.location_on_outlined),
          label: Text(home.settings),
        ),
      );
    }
    final (start, end) = times;
    final length = end.difference(start);
    final tomorrow = chosen == null && !now.isBefore(end)
        ? fastTimes(home.schedule, dayPlus(day, 1))?.$1
        : null;
    final event = now.isBefore(start)
        ? start
        : now.isBefore(end)
        ? end
        : tomorrow;
    final left = event?.difference(now);
    final next = event == end
        ? t('Iftar in', 'ഇഫ്താറിന്', 'الإفطار بعد')
        : t('Fajr in', 'സുബ്ഹിന്', 'الفجر بعد');
    final minutes = left == null ? 0 : (left.inMilliseconds / 60000).ceil();
    final progress = (now.difference(start).inSeconds / length.inSeconds).clamp(
      0.0,
      1.0,
    );
    return hero(
      title,
      left == null
          ? '${length.inHours}h ${length.inMinutes % 60}m'
          : '$next  ${two(minutes ~/ 60)}:${two(minutes % 60)}',
      '${t("Fajr", "സുബ്ഹ്", "الفجر")}  ${clockTime(start)}    ·    ${t("Iftar", "ഇഫ്താർ", "الإفطار")}  ${clockTime(end)}',
      extra: LinearProgressIndicator(
        value: progress,
        minHeight: 6,
        borderRadius: BorderRadius.circular(8),
        color: gold,
        backgroundColor: Colors.white24,
      ),
    );
  }

  Future<void> showTimes() async {
    final schedule = home.schedule;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: home.dir,
        child: SafeArea(
          child: FractionallySizedBox(
            heightFactor: .77,
            child: Column(
              children: [
                Text(
                  t('Next 30 days', 'അടുത്ത 30 ദിവസം', 'الثلاثون يوما القادمة'),
                  style: titleStyle,
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: hint('${home.method}  ·  ${now.timeZoneName}'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(t('Date', 'തീയതി', 'التاريخ')),
                      ),
                      for (final label in [
                        t('Fajr', 'സുബ്ഹ്', 'الفجر'),
                        t('Iftar', 'ഇഫ്താർ', 'الإفطار'),
                      ])
                        Expanded(
                          child: Text(label, textAlign: TextAlign.center),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    itemCount: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemBuilder: (context, i) {
                      final d = dayPlus(now, i);
                      final times = fastTimes(schedule, d);
                      final active = ramadanMode(mode, d, home.adjustment);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? pine
                              : active
                              ? const Color(0xfffff3da)
                              : i.isOdd
                              ? Colors.white
                              : null,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    date(d),
                                    style: TextStyle(
                                      color: i == 0 ? Colors.white : ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    hijri(d, home.adjustment, home.lang),
                                    style: TextStyle(
                                      color: i == 0 ? gold : muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (final time in [times?.$1, times?.$2])
                              Expanded(
                                child: Text(
                                  time == null ? '—' : clockTime(time),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: i == 0 ? Colors.white : ink,
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> fastPage() {
    final status = p.getInt(fastKey(day));
    final records = (p.getKeys().where((k) => k.startsWith('fast.')).toList()
      ..sort((a, b) => b.compareTo(a)));
    final due = records.where((k) => p.getInt(k) == 2).length;
    final made = records.where((k) => p.getInt(k) == 1).length;
    final month = HijriCalendar.fromDate(dayPlus(day, home.adjustment));
    final count = records.where((k) {
      if ((p.getInt(k) ?? 2) > 1) return false;
      final h = HijriCalendar.fromDate(
        dayPlus(DateTime.parse(k.substring(5)), home.adjustment),
      );
      return h.hMonth == month.hMonth && h.hYear == month.hYear;
    }).length;
    return [
      timeline(),
      if (home.schedule != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: home.panel(
            ListTile(
              leading: const Seal(
                child: Icon(Icons.date_range_rounded, size: 20),
              ),
              title: Text(
                t('Fasting timetable', 'നോമ്പ് സമയക്രമം', 'جدول الصيام'),
                style: const TextStyle(color: ink, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                t(
                  'Suhoor ends at Fajr · Iftar at Maghrib',
                  'അത്താഴം സുബ്ഹ് വരെ · ഇഫ്താർ മഗ്‌രിബിന്',
                  'نهاية السحور عند الفجر والإفطار عند المغرب',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: showTimes,
            ),
          ),
        ),

      card([
        Text(t('Ramadan mode', 'റമദാൻ മോഡ്', 'وضع رمضان'), style: titleStyle),
        Wrap(
          spacing: 6,
          children: [
            for (final (i, name) in [
              t('Auto', 'സ്വയം', 'تلقائي'),
              t('On', 'ഓൺ', 'تشغيل'),
              t('Off', 'ഓഫ്', 'إيقاف'),
            ].indexed)
              ChoiceChip(
                label: Text(name),
                selected: mode == i,
                showCheckmark: false,
                backgroundColor: paper,
                onSelected: (_) {
                  p.setInt('ramadan.mode', i);
                  setState(() => mode = i);
                  home.refreshSeason();
                },
              ),
          ],
        ),
        hint(
          t(
            'Auto uses your adjusted Hijri calendar. Ramadan mode brings fasting times to the top of Today.',
            'ഹിജ്‌റി കലണ്ടർ അനുസരിച്ച് റമദാനിൽ നോമ്പ് സമയം മുകളിൽ കാണിക്കും.',
            'يعتمد الوضع التلقائي على التقويم الهجري المعدل ويعرض أوقات الصيام أعلى صفحة اليوم.',
          ),
        ),
      ]),
      card([
        Row(
          children: [
            Expanded(
              child: Text(
                t('Fast log', 'നോമ്പ് രേഖ', 'سجل الصوم'),
                style: titleStyle,
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final d = await pick(day);
                if (mounted && d != null) choose(d);
              },
              icon: const Icon(Icons.calendar_month_outlined, size: 17),
              label: Text(date(day)),
            ),
          ],
        ),
        if (chosen != null)
          TextButton(
            onPressed: () => choose(now),
            child: Text(t('Back to today', 'ഇന്നിലേക്ക്', 'العودة لليوم')),
          ),
        Wrap(
          spacing: 6,
          children: [
            for (final (i, name) in states.indexed)
              ChoiceChip(
                label: Text(name),
                selected: status == i,
                backgroundColor: paper,
                onSelected: (v) {
                  if (v) {
                    p.setInt(fastKey(day), i);
                  } else {
                    p.remove(fastKey(day));
                  }
                  setState(() {});
                },
              ),
          ],
        ),
        const Divider(height: 24),
        Text(
          '${t("Fasts this Hijri month", "ഈ ഹിജ്‌റി മാസത്തിലെ നോമ്പുകൾ", "صيام الشهر الهجري")}  ·  $count',
          style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
        ),
        hint('${states[2]}  $due   ·   ${states[1]}  $made'),
        hint(
          '${t('All records · Outstanding from log', 'ആകെ ബാക്കി', 'المتبقي من السجل')}  ${math.max(0, due - made)}',
        ),
      ]),
      if (records.isNotEmpty)
        card([
          Text(t('History', 'മുൻ രേഖകൾ', 'السجل'), style: titleStyle),
          for (final k in records.take(historyLimit))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(date(DateTime.parse(k.substring(5)))),
              trailing: Text(states[p.getInt(k)!]),
              onTap: () {
                choose(DateTime.parse(k.substring(5)));
                scroll.jumpTo(0);
              },
            ),
          if (historyLimit < records.length)
            TextButton(
              onPressed: () => setState(() => historyLimit += 20),
              child: Text(t('More days', 'കൂടുതൽ', 'المزيد')),
            ),
        ]),
    ];
  }

  int historyLimit = 10;
  final scroll = ScrollController();
  Widget amountField(
    TextEditingController? c,
    String label, {
    String? initial,
    ValueChanged<String>? edit,
    bool requiredValue = false,
    VoidCallback? changed,
  }) => Padding(
    padding: const EdgeInsets.only(top: 13),
    child: TextFormField(
      controller: c,
      initialValue: initial,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        labelText: label,
        suffixText: currency,
        errorMaxLines: 3,
      ),
      onChanged: edit ?? (_) => changed?.call(),
      validator: (s) {
        if (!requiredValue && (s ?? '').trim().isEmpty) return null;
        final n = parseMoney(s ?? '');
        if (n == null) return invalid;
        if (requiredValue && n == 0) {
          return t(
            'Enter a positive value',
            'പൂജ്യത്തിൽ കൂടുതൽ നൽകുക',
            'أدخل مبلغا موجبا',
          );
        }
        return null;
      },
    ),
  );
  Widget currencyPicker() => DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      value: currency,
      isDense: true,
      style: const TextStyle(fontWeight: FontWeight.bold, color: pine),
      items: [
        for (final unit in [
          'AED',
          'INR',
          'SAR',
          'USD',
          'GBP',
          'EUR',
          'QAR',
          'PKR',
          'BDT',
          'MYR',
          'IDR',
          'CAD',
          'AUD',
          'EGP',
          'ZAR',
          'TRY',
        ])
          DropdownMenuItem(value: unit, child: Text(unit)),
      ],
      onChanged: (v) {
        if (v == null || v == currency) return;
        setState(() {
          currency = v;
          estimate = null;
          year = false;
          for (final c in fields) {
            c.clear();
          }
        });
        p.setString('giving.unit', v);
      },
    ),
  );
  void calculate() {
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate()) return;
    final v = fields.map((c) => parseMoney(c.text) ?? 0).toList();
    setState(
      () => estimate = ZakatEstimate(
        assets: v[0] + v[1] + v[2],
        debts: v[3],
        nisab: v[4],
        yearComplete: year,
      ),
    );
    scroll.jumpTo(0);
  }

  List<Widget> zakatPage() {
    final result = estimate;
    return [
      hero(
        t(
          'Annual Zakat estimate',
          'വാർഷിക സകാത്ത് കണക്ക്',
          'تقدير الزكاة السنوية',
        ),
        result == null
            ? '2.5%'
            : result.net >= result.nisab && !result.yearComplete
            ? '—'
            : '$currency ${money(result.estimate)}',
        result == null
            ? t(
                'Based on net eligible wealth after one lunar year.',
                'ഒരു ചാന്ദ്രവർഷം പൂർത്തിയായ സകാത്തിന് ബാധകമായ ആസ്തി.',
                'على صافي المال الزكوي بعد مرور حول هجري.',
              )
            : '${t("Net wealth", "ആകെ ആസ്തി", "صافي المال")}  $currency ${money(result.net)}\n${result.net < result.nisab
                  ? t("Below nisab", "നിസാബിൽ താഴെ", "أقل من النصاب")
                  : !result.yearComplete
                  ? t("Lunar year not confirmed", "ചാന്ദ്രവർഷം സ്ഥിരീകരിച്ചിട്ടില്ല", "لم يتم تأكيد مرور الحول")
                  : t("At or above nisab", "നിസാബ് എത്തി", "بلغ النصاب")}',
        extra: result != null && result.estimate > 0
            ? FilledButton.tonalIcon(
                onPressed: () => giftEditor(zakatDue: result.estimate),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(
                  t('Record a payment', 'അടച്ചത് രേഖപ്പെടുത്തുക', 'تسجيل دفعة'),
                ),
              )
            : null,
      ),
      Form(
        key: form,
        child: card([
          Row(
            children: [
              Expanded(
                child: Text(
                  t('Your assets', 'ആസ്തികൾ', 'أموالك'),
                  style: titleStyle,
                ),
              ),
              currencyPicker(),
            ],
          ),
          hint(
            t(
              'Use one currency. Changing it clears this form.',
              'ഒരേ കറൻസി ഉപയോഗിക്കുക. മാറ്റിയാൽ ഫോമിലെ തുകകൾ മായും.',
              'استخدم عملة واحدة. تغيير العملة يمسح الحقول.',
            ),
          ),
          for (final (i, label) in [
            t('Cash & savings', 'പണം, സമ്പാദ്യം', 'النقد والمدخرات'),
            t(
              'Gold & silver value',
              'സ്വർണം, വെള്ളി മൂല്യം',
              'قيمة الذهب والفضة',
            ),
            t('Other eligible assets', 'മറ്റ് ആസ്തികൾ', 'أموال زكوية أخرى'),
            t('Deductible debts', 'കുറയ്ക്കാവുന്ന കടം', 'الديون القابلة للخصم'),
            t('Current nisab value', 'നിലവിലെ നിസാബ്', 'قيمة النصاب الحالية'),
          ].indexed)
            amountField(
              fields[i],
              label,
              requiredValue: i == 4,
              changed: () {
                if (estimate != null) setState(() => estimate = null);
              },
            ),
          const SizedBox(height: 9),
          hint(
            t(
              'Enter the current local gold or silver threshold in money. Confirm which assets, debts and threshold apply with a scholar.',
              'പ്രാദേശിക സ്വർണ അല്ലെങ്കിൽ വെള്ളി നിസാബ് തുകയായി നൽകുക. ബാധകമായ ആസ്തിയും കടവും പണ്ഡിതനോട് ചോദിക്കുക.',
              'أدخل القيمة المحلية لنصاب الذهب أو الفضة. راجع عالما لتحديد النصاب والأصول والديون.',
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: year,
            onChanged: (v) => setState(() {
              year = v!;
              estimate = null;
            }),
            title: Text(
              t(
                'One lunar year has passed since reaching nisab',
                'നിസാബ് എത്തിയിട്ട് ഒരു ചാന്ദ്രവർഷം കഴിഞ്ഞു',
                'مر حول هجري على بلوغ النصاب',
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: calculate,
            icon: const Icon(Icons.calculate_outlined),
            label: Text(
              t('Calculate Zakat', 'സകാത്ത് കണക്കാക്കുക', 'احسب الزكاة'),
            ),
          ),
          TextButton(
            onPressed: () {
              form.currentState?.reset();
              for (final c in fields) {
                c.clear();
              }
              setState(() {
                estimate = null;
                year = false;
              });
            },
            child: Text(t('Clear form', 'മായ്ക്കുക', 'مسح الحقول')),
          ),
          hint(
            t(
              'Estimate only · No amounts saved unless you record a payment.',
              'ഏകദേശ കണക്ക് മാത്രം. രേഖപ്പെടുത്തിയ തുകകൾ മാത്രം സൂക്ഷിക്കും.',
              'تقدير فقط. تحفظ الدفعات المسجلة فقط.',
            ),
          ),
        ]),
      ),
    ];
  }

  List<String> get types => [
    t('Sadaqah', 'സ്വദഖ', 'صدقة'),
    zakat,
    t('Zakat al-Fitr', 'ഫിത്വർ സകാത്ത്', 'زكاة الفطر'),
    t('Other', 'മറ്റുള്ളവ', 'أخرى'),
  ];
  String get record =>
      t('Record donation', 'ദാനം രേഖപ്പെടുത്തുക', 'تسجيل تبرع');
  Future<void> giftEditor({Gift? old, int? zakatDue}) async {
    final key = GlobalKey<FormState>();
    var amount = old != null
        ? money(old.amount)
        : zakatDue != null
        ? money(zakatDue)
        : '';
    var note = old?.note ?? '';
    var when = old == null ? DateTime.now() : DateTime.parse(old.date);
    int kind = old?.kind ?? (zakatDue == null ? 0 : 1);
    final result = await showDialog<Gift>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: home.dir,
        child: StatefulBuilder(
          builder: (c, update) => AlertDialog(
            scrollable: true,
            title: Text(record),
            content: Form(
              key: key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  hint(
                    t(
                      'For donations already made. No money is transferred.',
                      'നൽകിയ ദാനങ്ങളുടെ രേഖ മാത്രം. പണം അയയ്ക്കില്ല.',
                      'لتسجيل تبرعات سابقة فقط. لا يتم تحويل المال.',
                    ),
                  ),
                  amountField(
                    null,
                    t('Amount', 'തുക', 'المبلغ'),
                    requiredValue: true,
                    initial: amount,
                    edit: (v) => amount = v,
                  ),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: kind,
                    items: [
                      for (final (i, name) in types.indexed)
                        DropdownMenuItem(value: i, child: Text(name)),
                    ],
                    onChanged: (v) => update(() => kind = v!),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final d = await pick(when);
                      if (d != null && c.mounted) update(() => when = d);
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(date(when)),
                  ),
                  TextFormField(
                    initialValue: note,
                    maxLength: 100,
                    onChanged: (s) => note = s,
                    decoration: InputDecoration(
                      labelText: t(
                        'Note (optional)',
                        'കുറിപ്പ്',
                        'ملاحظة اختيارية',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              const CloseButton(),
              FilledButton(
                onPressed: () {
                  if (!key.currentState!.validate()) return;
                  Navigator.pop(
                    c,
                    Gift(
                      old?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      _day(when),
                      currency,
                      parseMoney(amount)!,
                      kind,
                      note.trim(),
                    ),
                  );
                },
                child: Text(save),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    await commit([
      for (final g in gifts)
        if (g.id != result.id) g,
      result,
    ]);
    if (mounted) selectTab(2);
  }

  Future<void> commit(List<Gift> next) async {
    final ok = await p.setStringList(
      'giving.entries',
      next.map((g) => jsonEncode(g.toJson())).toList(),
    );
    if (!mounted) return;
    if (ok) {
      setState(() {
        gifts
          ..clear()
          ..addAll(next);
      });
    } else {
      home.message(t('Could not save', 'സൂക്ഷിക്കാനായില്ല', 'تعذر الحفظ'));
    }
  }

  Future<void> removeGift(Gift gift) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('Delete this record?', 'രേഖ മായ്ക്കണോ?', 'حذف السجل؟')),
        content: Text('${types[gift.kind]} · $currency ${money(gift.amount)}'),
        actions: [
          const CloseButton(),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(t('Delete', 'മായ്ക്കുക', 'حذف')),
          ),
        ],
      ),
    );
    if (yes == true) await commit(gifts.where((g) => g.id != gift.id).toList());
  }

  List<Widget> charityPage() {
    final rows = gifts.where((g) => g.currency == currency).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    int total(Iterable<Gift> items) =>
        items.fold(0, (sum, g) => sum + g.amount);
    final month = _day(now).substring(0, 7);
    return [
      hero(
        t('Given this month', 'ഈ മാസം നൽകിയ തുക', 'تبرعات هذا الشهر'),
        '$currency ${money(total(rows.where((g) => g.date.startsWith(month))))}',
        '${t("All time", "ആകെ", "الإجمالي")}  ·  $currency ${money(total(rows))}',
        extra: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: ink,
          ),
          onPressed: () => giftEditor(),
          icon: const Icon(Icons.add),
          label: Text(record),
        ),
      ),
      card([
        Row(
          children: [
            Expanded(
              child: Text(
                t('Giving history', 'ദാനങ്ങളുടെ പട്ടിക', 'سجل العطاء'),
                style: titleStyle,
              ),
            ),
            currencyPicker(),
          ],
        ),
        gap,
        if (rows.isEmpty)
          hint(
            t(
              'No donations recorded in this currency.',
              'ഈ കറൻസിയിൽ ദാനം രേഖപ്പെടുത്തിയിട്ടില്ല.',
              'لا تبرعات مسجلة بهذه العملة.',
            ),
          ),
        if (rows.isNotEmpty) ...[
          for (final (i, name) in types.indexed)
            if (rows.any((g) => g.kind == i))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(name)),
                    Text(
                      money(total(rows.where((g) => g.kind == i))),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: pine,
                      ),
                    ),
                  ],
                ),
              ),
          const Divider(height: 24),
          for (final g in rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Seal(
                child: Icon(Icons.favorite_outline, size: 20),
              ),
              title: Text('${types[g.kind]} · ${money(g.amount)}'),
              subtitle: Text(
                '${date(DateTime.parse(g.date))}${g.note.isEmpty ? "" : "\n${g.note}"}',
              ),
              onTap: () => giftEditor(old: g),
              trailing: IconButton(
                tooltip: t('Delete', 'മായ്ക്കുക', 'حذف'),
                onPressed: () => removeGift(g),
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ),
        ],
      ]),
      hint(
        t(
          'Local records only. Tap a donation to edit. Totals are separate for each currency.',
          'ഫോണിൽ സൂക്ഷിക്കുന്നു. മാറ്റാൻ രേഖയിൽ അമർത്തുക. ഓരോ കറൻസിക്കും വേറെ കണക്ക്.',
          'سجل محلي فقط. اضغط للتعديل. لكل عملة مجموع منفصل.',
        ),
      ),
    ];
  }

  void selectTab(int i) {
    FocusScope.of(context).unfocus();
    setState(() {
      tab = i;
      now = DateTime.now();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
        child: Material(
          color: const Color(0xffe4eee8),
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                for (final (i, name) in [fasting, zakat, charity].indexed)
                  Expanded(
                    child: Semantics(
                      selected: tab == i,
                      button: true,
                      child: InkWell(
                        onTap: () => selectTab(i),
                        borderRadius: BorderRadius.circular(25),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: tab == i ? pine : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tab == i ? Colors.white : ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
          children: switch (tab) {
            0 => fastPage(),
            1 => zakatPage(),
            _ => charityPage(),
          },
        ),
      ),
    ],
  );
}
