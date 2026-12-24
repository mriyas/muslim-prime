part of 'daily.dart';

typedef _Rite = ({String id, String title, String body, bool count});

class _Pilgrimage extends StatefulWidget {
  final _DailyState home;
  final SharedPreferences store;
  final bool hajj;
  const _Pilgrimage(this.home, this.store, this.hajj);
  @override
  State<_Pilgrimage> createState() => _PilgrimageState();
}

class _PilgrimageState extends State<_Pilgrimage> {
  _DailyState get h => widget.home;
  String t(String e, String m, String a) => h.t(e, m, a);
  String get prefix => widget.hajj ? 'rites.hajj.' : 'rites.umrah.';
  int value(_Rite r) => widget.store.getInt('$prefix${r.id}') ?? 0;
  int target(_Rite r) => r.count ? 7 : 1;
  void change(_Rite r, int n) {
    if (n < 0 || n > target(r)) return;
    HapticFeedback.selectionClick();
    setState(() {
      widget.store.setInt('$prefix${r.id}', n);
    });
  }

  List<_Rite> get steps {
    _Rite step(String id, String name, String body, {bool count = false}) =>
        (id: id, title: name, body: body, count: count);
    final tawaf = t(
      'Begin in line with the Black Stone. Keep the Kaaba to your left. Count one full circuit each time you return to the start.',
      'ഹജറുൽ അസ്‌വദിന് നേരെ തുടങ്ങി കഅ്ബ ഇടതുവശത്താക്കി ചുറ്റുക. തുടക്കത്തിൽ തിരിച്ചെത്തുമ്പോൾ ഒന്ന് എണ്ണുക.',
      'ابدأ بمحاذاة الحجر الأسود واجعل الكعبة عن يسارك. احسب شوطا كلما عدت إلى البداية.',
    );
    final sai = t(
      'Start at Safa. Reaching Marwah is one length. Returning to Safa is the second. Finish the seventh at Marwah.',
      'സ്വഫയിൽ തുടങ്ങുക. മർവയിലെത്തുന്നത് ഒന്ന്. സ്വഫയിലേക്ക് മടങ്ങുന്നത് രണ്ട്. ഏഴാമത്തേത് മർവയിൽ അവസാനിക്കും.',
      'ابدأ من الصفا. الوصول للمروة شوط والعودة للصفا شوط ثان. اختم السابع بالمروة.',
    );
    return [
      step(
        'miqat',
        t('Ihram for Umrah', 'ഉംറയുടെ ഇഹ്‌റാം', 'الإحرام للعمرة'),
        t(
          'Prepare before the miqat. Enter ihram with the intention for Umrah by the miqat and begin the Talbiyah.',
          'മീഖാത്തിന് മുമ്പ് ഒരുങ്ങുക. മീഖാത്ത് കടക്കും മുമ്പ് ഉംറയ്ക്ക് നിയ്യത്ത് ചെയ്ത് ഇഹ്‌റാമിൽ പ്രവേശിച്ച് തൽബിയത്ത് തുടങ്ങുക.',
          'استعد قبل الميقات وأحرم بالعمرة قبل تجاوزه وابدأ التلبية.',
        ),
      ),
      step('tawaf', t('Tawaf', 'ത്വവാഫ്', 'الطواف'), tawaf, count: true),
      step(
        'prayer',
        t('After Tawaf', 'ത്വവാഫിനു ശേഷം', 'بعد الطواف'),
        t(
          'Pray two rakʿahs where space allows. Follow signs to the Sa’i area.',
          'സൗകര്യമുള്ളിടത്ത് രണ്ട് റക്അത്ത് നമസ്കരിക്കുക. സഅ്‌യ് സ്ഥലത്തേക്ക് പോകുക.',
          'صل ركعتين حيث يتيسر ثم اتبع الإشارات إلى المسعى.',
        ),
      ),
      step('sai', t('Sa’i', 'സഅ്‌യ്', 'السعي'), sai, count: true),
      step(
        'hair',
        t('Complete Umrah', 'ഉംറ പൂർത്തിയാക്കുക', 'إتمام العمرة'),
        t(
          'Men shave or shorten their hair. Women trim a small amount. This completes Umrah and ends its ihram.',
          'പുരുഷന്മാർ മുടി വടിക്കുകയോ ചുരുക്കുകയോ ചെയ്യുന്നു. സ്ത്രീകൾ അൽപം മുറിക്കുന്നു. ഇതോടെ ഉംറ പൂർത്തിയാകും.',
          'يحلق الرجل أو يقصر وتقص المرأة شيئا يسيرا من شعرها. بذلك تتم العمرة والتحلل.',
        ),
      ),
      if (widget.hajj) ...[
        step(
          'mina',
          t('8 Dhul Hijjah · Mina', 'ദുൽഹിജ്ജ 8 · മിന', '٨ ذو الحجة · منى'),
          t(
            'Enter ihram again, this time for Hajj. Follow your group to Mina and spend the night there.',
            'ഹജ്ജിനായി വീണ്ടും ഇഹ്‌റാമിൽ പ്രവേശിക്കുക. സംഘത്തോടൊപ്പം മിനയിലെത്തി രാത്രി ചെലവഴിക്കുക.',
            'أحرم بالحج ثم اتجه مع حملتك إلى منى وبت فيها.',
          ),
        ),
        step(
          'arafat',
          t('9 · Arafat', '9 · അറഫ', '٩ · عرفة'),
          t(
            'Stay within the boundaries of Arafat for the standing and supplication. Leave for Muzdalifah after sunset with your group.',
            'അറഫയുടെ അതിർത്തിക്കുള്ളിൽ വുകൂഫും പ്രാർത്ഥനയും നടത്തുക. സൂര്യാസ്തമയ ശേഷം സംഘത്തോടൊപ്പം മുസ്ദലിഫയിലേക്ക് പോകുക.',
            'قف داخل حدود عرفة وأكثر من الدعاء ثم انفر بعد الغروب إلى مزدلفة مع حملتك.',
          ),
        ),
        step(
          'muzdalifah',
          t('Night · Muzdalifah', 'രാത്രി · മുസ്ദലിഫ', 'ليلة مزدلفة'),
          t(
            'Pray Maghrib and Isha and rest at Muzdalifah. Confirm departure arrangements with your guide.',
            'മഗ്‌രിബും ഇശാഉം നമസ്കരിച്ച് മുസ്ദലിഫയിൽ വിശ്രമിക്കുക. മടക്കസമയം ഗൈഡിനോട് ഉറപ്പാക്കുക.',
            'صل المغرب والعشاء وبت بمزدلفة وراجع موعد التحرك مع مرشدك.',
          ),
        ),
        step(
          'eid',
          t('10 · Jamrat al-Aqabah', '10 · ജംറത്തുൽ അഖബ', '١٠ · جمرة العقبة'),
          t(
            'At the assigned time, cast seven pebbles one at a time at Jamrat al-Aqabah. Confirm the Tamattuʿ sacrifice and hair trimming or shaving with your guide.',
            'നിശ്ചിത സമയത്ത് ജംറത്തുൽ അഖബയിൽ ഏഴ് കല്ലുകൾ ഓരോന്നായി എറിയുക. ബലിയും മുടി മുറിക്കലും ഗൈഡിനോട് ഉറപ്പാക്കുക.',
            'ارم جمرة العقبة بسبع حصيات منفردة في الموعد المحدد. راجع هدي التمتع والحلق أو التقصير مع المرشد.',
          ),
        ),
        step(
          'ifadah',
          t('Tawaf al-Ifadah', 'ത്വവാഫുൽ ഇഫാദ', 'طواف الإفاضة'),
          tawaf,
          count: true,
        ),
        step(
          'hajjsai',
          t('Sa’i of Hajj', 'ഹജ്ജിന്റെ സഅ്‌യ്', 'سعي الحج'),
          sai,
          count: true,
        ),
        for (final d in [11, 12, 13])
          step(
            'day$d',
            '$d · ${t("Mina", "മിന", "منى")}${d == 13 ? t(" · If staying", " · തുടരുന്നെങ്കിൽ", " · لمن تأخر") : ""}',
            t(
              'Follow the Mina overnight and departure plan. At the assigned time, stone the small, middle and large Jamarat in order, seven pebbles each.',
              'മിനയിലെ താമസവും മടക്കവും സംഘക്രമത്തിൽ നടത്തുക. നിശ്ചിത സമയത്ത് ചെറിയ, ഇടത്തരം, വലിയ ജംറകളിൽ ക്രമത്തിൽ ഏഴു വീതം കല്ലെറിയുക.',
              'التزم بخطة المبيت والنفر. ارم الصغرى ثم الوسطى ثم الكبرى في وقتك المحدد بسبع حصيات لكل جمرة.',
            ),
          ),
        step(
          'farewell',
          t('Farewell Tawaf', 'വിടവാങ്ങൽ ത്വവാഫ്', 'طواف الوداع'),
          t(
            'Before departure, check whether farewell Tawaf applies to you.',
            'പുറപ്പെടും മുമ്പ് വിടവാങ്ങൽ ത്വവാഫ് ബാധകമാണോ എന്ന് ഉറപ്പാക്കുക.',
            'قبل المغادرة تحقق من لزوم طواف الوداع عليك.',
          ),
        ),
      ],
    ];
  }

