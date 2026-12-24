part of 'daily.dart';

extension _MasbooqGuide on _AcademyState {
  String get masbooqTitle => t(
    'Masbooq · All five prayers',
    'മസ്ബൂഖ് · അഞ്ചു നമസ്കാരങ്ങൾ',
    'المسبوق · الصلوات الخمس',
  );
  String prayerLabel(DailyFard prayer) =>
      prayerNames[lang][obligations[prayer.index]];
  String arrivalLabel(EntryPoint entry) => switch (entry) {
    EntryPoint.standing => t(
      'Standing · I caught Rukoo',
      'നിൽക്കുമ്പോൾ · റുകൂഅ് ലഭിച്ചു',
      'أثناء القيام وأدركت الركوع',
    ),
    EntryPoint.bowing => t(
      'I caught the imam in Rukoo',
      'റുകൂഇൽ ഇമാമിനെ ലഭിച്ചു',
      'أدركت الإمام راكعًا',
    ),
    EntryPoint.afterBow => t(
      'I missed this Rukoo',
      'ഈ റുകൂഅ് ലഭിച്ചില്ല',
      'فاتني هذا الركوع',
    ),
  };
  String resultText(MasbooqPlan plan) {
    final c = plan.caught, m = plan.remaining;
    return t(
      '$c caught · $m to complete',
      '$c ലഭിച്ചു · $m ബാക്കി',
      'أدركت $c · بقي $m',
    );
  }

