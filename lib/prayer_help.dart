part of 'daily.dart';

extension _PrayerHelp on _AcademyState {
  String get helpTitle => t(
    'Sujood, Masbooq & mistakes',
    'സുജൂദ്, മസ്ബൂഖ്, പിഴവുകൾ',
    'السجود والمسبوق والأخطاء',
  );
  Widget prayerHelpLink(_School selected) => studyLink(
    Icons.checklist_rounded,
    helpTitle,
    () => openPrayerHelp(selected),
  );

  void openPrayerHelp(_School selected) {
    var school = selected == _School.general ? _School.shafii : selected;
    home.page(
      helpTitle,
      (_) => StatefulBuilder(
        builder: (context, update) {
          Widget link(
            String title,
            int art,
            List<_Instruction> steps,
            String reference,
          ) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: home.panel(
              ListTile(
                leading: _figure(art, 48),
                title: Text(title, style: titleStyle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openGuide(
                  title,
                  steps,
                  '${fiqhReference(school)} · $reference',
                  school: school,
                ),
              ),
            ),
          );
          final missed = t(
            'Missed the first sitting',
            'ആദ്യ ഇരുത്തം മറന്നു',
            'نسيان الجلوس الأول',
          );
          final sahw = sahwSteps(school);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (selected == _School.general) ...[
                heading(
                  t(
                    'Choose a school to study',
                    'പഠിക്കാൻ മദ്ഹബ് തിരഞ്ഞെടുക്കുക',
                    'اختر مذهبًا للدراسة',
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final s in _School.values.skip(1))
                      ChoiceChip(
                        label: Text(schoolName(s)),
                        selected: s == school,
                        onSelected: (_) => update(() => school = s),
                      ),
                  ],
                ),
              ] else
                heading(schoolName(school)),
              gap,
              text(
                t(
                  'The correction examples assume you are praying alone. In congregation follow the imam. Ask a teacher about combined mistakes or persistent doubts.',
                  'തിരുത്തലുകൾ ഒറ്റയ്ക്ക് നമസ്കരിക്കുന്നതിന്റെ ഉദാഹരണങ്ങളാണ്. ജമാഅത്തിൽ ഇമാമിനെ പിന്തുടരുക. ഒന്നിലധികം തെറ്റുകളോ നിരന്തര സംശയമോ ഉണ്ടെങ്കിൽ പണ്ഡിതനോട് ചോദിക്കുക.',
                  'أمثلة التصحيح للمنفرد. في الجماعة تابع الإمام. اسأل أهل العلم عند اجتماع الأخطاء أو تكرر الوسواس.',
                ),
              ),
              gap,
              heading(t('Sujood Sahw', 'സഹ്‌വിന്റെ സുജൂദ്', 'سجود السهو')),
              gap,
              link(missed, 4, [
                _Instruction(
                  t('Already standing', 'എഴുന്നേറ്റുകഴിഞ്ഞാൽ', 'بعد القيام'),
                  t(
                    'You forgot the sitting after two rakʿahs of Dhuhr. You are fully upright and have begun reciting in the third. Continue without sitting back down. Complete the remaining rakʿahs.',
                    'ളുഹറിൽ രണ്ട് റക്അത്ത് കഴിഞ്ഞുള്ള ഇരുത്തം മറന്ന് മൂന്നാമത്തേതിൽ നിവർന്ന് നിന്ന് ഓത്ത് തുടങ്ങിക്കഴിഞ്ഞു. ഇനി തിരിച്ചിരിക്കാതെ ശേഷിക്കുന്ന റക്അത്തുകൾ പൂർത്തിയാക്കുക.',
                    'نسيت الجلوس بعد ركعتين من الظهر واستتممت قائمًا وبدأت القراءة في الثالثة. لا ترجع للجلوس. أتم ما بقي من الصلاة.',
                  ),
                ),
                ...sahw,
              ], 'Bukhari 1224 · Muslim 570'),
              link(
                t(
                  'Three or four rakʿahs?',
                  'മൂന്നോ നാലോ റക്അത്ത്?',
                  'ثلاث أم أربع؟',
                ),
                2,
                doubtSteps(school),
                'Muslim 571 · Bukhari 401',
              ),
              heading(
                t('Sujood Tilawah', 'തിലാവത്തിന്റെ സുജൂദ്', 'سجود التلاوة'),
              ),
              gap,
              for (final inside in [false, true])
                link(
                  inside
                      ? t('During Namaz', 'നമസ്കാരത്തിനുള്ളിൽ', 'داخل الصلاة')
                      : t(
                          'Outside Namaz',
                          'നമസ്കാരത്തിന് പുറത്ത്',
                          'خارج الصلاة',
                        ),
                  3,
                  tilawahSteps(school, inside),
                  'Quran 32:15 · Bukhari 1075, 1077 · Muslim 575',
                ),
              heading(
                t(
                  'Masbooq · Joining late',
                  'മസ്ബൂഖ് · വൈകി ചേരൽ',
                  'المسبوق · إدراك الجماعة',
                ),
              ),
              gap,
              link(
                t('Joining during Rukoo', 'റുകൂഇൽ ചേരൽ', 'إدراك الركوع'),
                2,
                joinSteps(school),
                'Bukhari 636, 783 · Abu Dawud 893',
              ),
              studyLink(
                Icons.format_list_numbered,
                masbooqTitle,
                () => openMasbooq(school),
              ),
              gap,
              heading(t('Common mistakes', 'സാധാരണ പിഴവുകൾ', 'أخطاء شائعة')),
              gap,
              link(
                t(
                  'Missed Fajr Qunoot',
                  'സുബ്ഹിലെ ഖുനൂത്ത് വിട്ടു',
                  'ترك قنوت الفجر',
                ),
                12,
                missedQunoot(school),
                'Abu Dawud 1443 · al-Nawawi, al-Majmuʿ · al-Dardir, al-Sharh al-Saghir',
              ),
              link(
                t('Skipped Rukoo', 'റുകൂഅ് വിട്ടു', 'نسيان الركوع'),
                2,
                skippedBow(school),
                'Bukhari 757 · Muslim 572',
              ),
              link(
                t(
                  'Rushing the postures',
                  'ധൃതിയിൽ നമസ്കരിക്കൽ',
                  'العجلة في الصلاة',
                ),
                4,
                calmSteps(school),
                'Bukhari 757 · Muslim 397',
              ),
            ],
          );
        },
      ),
    );
  }

  List<_Instruction> sahwSteps(_School school, {bool addition = false}) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final after = maliki && addition;
    return [
      if (hanafi)
        _Instruction(
          t(
            'One Salam to the right',
            'വലത്തേക്ക് ഒരു സലാം',
            'تسليمة عن اليمين',
          ),
          t(
            'At the end, sit and recite the final tashahhud. Give one Salam to the right, then return to face the Qibla for the two prostrations.',
            'അവസാനം ഇരുന്ന് തശഹ്ഹുദ് ചൊല്ലുക. വലത്തേക്ക് ഒരു സലാം പറഞ്ഞ് ഖിബ്‌ലയിലേക്ക് തിരിയുക. ഇനി രണ്ട് സുജൂദുകൾ ചെയ്യുക.',
            'في القعدة الأخيرة اقرأ التشهد وسلّم تسليمة واحدة عن يمينك ثم استقبل القبلة للسجدتين.',
          ),
          illustration: 5,
        )
      else if (after)
        _Instruction(
          t('After Salam · Baʿdi', 'സലാമിന് ശേഷം · ബഅ്ദി', 'السجود البعدي'),
          t(
            'This case involves a possible or actual addition. Finish your prayer with Salam, then intend the two prostrations of forgetfulness.',
            'ഇവിടെ അധികമായി ചെയ്തതോ അതിന് സാധ്യതയോ ഉണ്ട്. സലാം വീട്ടിയ ശേഷം സഹ്‌വിന്റെ രണ്ട് സുജൂദുകൾ കരുതുക.',
            'هنا زيادة محققة أو محتملة. أتم صلاتك بالسلام ثم انوِ سجدتي السهو.',
          ),
          illustration: 5,
        )
      else
        _Instruction(
          t('Before Salam', 'സലാമിന് മുമ്പ്', 'قبل السلام'),
          school == _School.shafii
              ? t(
                  'After the final tashahhud and Salawat, before Salam, intend two prostrations of forgetfulness in your heart. They are Sunnah in this case.',
                  'അവസാന തശഹ്ഹുദും സ്വലാത്തും കഴിഞ്ഞ് സലാമിന് മുമ്പ് സഹ്‌വിന്റെ രണ്ട് സുജൂദുകൾ മനസ്സിൽ കരുതുക. ഇവിടെ ഇത് സുന്നത്താണ്.',
                  'بعد التشهد الأخير والصلاة على النبي ﷺ وقبل السلام انوِ بقلبك سجدتي السهو. هما سنة هنا.',
                )
              : maliki
              ? t(
                  'This omission calls for Qabli. After the final tashahhud, make the two prostrations before Salam.',
                  'ഈ കുറവിന് ഖബ്‌ലി ചെയ്യുക. അവസാന തശഹ്ഹുദിന് ശേഷം സലാമിന് മുമ്പ് രണ്ട് സുജൂദ് ചെയ്യുക.',
                  'هذا النقص يستدعي السجود القبلي. بعد التشهد الأخير اسجد سجدتين قبل السلام.',
                )
              : t(
                  'For this case, complete the final tashahhud and Salawat, then make the two prostrations before Salam.',
                  'ഈ സാഹചര്യത്തിൽ അവസാന തശഹ്ഹുദും സ്വലാത്തും പൂർത്തിയാക്കി സലാമിന് മുമ്പ് രണ്ട് സുജൂദ് ചെയ്യുക.',
                  'في هذه الحالة أتم التشهد الأخير والصلاة على النبي ﷺ ثم اسجد سجدتين قبل السلام.',
                ),
          illustration: 4,
        ),
      prostrationStep(t('First prostration', 'ആദ്യ സുജൂദ്', 'السجدة الأولى')),
      _Instruction(
        t('Sit between them', 'ഇടയിൽ ഇരിക്കുക', 'الجلوس بينهما'),
        t(
          'Say Allāhu akbar as you rise. Sit calmly and ask Allah for forgiveness.',
          'തക്ബീർ ചൊല്ലി ഉയർന്ന് ശാന്തമായി ഇരിക്കുക. അല്ലാഹുവിനോട് പൊറുക്കാൻ തേടുക.',
          'كبّر عند الرفع واجلس مطمئنًا واستغفر الله.',
        ),
        illustration: 4,
        arabic: 'رَبِّ اغْفِرْ لِي',
        reading: 'Rabbighfir lī',
      ),
      prostrationStep(
        t('Second prostration', 'രണ്ടാം സുജൂദ്', 'السجدة الثانية'),
      ),
      _Instruction(
        t('Return to sitting', 'വീണ്ടും ഇരിക്കുക', 'العودة للجلوس'),
        hanafi
            ? t(
                'Rise with takbeer. Repeat the tashahhud, recite Salawat and dua, then give Salam to the right and left.',
                'തക്ബീർ ചൊല്ലി ഇരിക്കുക. തശഹ്ഹുദ് വീണ്ടും ചൊല്ലി സ്വലാത്തും ദുആയും കഴിഞ്ഞ് വലത്തേക്കും ഇടത്തേക്കും സലാം പറയുക.',
                'ارفع مكبرًا وأعد التشهد وصلّ على النبي ﷺ وادع ثم سلّم يمينًا وشمالًا.',
              )
            : maliki
            ? t(
                'Rise with takbeer. Sit, repeat the tashahhud and give one Salam.',
                'തക്ബീർ ചൊല്ലി ഇരിക്കുക. വീണ്ടും തശഹ്ഹുദ് ചൊല്ലി ഒരു സലാം പറയുക.',
                'ارفع مكبرًا واجلس وأعد التشهد ثم سلّم تسليمة واحدة.',
              )
            : t(
                'Rise with takbeer and sit. Give Salam to the right and left without repeating the tashahhud.',
                'തക്ബീർ ചൊല്ലി ഇരിക്കുക. തശഹ്ഹുദ് ആവർത്തിക്കാതെ വലത്തേക്കും ഇടത്തേക്കും സലാം പറയുക.',
                'ارفع مكبرًا واجلس ثم سلّم يمينًا وشمالًا دون إعادة التشهد.',
              ),
        illustration: 5,
      ),
    ];
  }

  _Instruction prostrationStep(String name) => _Instruction(
    name,
    t(
      'Say Allāhu akbar as you go down. Settle in Sujood and glorify your Lord, the Most High, for example three times.',
      'തക്ബീർ ചൊല്ലി സുജൂദിലേക്ക് പോകുക. അടങ്ങിയ ശേഷം അത്യുന്നതനായ രക്ഷിതാവിനെ സ്തുതിക്കുക. ഉദാഹരണത്തിന് മൂന്നു തവണ.',
      'كبّر عند الهوي واسجد مطمئنًا وسبّح ربك الأعلى ثلاثًا مثلًا.',
    ),
    illustration: 3,
    arabic: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
    reading: 'Subḥāna rabbiyal-aʿlā',
  );

  List<_Instruction> doubtSteps(_School school) => [
    _Instruction(
      t('Check the situation', 'സാഹചര്യം പരിശോധിക്കുക', 'تحديد الحالة'),
      t(
        'During Dhuhr you remember sitting after two, but cannot tell whether this is the third or fourth rakʿah. This example concerns a real doubt during prayer, not a passing thought after finishing.',
        'ളുഹറിൽ രണ്ട് കഴിഞ്ഞ് ഇരുന്നത് ഓർമയുണ്ട്. ഇപ്പോൾ മൂന്നോ നാലോ എന്ന് ഉറപ്പില്ല. ഇത് നമസ്കാരത്തിനിടയിലെ യഥാർഥ സംശയമാണ്. കഴിഞ്ഞ ശേഷമുള്ള ചിന്തയല്ല.',
        'في الظهر تذكر أنك جلست بعد ركعتين لكنك لا تدري أهذه الثالثة أم الرابعة. المثال لشك حقيقي أثناء الصلاة لا لخاطر بعد الفراغ.',
      ),
    ),
    if (school == _School.hanafi) ...[
      _Instruction(
        t(
          'First or repeated doubt?',
          'ആദ്യമോ ആവർത്തിക്കുന്നതോ?',
          'أول شك أم متكرر؟',
        ),
        t(
          'In this Hanafi account, restart for a first-ever unresolved doubt of this kind. If it has happened before, follow your stronger judgment and finish normally. Only continue to the next steps if it has happened before and neither count seems more likely.',
          'ഈ ഹനഫി അഭിപ്രായത്തിൽ ഇത്തരത്തിൽ ജീവിതത്തിൽ ആദ്യമായി തീരാത്ത സംശയം വന്നാൽ വീണ്ടും തുടങ്ങുക. മുമ്പും ഉണ്ടായിട്ടുണ്ടെങ്കിൽ കൂടുതൽ സാധ്യതയുള്ളത് സ്വീകരിച്ച് സാധാരണ പോലെ പൂർത്തിയാക്കുക. ആവർത്തിക്കുകയും രണ്ടും തുല്യമായി തോന്നുകയും ചെയ്താൽ മാത്രം അടുത്ത ഘട്ടങ്ങളിലേക്ക് പോകുക.',
          'على هذا القول الحنفي إن كان أول شك من هذا النوع في حياتك ولم يحسم فأعد الصلاة. وإن تكرر فاعمل بغالب ظنك وأتم كالمعتاد. الخطوات التالية فقط عند تكرر الشك دون ترجيح.',
        ),
      ),
      _Instruction(
        t('If equally unsure', 'രണ്ടും തുല്യമെങ്കിൽ', 'عند تساوي الاحتمالين'),
        t(
          'Count three. Sit for tashahhud after this unit in case it is the fourth. Then pray one more and sit for the final tashahhud.',
          'മൂന്ന് എന്ന് കണക്കാക്കുക. നാലാകാൻ സാധ്യതയുള്ളതിനാൽ ഈ റക്അത്തിനു ശേഷം തശഹ്ഹുദിന് ഇരിക്കുക. പിന്നെ ഒന്ന് കൂടി നമസ്കരിച്ച് അവസാന തശഹ്ഹുദിന് ഇരിക്കുക.',
          'ابن على ثلاث واجلس للتشهد لاحتمال أنها الرابعة ثم أضف ركعة واجلس للتشهد الأخير.',
        ),
      ),
    ] else
      _Instruction(
        t('Count three', 'മൂന്നായി കണക്കാക്കുക', 'ابن على ثلاث'),
        t(
          'With neither count more likely, take three as certain. Complete one more rakʿah for four, then sit for the final tashahhud. The next steps assume the doubt remains.',
          'രണ്ടിനും തുല്യ സാധ്യതയെങ്കിൽ ഉറപ്പുള്ള മൂന്ന് എടുക്കുക. ഒന്ന് കൂടി നമസ്കരിച്ച് നാല് പൂർത്തിയാക്കി അവസാന തശഹ്ഹുദിന് ഇരിക്കുക. സംശയം തുടരുന്ന സാഹചര്യമാണ് ഇനി.',
          'إن لم يترجح أحد العددين فخذ باليقين وهو ثلاث وأتم بركعة ثم اجلس للتشهد الأخير. ما يلي عند استمرار الشك.',
        ),
      ),
    ...sahwSteps(school, addition: true),
  ];

  List<_Instruction> tilawahSteps(_School school, bool inside) {
    final withSalam = school == _School.shafii || school == _School.hanbali;
    return [
      _Instruction(
        t('A verse of prostration', 'സുജൂദിന്റെ ആയത്ത്', 'آية سجدة'),
        school == _School.hanafi
            ? t(
                'When you recite a verse of prostration such as Quran 32:15, Tilawah is Wajib. Here is the method for a separate prostration.',
                'ഖുർആൻ 32:15 പോലുള്ള സുജൂദിന്റെ ആയത്ത് ഓതിയാൽ തിലാവത്തിന്റെ സുജൂദ് വാജിബാണ്. പ്രത്യേകമായി സുജൂദ് ചെയ്യുന്ന രീതി താഴെ.',
                'إذا تلوت آية سجدة مثل الآية ١٥ من سورة السجدة وجب سجود التلاوة. هذه طريقة السجدة المستقلة.',
              )
            : t(
                'When you recite a verse of prostration such as Quran 32:15, one prostration is recommended. Schools differ on some verse locations.',
                'ഖുർആൻ 32:15 പോലുള്ള സുജൂദിന്റെ ആയത്ത് ഓതിയാൽ ഒരു സുജൂദ് സുന്നത്താണ്. ചില ആയത്തുകളിൽ മദ്ഹബുകൾക്കിടയിൽ വ്യത്യാസമുണ്ട്.',
                'إذا تلوت آية سجدة مثل الآية ١٥ من سورة السجدة يسن سجود واحد. تختلف المذاهب في بعض المواضع.',
              ),
      ),
      if (inside)
        _Instruction(
          t('While standing', 'നിൽക്കുമ്പോൾ', 'أثناء القيام'),
          t(
            'When praying alone, prostrate straight after the verse without a new opening takbeer. In congregation follow the imam. Do not prostrate independently if the imam continues reciting.',
            'ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ പുതിയ തക്ബീറത്തുൽ ഇഹ്റാം ഇല്ലാതെ ആയത്തിന് ശേഷം സുജൂദ് ചെയ്യുക. ജമാഅത്തിൽ ഇമാമിനെ പിന്തുടരുക. ഇമാം ഓത്ത് തുടർന്നാൽ തനിച്ച് സുജൂദ് ചെയ്യരുത്.',
            'إن صليت منفردًا فاسجد عقب الآية بلا تكبيرة إحرام جديدة. وفي الجماعة تابع الإمام ولا تسجد وحدك إن استمر في القراءة.',
          ),
        )
      else ...[
        _Instruction(
          t('Prepare', 'ഒരുങ്ങുക', 'الاستعداد'),
          t(
            'At a permitted time, have Wudu, cover the awrah, use a clean place and face the Qibla. Intend the prostration of recitation.',
            'അനുവദനീയമായ സമയത്ത് വുദൂവോടെ ഔറത്ത് മറച്ച് ശുദ്ധമായ സ്ഥലത്ത് ഖിബ്‌ലക്ക് തിരിയുക. തിലാവത്തിന്റെ സുജൂദ് കരുതുക.',
            'في وقت جائز كن على طهارة واستر العورة واستقبل القبلة في مكان طاهر وانوِ سجود التلاوة.',
          ),
        ),
        if (school == _School.shafii)
          _Instruction(
            t('Opening takbeer', 'തക്ബീറത്തുൽ ഇഹ്റാം', 'تكبيرة الإحرام'),
            t(
              'With your intention say the opening takbeer. Raising the hands here is Sunnah. The next takbeer is for going down.',
              'നിയ്യത്തോടെ തക്ബീറത്തുൽ ഇഹ്റാം ചൊല്ലുക. ഇവിടെ കൈ ഉയർത്തൽ സുന്നത്താണ്. അടുത്ത തക്ബീർ സുജൂദിലേക്ക് പോകാനാണ്.',
              'كبّر للإحرام مع النية ويسن رفع اليدين. التكبيرة التالية للهوي.',
            ),
            illustration: 0,
            arabic: 'اللَّهُ أَكْبَرُ',
            reading: 'Allāhu akbar',
          ),
      ],
      prostrationStep(t('One prostration', 'ഒരു സുജൂദ്', 'سجدة واحدة')),
      if (inside)
        _Instruction(
          t('Resume recitation', 'ഓത്ത് തുടരുക', 'متابعة التلاوة'),
          t(
            'Rise with takbeer and stand upright. Resume Quran recitation, then bow and complete the rakʿah normally. This single prostration does not replace either of the two after Rukoo.',
            'തക്ബീർ ചൊല്ലി നിവർന്ന് നിൽക്കുക. ഖുർആൻ ഓത്ത് തുടർന്ന് റുകൂഅ് ചെയ്ത് റക്അത്ത് പതിവുപോലെ പൂർത്തിയാക്കുക. റുകൂഇന് ശേഷമുള്ള രണ്ട് സുജൂദും ചെയ്യണം.',
            'ارفع مكبرًا واستو قائمًا وتابع القراءة ثم اركع وأتم الركعة كالمعتاد. لا تغني هذه السجدة عن السجدتين بعد الركوع.',
          ),
        )
      else
        _Instruction(
          t('Rise from Sujood', 'സുജൂദിൽ നിന്ന് ഉയരുക', 'الرفع من السجود'),
          withSalam
              ? t(
                  'Rise with takbeer, sit upright and give Salam without tashahhud.',
                  'തക്ബീർ ചൊല്ലി നിവർന്നിരുന്ന് തശഹ്ഹുദില്ലാതെ സലാം പറയുക.',
                  'ارفع مكبرًا واجلس معتدلًا وسلّم بلا تشهد.',
                )
              : t(
                  'Rise with takbeer. This completes the prostration without tashahhud or Salam.',
                  'തക്ബീർ ചൊല്ലി ഉയരുക. തശഹ്ഹുദോ സലാമോ ഇല്ലാതെ സുജൂദ് പൂർത്തിയായി.',
                  'ارفع مكبرًا وتمت السجدة بلا تشهد ولا سلام.',
                ),
          illustration: withSalam ? 5 : 4,
        ),
    ];
  }

  List<_Instruction> joinSteps(_School school) => [
    _Instruction(
      t('Enter calmly', 'ശാന്തമായി ചേരുക', 'الدخول بسكينة'),
      t(
        'Walk to the row without running. Face Qibla and intend this prayer behind the imam. Say the entire opening takbeer while standing upright if able, even if the imam is already bowing.',
        'ഓടാതെ സ്വഫിൽ ചേരുക. ഖിബ്‌ലക്ക് തിരിഞ്ഞ് ഇമാമിനെ പിന്തുടർന്ന് നമസ്കരിക്കാൻ കരുതുക. ഇമാം റുകൂഇലാണെങ്കിലും കഴിയുമെങ്കിൽ നിവർന്ന് നിന്നുകൊണ്ട് തക്ബീറത്തുൽ ഇഹ്റാം മുഴുവനായി ചൊല്ലുക.',
        'امش إلى الصف بسكينة واستقبل القبلة وانوِ الصلاة مقتديًا بالإمام. أتم تكبيرة الإحرام قائمًا إن استطعت ولو كان الإمام راكعًا.',
      ),
      illustration: 0,
      arabic: 'اللَّهُ أَكْبَرُ',
      reading: 'Allāhu akbar',
    ),
    _Instruction(
      t('Catch the bow', 'റുകൂഅ് ലഭിക്കൽ', 'إدراك الركوع'),
      t(
        'Say another takbeer as you bow. If you reach a settled Rukoo while the imam is still bowing, count this rakʿah. If the imam has already risen before you bow, join him and leave this rakʿah out of your count.',
        'മറ്റൊരു തക്ബീർ ചൊല്ലി കുനിയുക. ഇമാം റുകൂഇലിരിക്കെ റുകൂഇൽ അടങ്ങാൻ കഴിഞ്ഞാൽ ആ റക്അത്ത് എണ്ണുക. നിങ്ങൾ കുനിയും മുമ്പ് ഇമാം നിവർന്നുകഴിഞ്ഞെങ്കിൽ പിന്തുടരുക, ആ റക്അത്ത് എണ്ണരുത്.',
        'كبّر للركوع. إذا اطمأننت راكعًا والإمام لا يزال راكعًا فقد أدركت الركعة. إن كان قد رفع قبل ركوعك فتابعه ولا تحسبها.',
      ),
      illustration: 2,
    ),
    _Instruction(
      t('Joining later', 'അതിലും വൈകിയാൽ', 'الدخول بعد الركوع'),
      t(
        'If you arrive in Sujood or tashahhud, start with the standing takbeer and join that posture. Wait for the imam to finish. If you owe rakʿahs, do not end your prayer with the imam.',
        'സുജൂദിലോ തശഹ്ഹുദിലോ എത്തിയാൽ നിന്ന് തക്ബീർ ചൊല്ലി ഇമാമിന്റെ നിലയിൽ ചേരുക. ഇമാം പൂർത്തിയാക്കുന്നതുവരെ കാത്തിരിക്കുക. റക്അത്ത് ബാക്കിയുണ്ടെങ്കിൽ ഇമാമിനൊപ്പം സലാം വീട്ടരുത്.',
        'إن وصلت في السجود أو التشهد فكبّر للإحرام قائمًا ثم تابع الإمام في هيئته. انتظر فراغ الإمام ولا تسلّم معه إذا بقيت عليك ركعات.',
      ),
    ),
    lateRule(school),
  ];

  _Instruction lateRule(_School school) => _Instruction(
    t('What remains?', 'ബാക്കി എത്ര?', 'ما الذي بقي؟'),
    switch (school) {
      _School.shafii => t(
        'Count what you caught as the beginning of your prayer. It is recommended to wait for both Salams of the imam. Stand and complete the later units.',
        'ലഭിച്ചത് സ്വന്തം നമസ്കാരത്തിന്റെ തുടക്കമായി എണ്ണുക. ഇമാമിന്റെ രണ്ട് സലാമും കാത്തിരിക്കുക സുന്നത്താണ്. എഴുന്നേറ്റ് അവസാന റക്അത്തുകൾ പൂർത്തിയാക്കുക.',
        'ما أدركته أول صلاتك. يسن انتظار تسليمتي الإمام ثم قم وأتم آخر صلاتك.',
      ),
      _School.hanafi => t(
        'Wait until the imam finishes both Salams. Recite in the units you make up as in the opening units. For sittings, include the units already caught in your count.',
        'ഇമാം രണ്ട് സലാമും പൂർത്തിയാക്കാൻ കാത്തിരിക്കുക. വീട്ടുന്ന റക്അത്തുകളിൽ ആദ്യ റക്അത്തുകളിലെ പോലെ ഓതുക. ഇരുത്തത്തിന് ലഭിച്ച റക്അത്തുകളും എണ്ണുക.',
        'انتظر فراغ الإمام من التسليمتين. اقض أول صلاتك في حق القراءة واحسب ما أدركته في ترتيب القعدات.',
      ),
      _School.maliki => t(
        'After the imam’s Salam, continue the sequence of movements from what you caught. For recitation, make up the earlier units you missed, observing their quiet or audible reading.',
        'ഇമാമിന്റെ സലാമിന് ശേഷം ലഭിച്ച റക്അത്തുകളെ തുടർന്നുള്ള ക്രമത്തിൽ പ്രവർത്തനങ്ങൾ ചെയ്യുക. ഓത്തിൽ നഷ്ടപ്പെട്ട ആദ്യ റക്അത്തുകളുടെ പതിഞ്ഞതോ ഉച്ചത്തിലോ ഉള്ള രീതി പാലിക്കുക.',
        'بعد سلام الإمام ابنِ على ما أدركت في الأفعال واقض ما فاتك في الأقوال مع مراعاة الجهر والإسرار.',
      ),
      _School.hanbali => t(
        'Wait for both Salams. In the classical Hanbali account used here, what you caught is the end of your prayer. Make up the opening units with their recitation.',
        'രണ്ട് സലാമും കാത്തിരിക്കുക. ഇവിടെ സ്വീകരിച്ച ഹൻബലി അഭിപ്രായത്തിൽ ലഭിച്ചത് സ്വന്തം നമസ്കാരത്തിന്റെ അവസാന ഭാഗമാണ്. ആദ്യ റക്അത്തുകൾ അവയുടെ ഓത്തോടെ വീട്ടുക.',
        'انتظر التسليمتين. على المذهب الحنبلي المعروض هنا ما أدركته آخر صلاتك وما تقضيه أولها بقراءته.',
      ),
      _School.general => throw ArgumentError('Choose a school'),
    },
  );

  List<_Instruction> missedQunoot(_School school) => [
    _Instruction(
      t(
        'Second rakʿah of Fajr',
        'സുബ്ഹിന്റെ രണ്ടാം റക്അത്ത്',
        'الركعة الثانية من الفجر',
      ),
      switch (school) {
        _School.shafii => t(
          'If you are still standing after Rukoo, recite Qunoot now. If you have already reached Sujood, do not stand back up for it. The remaining steps apply only if you missed it.',
          'റുകൂഇന് ശേഷം ഇപ്പോഴും നിൽക്കുകയാണെങ്കിൽ ഖുനൂത്ത് ചൊല്ലാം. സുജൂദിലെത്തിയെങ്കിൽ അതിനായി തിരിച്ച് എഴുന്നേൽക്കരുത്. വിട്ടുപോയാൽ മാത്രം അടുത്ത ഘട്ടങ്ങൾ ബാധകം.',
          'إن كنت لا تزال قائمًا بعد الركوع فاقنت الآن. إن وصلت إلى السجود فلا تعد للقنوت. الخطوات التالية عند فواته فقط.',
        ),
        _School.maliki => t(
          'The preferred place is before Rukoo. If you forgot, you may recite it quietly after rising from Rukoo. Do not interrupt the bow or return from Sujood for it.',
          'റുകൂഇന് മുമ്പാണ് ഉത്തമം. മറന്നാൽ റുകൂഇൽ നിന്ന് നിവർന്ന ശേഷം പതുക്കെ ചൊല്ലാം. റുകൂഅ് മുറിക്കുകയോ സുജൂദിൽ നിന്ന് തിരിച്ചുപോകുകയോ അരുത്.',
          'الأفضل قبل الركوع. إن نسيته فلك أن تقنت سرًا بعد الاعتدال. لا تقطع الركوع ولا ترجع من السجود لأجله.',
        ),
        _ => t(
          'Routine Fajr has no regular Qunoot in this school. Rise from Rukoo, stand upright and continue to Sujood. Qunoot in Witr or during a calamity is a separate matter.',
          'ഈ മദ്ഹബിൽ പതിവ് സുബ്ഹിന് ഖുനൂത്ത് ഇല്ല. റുകൂഇൽ നിന്ന് നിവർന്ന് സുജൂദിലേക്ക് പോകുക. വിത്റിലെയും വിപത്തിന്റെയും ഖുനൂത്ത് വേറെയാണ്.',
          'لا قنوت راتب في الفجر عند هذا المذهب. اعتدل بعد الركوع ثم اسجد. لقنوت الوتر والنوازل أحكام أخرى.',
        ),
      },
    ),
    if (school == _School.shafii) ...[
      _Instruction(
        t('Continue Fajr', 'സുബ്ഹ് തുടരുക', 'أتم الفجر'),
        t(
          'Complete both prostrations with the sitting between. Sit for the final tashahhud. Missing Qunoot leaves Fajr valid. The following Sahw steps are recommended.',
          'ഇടയിലെ ഇരുത്തത്തോടെ രണ്ട് സുജൂദും പൂർത്തിയാക്കി അവസാന തശഹ്ഹുദിന് ഇരിക്കുക. ഖുനൂത്ത് വിട്ടാലും സുബ്ഹ് സാധുവാണ്. ഇനി പറയുന്ന സഹ്‌വിന്റെ സുജൂദ് സുന്നത്താണ്.',
          'أتم السجدتين والجلوس بينهما واجلس للتشهد الأخير. صلاتك صحيحة ويسن سجود السهو كما يلي.',
        ),
        illustration: 4,
      ),
      ...sahwSteps(school),
    ] else
      _Instruction(
        t('Finish normally', 'പതിവുപോലെ പൂർത്തിയാക്കുക', 'أتم كالمعتاد'),
        t(
          'Complete the two prostrations, final sitting and Salam. Do not add Sujood Sahw for this alone.',
          'രണ്ട് സുജൂദും അവസാന ഇരുത്തവും സലാമും പൂർത്തിയാക്കുക. ഇതിന് മാത്രം സഹ്‌വിന്റെ സുജൂദ് ചെയ്യരുത്.',
          'أتم السجدتين والجلوس الأخير والسلام. لا تسجد للسهو لهذا وحده.',
        ),
        illustration: 4,
      ),
  ];

  List<_Instruction> skippedBow(_School school) => [
    _Instruction(
      t('Remembered in Sujood', 'സുജൂദിൽ ഓർമ വന്നു', 'تذكرت في السجود'),
      t(
        'You went directly from recitation to the first prostration and are certain you skipped Rukoo. This example applies only if you remember immediately in that prostration. Sahw alone cannot replace a pillar.',
        'ഓത്തിൽ നിന്ന് നേരെ ആദ്യ സുജൂദിൽ പോയി. റുകൂഅ് വിട്ടെന്ന് ഉറപ്പാണ്. ആ സുജൂദിൽ തന്നെ ഓർമ വന്നാൽ മാത്രമുള്ള ഉദാഹരണം. റുക്നിന് പകരം സഹ്‌വിന്റെ സുജൂദ് മാത്രം പോരാ.',
        'انتقلت من القراءة إلى السجدة الأولى وتيقنت أنك تركت الركوع. هذا المثال فقط إن تذكرت فورًا في تلك السجدة. لا يجبر سجود السهو وحده ركنًا متروكًا.',
      ),
      illustration: 3,
    ),
    _Instruction(
      t('Restore the bow', 'റുകൂഅ് നിർവഹിക്കുക', 'تدارك الركوع'),
      school == _School.maliki
          ? t(
              'Rise directly into the bowing posture. Settle in Rukoo, then rise upright.',
              'സുജൂദിൽ നിന്ന് നേരെ റുകൂഇന്റെ നിലയിലേക്ക് ഉയരുക. റുകൂഇൽ അടങ്ങിയ ശേഷം നിവരുക.',
              'ارفع من السجود إلى هيئة الركوع مباشرة واطمئن راكعًا ثم اعتدل قائمًا.',
            )
          : school == _School.hanafi
          ? t(
              'Return to standing. Perform the missed Rukoo and rise upright again.',
              'വീണ്ടും നിവർന്ന് നിന്ന് വിട്ടുപോയ റുകൂഅ് ചെയ്യുക. തുടർന്ന് നിവരുക.',
              'عد إلى القيام ثم اركع واعتدل قائمًا.',
            )
          : t(
              'Return to the missed Rukoo. Bow calmly, then rise and stand upright.',
              'വിട്ടുപോയ റുകൂഇലേക്ക് മടങ്ങുക. റുകൂഇൽ അടങ്ങിയ ശേഷം നിവർന്ന് നിൽക്കുക.',
              'تدارك الركوع المتروك واطمئن فيه ثم ارفع واعتدل قائمًا.',
            ),
      illustration: 2,
    ),
    _Instruction(
      t(
        'Repeat what followed',
        'തുടർന്നുള്ളവ വീണ്ടും ചെയ്യുക',
        'أعد ما بعد الركوع',
      ),
      t(
        'Perform two prostrations with the sitting between them. The earlier prostration does not count. Complete the remaining prayer in order, then follow the Sahw steps.',
        'ഇടയിലെ ഇരുത്തത്തോടെ രണ്ട് സുജൂദ് ചെയ്യുക. നേരത്തെ ചെയ്ത സുജൂദ് എണ്ണരുത്. ബാക്കി നമസ്കാരം ക്രമത്തിൽ പൂർത്തിയാക്കി സഹ്‌വിന്റെ നിർദ്ദേശങ്ങൾ പിന്തുടരുക.',
        'اسجد سجدتين بينهما جلسة ولا تحسب السجدة السابقة. أتم باقي الصلاة بالترتيب ثم اتبع خطوات سجود السهو.',
      ),
      illustration: 3,
    ),
    ...sahwSteps(school, addition: true),
  ];

  List<_Instruction> calmSteps(_School school) => [
    _Instruction(
      t('Settle in Rukoo', 'റുകൂഇൽ അടങ്ങുക', 'الطمأنينة في الركوع'),
      school == _School.hanafi
          ? t(
              'Steadiness is Wajib. Let the limbs come to rest in the bow before rising. A deliberate omission has different consequences from forgetfulness.',
              'അടങ്ങൽ വാജിബാണ്. റുകൂഇൽ അവയവങ്ങൾ അടങ്ങിയ ശേഷം ഉയരുക. മനപ്പൂർവം വിടുന്നതും മറക്കുന്നതും വ്യത്യസ്തമാണ്.',
              'تعديل الأركان واجب. دع أعضاءك تستقر في الركوع قبل الرفع. يختلف الترك عمدًا عن السهو.',
            )
          : t(
              'Stillness is a pillar. Pause long enough for the body to settle in Rukoo. Sahw alone cannot replace a missing pillar.',
              'അടങ്ങൽ റുക്നാണ്. റുകൂഇൽ ശരീരം അടങ്ങാൻ സമയം നൽകുക. റുക്നിന് പകരം സഹ്‌വിന്റെ സുജൂദ് മാത്രം പോരാ.',
              'الطمأنينة ركن. استقر في الركوع حتى تسكن أعضاؤك. لا يجبر سجود السهو وحده ركنًا متروكًا.',
            ),
      illustration: 2,
    ),
    _Instruction(
      t('Straighten fully', 'പൂർണമായി നിവരുക', 'الاعتدال'),
      t(
        'Rise from bowing and let your body settle upright before going down. When following an imam, let the imam begin each movement first.',
        'റുകൂഇൽ നിന്ന് നിവർന്ന് അടങ്ങിയ ശേഷം താഴുക. ജമാഅത്തിൽ ഓരോ ചലനവും ഇമാം ആദ്യം തുടങ്ങട്ടെ.',
        'ارفع من الركوع واستقر قائمًا قبل الهوي. في الجماعة اجعل حركتك بعد حركة الإمام.',
      ),
    ),
    _Instruction(
      t(
        'Separate the prostrations',
        'സുജൂദുകൾക്കിടയിൽ ഇരിക്കുക',
        'الفصل بين السجدتين',
      ),
      t(
        'Pause in the first Sujood. Sit upright and settle before the second Sujood. Pause there too. If you realized later that you skipped a position, ask about that exact case.',
        'ആദ്യ സുജൂദിൽ അടങ്ങുക. രണ്ടാം സുജൂദിന് മുമ്പ് നിവർന്നിരുന്ന് അടങ്ങുക. രണ്ടാമത്തേതിലും അടങ്ങുക. ഒരു നില വിട്ടതായി പിന്നീട് അറിഞ്ഞാൽ ആ സാഹചര്യം വിവരിച്ച് പണ്ഡിതനോട് ചോദിക്കുക.',
        'اطمئن في السجدة الأولى ثم اجلس معتدلًا مطمئنًا ثم اسجد الثانية واطمئن فيها. إن تذكرت لاحقًا أنك تركت ركنًا فاسأل عن حالتك بالتحديد.',
      ),
      illustration: 4,
    ),
  ];
}