  Future<void> reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          t(
            'Clear this checklist and its counters?',
            'ഈ പട്ടികയും എണ്ണവും മായ്ക്കണോ?',
            'مسح هذه القائمة وعداداتها؟',
          ),
        ),
        actions: [
          const CloseButton(),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(t('Reset', 'മായ്ക്കുക', 'إعادة ضبط')),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      setState(() {
        for (final r in steps) {
          widget.store.remove('$prefix${r.id}');
        }
        widget.store.remove('${prefix}short');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final short = widget.store.getBool('${prefix}short') ?? false;
    final list = steps.where((s) => s.id != 'day13' || !short).toList();
    final n = list.where((s) => value(s) == target(s)).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        h._banner(
          widget.hajj
              ? t('Hajj · Tamattuʿ', 'ഹജ്ജ് · തമത്തുഅ്', 'حج التمتع')
              : h.umrah,
          '$n / ${list.length}  ·  ${t("Checklist", "പട്ടിക", "القائمة")}',
          t(
            'A planning aid. Follow your guide for timing, exemptions and the order of rites.',
            'ആസൂത്രണത്തിനുള്ള സഹായം. സമയം, ഇളവുകൾ, ക്രമം എന്നിവയ്ക്ക് ഗൈഡിനെ പിന്തുടരുക.',
            'للتخطيط فقط. اتبع مرشدك في التوقيت والرخص وترتيب المناسك.',
          ),
          button: LinearProgressIndicator(
            value: n / list.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            color: gold,
            backgroundColor: Colors.white24,
          ),
        ),
        if (widget.hajj)
          SwitchListTile(
            title: Text(
              t(
                'Leaving Mina on the 12th',
                '12-ന് മിന വിടുന്നു',
                'التعجل في اليوم الثاني عشر',
              ),
            ),
            value: short,
            onChanged: (v) => setState(() {
              widget.store.setBool('${prefix}short', v);
            }),
          ),
        gap,
        for (final (index, r) in list.indexed) ...[
          h._box([
            Row(
              children: [
                Seal(
                  child: Text(
                    two(index + 1),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(r.title, style: titleStyle)),
                if (!r.count)
                  Checkbox(
                    value: value(r) == 1,
                    onChanged: (v) => change(r, v! ? 1 : 0),
                  )
                else if (value(r) == 7)
                  const Icon(Icons.check_circle, color: pine),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              r.body,
              style: const TextStyle(height: 1.5, color: ink, fontSize: 15),
            ),
            if (r.count) ...[
              gap,
              Row(
                children: [
                  IconButton(
                    tooltip: t('Undo', 'തിരികെ', 'تراجع'),
                    onPressed: value(r) == 0
                        ? null
                        : () => change(r, value(r) - 1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Expanded(
                    child: h._button(
                      '${value(r)} / 7',
                      value(r) == 7 ? Icons.done : Icons.add,
                      value(r) == 7 ? null : () => change(r, value(r) + 1),
                    ),
                  ),
                ],
              ),
            ],
          ]),
          gap,
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: () => h.detail(
                widget.hajj ? h.hajj : h.umrah,
                widget.hajj ? (2, 196) : (2, 158),
                0,
                '',
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(widget.hajj ? '2:196' : '2:158'),
            ),
            TextButton.icon(
              onPressed: () => h.external(Uri.parse('https://www.nusuk.sa/')),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Nusuk'),
            ),
            IconButton(
              tooltip: t('Reset', 'മായ്ക്കുക', 'مسح'),
              onPressed: reset,
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
      ],
    );
  }
}