  String nextAction(MasbooqPlan plan) {
    if (plan.remaining == 0) {
      return t(
        'Finish with the imam. No extra rakʿahs.',
        'ഇമാമിനൊപ്പം പൂർത്തിയാക്കുക. ഇനി റക്അത്ത് ബാക്കിയില്ല.',
        'أتم مع الإمام. لا ركعات باقية.',
      );
    }
    if (plan.caught == 0) {
      return t(
        'Join the current posture before Salam. After the imam finishes, complete the entire prayer without a new opening takbeer.',
        'സലാമിന് മുമ്പ് ഇമാമിന്റെ നിലയിൽ ചേരുക. ഇമാം പൂർത്തിയാക്കിയാൽ പുതിയ തക്ബീറത്തുൽ ഇഹ്റാം കൂടാതെ എല്ലാ റക്അത്തുകളും നിർവഹിക്കുക.',
        'التحق بالإمام على حاله قبل السلام. بعد فراغه صلّ جميع الركعات دون تكبيرة إحرام جديدة.',
      );
    }
    return t(
      'Stay with the imam through the final sitting. Do not give Salam with him. Stand after he finishes.',
      'അവസാന ഇരുത്തം വരെ ഇമാമിനെ പിന്തുടരുക. ഇമാമിനൊപ്പം സലാം വീട്ടരുത്. ഇമാം പൂർത്തിയാക്കിയാൽ എഴുന്നേൽക്കുക.',
      'تابع الإمام حتى الجلوس الأخير ولا تسلّم معه. قم بعد فراغه.',
    );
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
                  style: const TextStyle(
                    color: muted,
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
                heading(
                  t(
                    'Which rakʿah was the imam in?',
                    'ഇമാം ഏത് റക്അത്തിലായിരുന്നു?',
                    'في أي ركعة كان الإمام؟',
                  ),
                ),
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
                heading(
                  t('When did you join?', 'എപ്പോൾ ചേർന്നു?', 'متى التحقت؟'),
                ),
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
                text(
                  t(
                    'Choose “missed” if the imam rose before you bowed, even if you joined during Sujood or the final sitting.',
                    'നിങ്ങൾ കുനിയുന്നതിന് മുമ്പേ ഇമാം നിവർന്നെങ്കിൽ റുകൂഅ് ലഭിച്ചില്ല എന്ന് തിരഞ്ഞെടുക്കുക. സുജൂദും അവസാന ഇരുത്തവും ഇതിൽപ്പെടും.',
                    'اختر «فاتني» إذا رفع الإمام قبل ركوعك، بما في ذلك الدخول في السجود أو الجلوس الأخير.',
                  ),
                ),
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
                        label: Text(
                          t('Step by step', 'ഘട്ടം ഘട്ടമായി', 'خطوة بخطوة'),
                        ),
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
                          t('Rakʿah $n', 'റക്അത്ത് $n', 'الركعة $n'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: pine,
                          ),
                        ),
                        text(unitSummary(plan, n)),
                      ],
                    ],
                  ),
                ),
                color: const Color(0xffd2efe5),
              ),
              gap,
              text(
                t(
                  'For full-length daily Fard prayers, joining before the imam ends the prayer. Assumes no Sujood Sahw by the imam. For uncertain timing, ask a teacher.',
                  'ഇമാം സലാം വീട്ടും മുമ്പ് ചേരുന്ന, ഖസ്‌റ് ചെയ്യാത്ത ഫർള് നമസ്കാരങ്ങൾക്കാണ്. ഇമാമിന് സഹ്‌വിന്റെ സുജൂദ് ഇല്ലെന്ന് കരുതുന്നു. സമയം സംശയമാണെങ്കിൽ പണ്ഡിതനോട് ചോദിക്കുക.',
                  'للفرائض اليومية غير المقصورة عند الالتحاق قبل سلام الإمام دون سجود سهو منه. إن شككت في وقت الإدراك فاسأل أهل العلم.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String unitSummary(MasbooqPlan plan, int n) => [
    switch (plan.surah(n)) {
      ExtraSurah.include => t(
        'Al-Fatihah and a surah',
        'ഫാതിഹയും സൂറത്തും',
        'الفاتحة وسورة',
      ),
      ExtraSurah.missedSunnah => t(
        'Al-Fatihah and a surah if missed',
        'ഫാതിഹയും നേരത്തെ വിട്ടെങ്കിൽ സൂറത്തും',
        'الفاتحة وسورة إن فاتتك',
      ),
      ExtraSurah.none => t('Al-Fatihah', 'ഫാതിഹ', 'الفاتحة'),
    },
    if (plan.qunoot(n) == FajrDua.afterBow)
      t('Qunoot after Rukoo', 'റുകൂഇന് ശേഷം ഖുനൂത്ത്', 'القنوت بعد الركوع'),
    if (plan.qunoot(n) == FajrDua.beforeBow)
      t('Qunoot before Rukoo', 'റുകൂഇന് മുമ്പ് ഖുനൂത്ത്', 'القنوت قبل الركوع'),
    if (n == plan.prayer.units)
      t(
        'Final sitting and Salam',
        'അവസാന ഇരുത്തവും സലാമും',
        'الجلوس الأخير والسلام',
      )
    else if (plan.sitAfter(n))
      t(
        'Sit for tashahhud, then stand',
        'തശഹ്ഹുദിന് ഇരുന്ന് എഴുന്നേൽക്കുക',
        'اجلس للتشهد ثم قم',
      )
    else
      t(
        'Stand after the second Sujood',
        'രണ്ടാം സുജൂദിന് ശേഷം എഴുന്നേൽക്കുക',
        'قم بعد السجدة الثانية',
      ),
  ].join(' · ');

  String followerReading(_School school) => switch (school) {
    _School.shafii => t(
      'Begin Al-Fatihah immediately and quietly, even in an audible prayer. If you joined too late to finish at a normal pace, bow with the imam.',
      'ഉച്ചത്തിൽ ഓതുന്ന നമസ്കാരത്തിലും ഉടനെ പതുക്കെ ഫാതിഹ തുടങ്ങുക. വൈകി ചേർന്നതിനാൽ സാധാരണ വേഗത്തിൽ തീർക്കാൻ സമയമില്ലെങ്കിൽ ഇമാമിനൊപ്പം റുകൂഅ് ചെയ്യുക.',
      'ابدأ الفاتحة فورًا سرًا ولو في الجهرية. إن لم يسعك الوقت لإتمامها بالقراءة المعتدلة بسبب تأخرك فاركع مع الإمام.',
    ),
    _School.hanafi => t(
      'Let the imam recite on your behalf. Do not recite Al-Fatihah or another surah behind him, even in silent prayer.',
      'ഇമാമിന്റെ ഓത്ത് മതി. പതുക്കെ ഓതുന്ന നമസ്കാരത്തിലും ഇമാമിന് പിന്നിൽ ഫാതിഹയോ സൂറത്തോ ഓതരുത്.',
      'قراءة الإمام تكفيك. لا تقرأ الفاتحة ولا سورة خلفه حتى في الصلاة السرية.',
    ),
    _School.maliki => t(
      'Listen during audible recitation. In silent units it is recommended to recite quietly. Bow when the imam bows.',
      'ഉച്ചത്തിലുള്ള ഓത്ത് കേൾക്കുക. പതുക്കെ ഓതുന്ന റക്അത്തുകളിൽ പതുക്കെ ഓതുന്നത് സുന്നത്താണ്. ഇമാം കുനിയുമ്പോൾ റുകൂഅ് ചെയ്യുക.',
      'أنصت في الجهرية وتندب القراءة سرًا في الركعات السرية. اركع بعد ركوع الإمام.',
    ),
    _School.hanbali => t(
      'Listen while the imam recites aloud. Recite quietly in silent units or during his pauses. Follow him into Rukoo.',
      'ഇമാമിന്റെ ഉച്ചത്തിലുള്ള ഓത്ത് കേൾക്കുക. പതുക്കെ ഓതുന്ന റക്അത്തുകളിലും ഇമാമിന്റെ ഇടവേളകളിലും പതുക്കെ ഓതുക. റുകൂഇൽ പിന്തുടരുക.',
      'أنصت لجهر الإمام واقرأ سرًا في السرية وفي سكتاته ثم تابعه في الركوع.',
    ),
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
        '${prayerLabel(plan.prayer)} · ${t("Imam’s rakʿah $joined", "ഇമാമിന്റെ റക്അത്ത് $joined", "ركعة الإمام $joined")}\n${arrivalLabel(plan.entry)}\n\n${nextAction(plan)}',
      ),
      start.first,
      if (plan.entry == EntryPoint.bowing) start[1],
      if (plan.entry == EntryPoint.afterBow)
        _Instruction(
          t('Join without counting', 'എണ്ണാതെ ചേരുക', 'تابع ولا تحسب'),
          t(
            'Follow the current posture, including any remaining prostrations or sitting. Do not bow on your own. Rakʿah $joined does not count for you.',
            'ഇമാമിന്റെ ഇപ്പോഴത്തെ നിലയും ബാക്കിയുള്ള സുജൂദുകളും ഇരുത്തവും പിന്തുടരുക. തനിച്ച് റുകൂഅ് ചെയ്യരുത്. $joined-ാം റക്അത്ത് നിങ്ങൾക്ക് ലഭിച്ചിട്ടില്ല.',
            'تابع الإمام فيما بقي من سجود أو جلوس ولا تركع وحدك. لا تحسب الركعة $joined.',
          ),
          illustration: joined == total ? 4 : null,
        ),
      for (int r = total - plan.caught + 1; r <= total; r++)
        _Instruction(
          t(
            'With imam · $r of $total',
            'ഇമാമിനൊപ്പം · $r / $total',
            'مع الإمام · $r من $total',
          ),
          [
            t(
              'Your count · ${r - plan.remaining} / $total',
              'നിങ്ങളുടെ എണ്ണം · ${r - plan.remaining} / $total',
              'عدد ركعاتك · ${r - plan.remaining} / $total',
            ),
            if (r != joined || plan.entry == EntryPoint.standing)
              followerReading(school),
            t(
              'Follow the imam in Rukoo, rising and both prostrations. Sit between the prostrations.',
              'റുകൂഅ്, നിവരൽ, രണ്ട് സുജൂദുകൾ, ഇടയിലെ ഇരുത്തം എന്നിവയിൽ ഇമാമിനെ പിന്തുടരുക.',
              'تابع الإمام في الركوع والاعتدال والسجدتين والجلوس بينهما.',
            ),
            if (plan.prayer == DailyFard.fajr && r == 2)
              t(
                'If the imam pauses for Qunoot, stay with him until he goes to Sujood.',
                'ഇമാം ഖുനൂത്തിന് നിന്നാൽ സുജൂദിലേക്ക് പോകുംവരെ കൂടെ നിൽക്കുക.',
                'إن قنت الإمام فابق معه حتى يهوي للسجود.',
              ),
            if (r == total)
              t(
                'Sit with the imam for the final tashahhud.',
                'അവസാന തശഹ്ഹുദിന് ഇമാമിനൊപ്പം ഇരിക്കുക.',
                'اجلس مع الإمام للتشهد الأخير.',
              )
            else if (r == 2)
              t(
                'Sit for tashahhud with the imam even if this was your first unit. Stand when he rises.',
                'നിങ്ങളുടെ ആദ്യ റക്അത്താണെങ്കിലും ഇമാമിനൊപ്പം തശഹ്ഹുദിന് ഇരിക്കുക. ഇമാം എഴുന്നേൽക്കുമ്പോൾ എഴുന്നേൽക്കുക.',
                'اجلس للتشهد مع الإمام ولو كانت أول ركعة لك ثم قم معه.',
              )
            else
              t(
                'Stand for the next unit with the imam, even if your own count has reached two.',
                'നിങ്ങളുടെ എണ്ണം രണ്ടായാലും ഇമാമിനൊപ്പം അടുത്ത റക്അത്തിന് നിൽക്കുക.',
                'قم مع الإمام للركعة التالية ولو بلغ عدد ركعاتك اثنتين.',
              ),
          ].join('\n\n'),
          illustration: r == 2 || r == total ? 4 : 3,
        ),
      if (plan.remaining == 0)
        _Instruction(
          t(
            'Finish with the imam',
            'ഇമാമിനൊപ്പം പൂർത്തിയാക്കുക',
            'أتم مع الإمام',
          ),
          t(
            'You caught every rakʿah. Complete the final tashahhud and Salawat. Give Salam after the imam. Do not stand for another unit.',
            'എല്ലാ റക്അത്തും ലഭിച്ചു. അവസാന തശഹ്ഹുദും സ്വലാത്തും പൂർത്തിയാക്കി ഇമാമിന് ശേഷം സലാം പറയുക. വീണ്ടും എഴുന്നേൽക്കേണ്ടതില്ല.',
            'أدركت جميع الركعات. أتم التشهد الأخير والصلاة على النبي ﷺ وسلّم بعد الإمام ولا تقم لركعة أخرى.',
          ),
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
      t('On your own · $k of $m', 'തനിച്ച് · $k / $m', 'منفردًا · $k من $m'),
      [
        t(
          'Your count · $n / ${plan.prayer.units}',
          'നിങ്ങളുടെ എണ്ണം · $n / ${plan.prayer.units}',
          'عدد ركعاتك · $n / ${plan.prayer.units}',
        ),
        if (k == 1)
          t(
            'Stand without restarting the prayer.',
            'നമസ്കാരം പുതുതായി തുടങ്ങാതെ എഴുന്നേൽക്കുക.',
            'قم دون استئناف الصلاة.',
          ),
        switch (plan.volume(n)) {
          RecitationVolume.quiet => t(
            'Recite quietly.',
            'പതുക്കെ ഓതുക.',
            'اقرأ سرًا.',
          ),
          RecitationVolume.audible => t(
            'Recite audibly without disturbing others.',
            'മറ്റുള്ളവർക്ക് ബുദ്ധിമുട്ടില്ലാതെ കേൾക്കെ ഓതുക.',
            'اجهر دون التشويش على غيرك.',
          ),
          RecitationVolume.either => t(
            'You may recite quietly or audibly. Avoid disturbing others.',
            'പതുക്കെയോ കേൾക്കെയോ ഓതാം. മറ്റുള്ളവരെ ബുദ്ധിമുട്ടിക്കരുത്.',
            'لك الجهر أو الإسرار دون التشويش على غيرك.',
          ),
        },
        if (plan.prayer == DailyFard.fajr &&
            plan.caught == 1 &&
            plan.school == _School.shafii)
          t(
            'Repeat Qunoot after Rukoo even if you already joined the imam in it.',
            'ഇമാമിനൊപ്പം ഖുനൂത്ത് ചൊല്ലിയാലും ഈ റക്അത്തിലെ റുകൂഇന് ശേഷം വീണ്ടും ചൊല്ലുക.',
            'يسن القنوت بعد الركوع ولو قنتّ مع الإمام.',
          )
        else if (plan.prayer == DailyFard.fajr &&
            plan.caught == 1 &&
            plan.school == _School.maliki)
          t(
            'This example follows the Maliki view that you do not repeat Qunoot when making up the first unit.',
            'ആദ്യ റക്അത്ത് വീട്ടുമ്പോൾ ഖുനൂത്ത് ആവർത്തിക്കാത്ത മാലികി അഭിപ്രായമാണ് ഇവിടെ.',
            'هذا المثال على القول المالكي بعدم إعادة القنوت عند قضاء الأولى.',
          ),
        if (finalUnit)
          t(
            'After both prostrations, sit for the final tashahhud.',
            'രണ്ട് സുജൂദിനും ശേഷം അവസാന തശഹ്ഹുദിന് ഇരിക്കുക.',
            'بعد السجدتين اجلس للتشهد الأخير.',
          )
        else if (plan.sitAfter(n))
          t(
            'After both prostrations, sit for tashahhud before standing again.',
            'രണ്ട് സുജൂദിന് ശേഷം എഴുന്നേൽക്കും മുമ്പ് തശഹ്ഹുദിന് ഇരിക്കുക.',
            'بعد السجدتين اجلس للتشهد قبل القيام.',
          )
        else
          t(
            'After the second prostration stand for the next unit without tashahhud.',
            'രണ്ടാം സുജൂദിനു ശേഷം തശഹ്ഹുദില്ലാതെ അടുത്ത റക്അത്തിന് നിൽക്കുക.',
            'بعد السجدة الثانية قم للركعة التالية دون تشهد.',
          ),
      ].join('\n\n'),
    );
  }
}
