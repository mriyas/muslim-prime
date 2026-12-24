part of 'daily.dart';

extension _WorshipLessons on _AcademyState {
  _Instruction get blessings => _Instruction(
    t('Salawat', 'സ്വലാത്ത്', 'الصلاة الإبراهيمية'),
    t(
      'Ask Allah to bless Muhammad ﷺ and his family.',
      'നബി ﷺ ക്കും കുടുംബത്തിനും വേണ്ടി സ്വലാത്ത് ചൊല്ലുക.',
      'صلّ على النبي ﷺ وآله.',
    ),
    arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
    reading: 'Allāhumma ṣalli ʿalā Muḥammadin wa ʿalā āli Muḥammad, kamā ṣallayta ʿalā Ibrāhīma wa ʿalā āli Ibrāhīm, innaka ḥamīdun majīd. Allāhumma bārik ʿalā Muḥammadin wa ʿalā āli Muḥammad, kamā bārakta ʿalā Ibrāhīma wa ʿalā āli Ibrāhīm, innaka ḥamīdun majīd.',
  );

  _Instruction fatiha(String prefix, {bool showHands = true}) => _Instruction(
    '$prefix · ${t("Al-Fatihah", "ഫാതിഹ", "الفاتحة")}',
    t(
      'Stand still and recite all seven verses in order. Say Āmīn after the last verse.',
      'നിന്നുകൊണ്ട് ഏഴ് ആയത്തുകളും ക്രമത്തിൽ ഓതുക. അവസാനം ആമീൻ പറയുക.',
      'اقرأ الفاتحة كاملة قائمًا ثم قل آمين.',
    ),
    illustration: showHands ? 1 : null,
    chapter: 1,
  );

  List<_Instruction> prayerSteps(
    int count, {
    _Form form = _Form.daily,
    bool fajr = false,
    MasbooqPlan? plan,
    required _School school,
  }) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final showHands = school == _School.general || school == _School.shafii;
    final qunootAfterBow =
        fajr && (school == _School.shafii || school == _School.general);
    final steps = <_Instruction>[
      if (plan == null) ...[
        if (form == _Form.daily)
          _Instruction(
            t(
              'Before prayer · Sharth',
              'നമസ്കാരത്തിന്റെ ശർത്വുകൾ',
              'شروط الصلاة',
            ),
            t(
              'Check that the time has begun. Purify yourself, remove impurities from your body, clothing and prayer space, cover your awrah and face the Qibla. This example is for praying alone. Pause calmly in each posture.',
              'സമയം ആയെന്ന് ഉറപ്പാക്കുക. ശുദ്ധി വരുത്തുക. ശരീരം, വസ്ത്രം, സ്ഥലം എന്നിവയിൽ നിന്ന് നജസ് നീക്കുക. ഔറത്ത് മറച്ച് ഖിബ്‌ലയിലേക്ക് തിരിയുക. ഇത് ഒറ്റയ്ക്ക് നമസ്കിക്കുന്ന മാതൃകയാണ്. ഓരോ നിലയിലും അടങ്ങുക.',
              'تأكد من دخول الوقت والطهارة وإزالة النجاسة عن البدن والثوب والمكان وستر العورة واستقبال القبلة. هذا مثال للمنفرد. اطمئن في كل ركن.',
            ),
          ),
        _Instruction(
          t('Opening takbeer', 'തക്ബീറത്തുൽ ഇഹ്റാം', 'تكبيرة الإحرام'),
          form != _Form.daily
              ? t(
                  'Face the Qibla in a state of purity. Intend this prayer, raise your hands and say Allāhu akbar.',
                  'ശുദ്ധിയോടെ ഖിബ്‌ലക്ക് തിരിഞ്ഞ് ഈ നമസ്കാരം കരുതി കൈകൾ ഉയർത്തി തക്ബീർ ചൊല്ലുക.',
                  'استقبل القبلة على طهارة وانوِ هذه الصلاة وارفع يديك وكبّر.',
                )
              : t(
                  'Stand if able. Intend this obligatory prayer in your heart as you begin. Raise your hands and say “Allah is greatest.”',
                  'കഴിയുമെങ്കിൽ നിൽക്കുക. ഈ ഫർള് നമസ്കാരം മനസ്സിൽ കരുതി കൈകൾ ഉയർത്തി തക്ബീർ ചൊല്ലുക. അല്ലാഹു ഏറ്റവും വലിയവനാണ്.',
                  'قم إن استطعت وانوِ الفريضة بقلبك عند البدء وارفع يديك وكبّر.',
                ),
          illustration: 0,
          arabic: 'اللَّهُ أَكْبَرُ',
          reading: 'Allāhu akbar',
        ),
        posture(school),
        if (!maliki && form != _Form.eid) openingDua,
      ],
    ];
    for (int r = (plan?.caught ?? 0) + 1; r <= count; r++) {
      final extra = hanafi
          ? 3
          : r == 2
          ? 5
          : (maliki || school == _School.hanbali)
          ? 6
          : 7;
      final reading =
          plan?.surah(r) ?? (r <= 2 ? ExtraSurah.include : ExtraSurah.none);
      final unit = t('Rakʿah $r', 'റക്അത്ത് $r', 'الركعة $r');
      final bow = _Instruction(
        '$unit · ${t("Rukoo", "റുകൂഅ്", "الركوع")}',
        t(
          'Say Allāhu akbar and bow. Rest your hands on your knees and keep your back level. Glorify your Lord, the Magnificent, three times.',
          'തക്ബീർ ചൊല്ലി കുനിയുക. കൈകൾ മുട്ടിൽ വച്ച് പുറം നേരെയാക്കുക. മഹാനായ രക്ഷിതാവിനെ സ്തുതിച്ച് മൂന്നു തവണ ചൊല്ലുക.',
          'كبّر واركع وضع يديك على ركبتيك وسوِّ ظهرك وسبّح ثلاثًا.',
        ),
        illustration: 2,
        arabic: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
        reading: 'Subḥāna rabbiyal-ʿaẓīm',
      );
      _Instruction prostrate(int n) => _Instruction(
        '$unit · ${t("Sujood", "സുജൂദ്", "السجود")} $n',
        t(
          'Say Allāhu akbar. Place your forehead and nose, both palms, knees and toes on the ground. Lift your forearms. Glorify your Lord, the Most High, three times.',
          'തക്ബീർ ചൊല്ലി നെറ്റി, മൂക്ക്, ഇരു കൈപ്പത്തികൾ, മുട്ടുകൾ, കാൽവിരലുകൾ എന്നിവ നിലത്ത് വയ്ക്കുക. കൈമുട്ടുകൾ ഉയർത്തുക. അത്യുന്നതനായ രക്ഷിതാവിനെ സ്തുതിച്ച് മൂന്നു തവണ ചൊല്ലുക.',
          'كبّر واسجد على الجبهة والأنف والكفين والركبتين وأطراف القدمين وارفع ساعديك وسبّح ثلاثًا.',
        ),
        illustration: 3,
        arabic: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
        reading: 'Subḥāna rabbiyal-aʿlā',
      );
      steps.addAll([
        if (form == _Form.eid && (!hanafi || r == 1))
          _Instruction(
            t('Extra takbeers', 'അധിക തക്ബീറുകൾ', 'التكبيرات الزائدة'),
            t(
              'Before recitation, say Allāhu akbar $extra extra times.',
              'ഓതുന്നതിന് മുമ്പ് $extra തക്ബീറുകൾ കൂടി ചൊല്ലുക.',
              'كبّر $extra تكبيرات زائدة قبل القراءة.',
            ),
            illustration: 0,
          ),
        if (plan != null) completionNote(plan, r),
        fatiha(unit, showHands: showHands),
        if (reading != ExtraSurah.none)
          _Instruction(
            t('Another surah', 'മറ്റൊരു സൂറത്ത്', 'سورة أخرى'),
            reading == ExtraSurah.missedSunnah
                ? t(
                    'If you missed the extra surah with the imam, it is recommended to recite one here, such as Al-Ikhlas.',
                    'ഇമാമിനൊപ്പം അധിക സൂറത്ത് ലഭിച്ചില്ലെങ്കിൽ ഇവിടെ ഇഖ്‌ലാസ് പോലുള്ള ഒരു സൂറത്ത് ഓതൽ സുന്നത്താണ്.',
                    'إن فاتتك السورة مع الإمام فيسن تداركها هنا بسورة مثل الإخلاص.',
                  )
                : t(
                    'Recite a short surah such as Al-Ikhlas.',
                    'ഇഖ്‌ലാസ് പോലുള്ള ഒരു ചെറിയ സൂറത്ത് ഓതുക.',
                    'اقرأ سورة قصيرة مثل الإخلاص.',
                  ),
            chapter: 112,
            illustration: showHands ? 1 : null,
          ),
        if (form == _Form.eid && hanafi && r == 2)
          _Instruction(
            t('Extra takbeers', 'അധിക തക്ബീറുകൾ', 'التكبيرات الزائدة'),
            t(
              'After recitation say three extra takbeers. Then say the takbeer for bowing.',
              'ഓത്തിന് ശേഷം മൂന്ന് അധിക തക്ബീറുകൾ ചൊല്ലുക. പിന്നെ റുകൂഇനുള്ള തക്ബീർ ചൊല്ലുക.',
              'بعد القراءة كبّر ثلاث تكبيرات زائدة ثم كبّر للركوع.',
            ),
            illustration: 0,
          ),
        if (plan == null
            ? fajr && r == 2 && maliki
            : plan.qunoot(r) == FajrDua.beforeBow)
          malikiQunoot,
        if (form == _Form.eclipse && !hanafi) ...[
          bow,
          _Instruction(
            t(
              'Rise for a second recitation',
              'വീണ്ടും ഓതാൻ എഴുന്നേൽക്കുക',
              'القيام للقراءة الثانية',
            ),
            t(
              'Rise praising Allah. Recite Al-Fatihah and more Quran again, shorter this time. Then bow a second time.',
              'അല്ലാഹുവിനെ സ്തുതിച്ച് നിവരുക. വീണ്ടും ഫാതിഹയും ഖുർആനിൽ കുറച്ചും ആദ്യത്തേതിലും ചുരുക്കി ഓതുക. വീണ്ടും റുകൂഅ് ചെയ്യുക.',
              'ارفع حامدًا واقرأ الفاتحة وما تيسر مرة أخرى بقراءة أقصر ثم اركع ثانية.',
            ),
            chapter: 1,
            illustration: showHands ? 1 : null,
          ),
        ],
        bow,
        _Instruction(
          t('Iʿtidal', 'ഇഅ്തിദാൽ', 'الاعتدال'),
          t(
            'Rise saying the first phrase. Stand upright and say the second. Allah hears those who praise Him. Our Lord, all praise is Yours.',
            'ആദ്യ വാചകം ചൊല്ലി ഉയരുക. നിവർന്ന് നിന്ന് രണ്ടാമത്തേത് ചൊല്ലുക. സ്തുതിക്കുന്നവനെ അല്ലാഹു കേൾക്കുന്നു. നാഥാ, സ്തുതി നിനക്കാണ്.',
            'قل الأولى عند الرفع من الركوع والثانية بعد أن تستوي قائمًا.',
          ),
          arabic: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ\nرَبَّنَا وَلَكَ الْحَمْدُ',
          reading: 'Samiʿa Allāhu liman ḥamidah. Rabbanā wa lakal-ḥamd.',
        ),
        if (plan == null
            ? qunootAfterBow && r == 2
            : plan.qunoot(r) == FajrDua.afterBow)
          fajrQunoot,
        prostrate(1),
        _Instruction(
          t('Between prostrations', 'രണ്ട് സുജൂദുകൾക്കിടയിൽ', 'بين السجدتين'),
          t(
            'Say Allāhu akbar and sit upright. Ask your Lord for forgiveness.',
            'തക്ബീർ ചൊല്ലി നിവർന്നിരിക്കുക. രക്ഷിതാവിനോട് മാപ്പ് ചോദിക്കുക.',
            'كبّر واجلس مطمئنًا واستغفر ربك.',
          ),
          illustration: 4,
          arabic: 'رَبِّ اغْفِرْ لِي',
          reading: 'Rabbighfir lī',
        ),
        prostrate(2),
        if (plan?.sitAfter(r) ?? (r == 2 || r == count))
          _Instruction(
            '$unit · ${t("Tashahhud", "തശഹ്ഹുദ്", "التشهد")}',
            t(
              'Say Allāhu akbar and sit. Rest your hands on your thighs. Recite the greetings and testimony of faith.',
              'തക്ബീർ ചൊല്ലി ഇരിക്കുക. കൈകൾ തുടകളിൽ വച്ച് തശഹ്ഹുദ് ചൊല്ലുക.',
              'كبّر واجلس وضع يديك على فخذيك واقرأ التشهد.',
            ),
            illustration: 4,
            arabic: 'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
            reading: 'At-taḥiyyātu lillāhi waṣ-ṣalawātu waṭ-ṭayyibāt. As-salāmu ʿalayka ayyuhan-nabiyyu wa raḥmatullāhi wa barakātuh. As-salāmu ʿalaynā wa ʿalā ʿibādillāhiṣ-ṣāliḥīn. Ashhadu an lā ilāha illallāh wa ashhadu anna Muḥammadan ʿabduhū wa rasūluh.',
          ),
        if (r == 2 && r < count && school == _School.shafii)
          _Instruction(
            t(
              'First sitting · Sunnah',
              'ആദ്യ ഇരുത്തം · സുന്നത്ത്',
              'الجلوس الأول · سنة',
            ),
            t(
              'Send blessings on the Prophet ﷺ before standing.',
              'നിൽക്കുന്നതിന് മുമ്പ് നബി ﷺ യുടെ മേൽ സ്വലാത്ത് ചൊല്ലുക.',
              'صلّ على النبي ﷺ قبل القيام.',
            ),
            arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
            reading: 'Allāhumma ṣalli ʿalā Muḥammad.',
          ),
        if (r < count)
          _Instruction(
            t('Stand again', 'വീണ്ടും നിൽക്കുക', 'القيام'),
            t(
              'Say Allāhu akbar as you stand for the next rakʿah.',
              'തക്ബീർ ചൊല്ലി അടുത്ത റക്അത്തിലേക്ക് എഴുന്നേൽക്കുക.',
              'كبّر وقم للركعة التالية.',
            ),
            illustration: showHands ? 1 : null,
          ),
      ]);
    }
    return [
      ...steps,
      blessings,
      beforeSalam,
      _Instruction(
        t('Salam', 'സലാം', 'التسليم'),
        maliki
            ? t(
                'When praying alone, give one Salam turning slightly to your right.',
                'ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ വലത്തോട്ട് ചെറുതായി തിരിഞ്ഞ് ഒരു സലാം പറയുക.',
                'للمنفرد تسليمة واحدة مع التيامن قليلاً.',
              )
            : t(
                'After your dua, turn your head right and then left, saying each time “Peace and Allah’s mercy be upon you.”',
                'ദുആയ്ക്ക് ശേഷം വലത്തേക്കും പിന്നെ ഇടത്തേക്കും മുഖം തിരിച്ച് സലാം പറയുക. നിങ്ങൾക്ക് സമാധാനവും അല്ലാഹുവിന്റെ കാരുണ്യവും ഉണ്ടാകട്ടെ.',
                'بعد الدعاء سلّم عن يمينك ثم عن يسارك.',
              ),
        illustration: 5,
        arabic: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
        reading: 'As-salāmu ʿalaykum wa raḥmatullāh',
      ),
      if (form == _Form.daily) afterSalam,
    ];
  }

  List<_Instruction> funeralSteps(_School school) {
    final maliki = school == _School.maliki;
    final hanafi = school == _School.hanafi;
    final supplication = _Instruction(
      t('Dua for the deceased', 'മയ്യിത്തിനുള്ള ദുആ', 'الدعاء للميت'),
      t(
        'Ask for mercy after each takbeer. Use the first line for a man, the second for a woman.',
        'ഓരോ തക്ബീറിന് ശേഷവും കരുണ തേടുക. പുരുഷന് ആദ്യ വരി, സ്ത്രീക്ക് രണ്ടാമത്തെ വരി.',
        'ادع بعد كل تكبيرة. الأولى لرجل والثانية لامرأة.',
      ),
      arabic: 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ\nاللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا',
      reading: 'Allāhummaghfir lahū warḥamh.\nAllāhummaghfir lahā warḥamhā.',
    );
    return [
      _Instruction(
        school != _School.general
            ? '${t("Janazah", "ജനാസ", "صلاة الجنازة")} · ${schoolName(school)}'
            : t(
                'Janazah · Shafi‘i example',
                'ജനാസ · ശാഫിഈ മാതൃക',
                'الجنازة · مثال شافعي',
              ),
        t(
          'For an adult. Prepare as for prayer. Stand facing the Qibla behind the imam and intend the funeral prayer. Follow four takbeers while standing, without bowing or prostrating. Other schools differ.',
          'മുതിർന്നവർക്കുള്ള മാതൃക. ശുദ്ധിയോടെ ഇമാമിന് പിന്നിൽ ഖിബ്‌ലയിലേക്ക് തിരിഞ്ഞ് ജനാസ നമസ്കാരം കരുതുക. നിന്നുകൊണ്ട് ഇമാമിനെ പിന്തുടർന്ന് നാല് തക്ബീറുകൾ ചൊല്ലുക. റുകൂഉം സുജൂദും ഇല്ല. മറ്റു മദ്ഹബുകളിൽ വ്യത്യാസമുണ്ട്.',
          'للبالغ. تطهر واستقبل القبلة خلف الإمام وانوِ صلاة الجنازة. تابع الإمام في أربع تكبيرات قائمًا بلا ركوع ولا سجود. وتختلف المذاهب.',
        ),
      ),
      _Instruction(
        t('First takbeer', 'ഒന്നാം തക്ബീർ', 'التكبيرة الأولى'),
        t(
          'Raise your hands and say the takbeer.',
          'കൈകൾ ഉയർത്തി തക്ബീർ ചൊല്ലുക.',
          'ارفع يديك وكبّر.',
        ),
        illustration: 0,
        arabic: 'اللَّهُ أَكْبَرُ',
        reading: 'Allāhu akbar',
      ),
      if (maliki)
        supplication
      else if (hanafi)
        _Instruction(
          t('Thana', 'സനാഅ്', 'الثناء'),
          t(
            'Praise Allah after the first takbeer.',
            'ആദ്യ തക്ബീറിന് ശേഷം അല്ലാഹുവിനെ സ്തുതിക്കുക.',
            'أثن على الله بعد التكبيرة الأولى.',
          ),
          arabic: openingDua.arabic,
          reading: openingDua.reading,
        )
      else
        fatiha('1'),
      _Instruction(
        t('Second takbeer', 'രണ്ടാം തക്ബീർ', 'التكبيرة الثانية'),
        maliki
            ? t(
                'Say Allāhu akbar and pray for the deceased again.',
                'തക്ബീർ ചൊല്ലി വീണ്ടും മയ്യിത്തിന് ദുആ ചെയ്യുക.',
                'كبّر وادع للميت مرة أخرى.',
              )
            : t(
                'Say Allāhu akbar, then recite Salawat.',
                'തക്ബീർ ചൊല്ലി സ്വലാത്ത് ചൊല്ലുക.',
                'كبّر ثم صلّ على النبي ﷺ.',
              ),
        illustration: hanafi || maliki ? null : 0,
      ),
      if (!maliki) blessings else supplication,
      _Instruction(
        t('Third takbeer', 'മൂന്നാം തക്ബീർ', 'التكبيرة الثالثة'),
        t(
          'Say Allāhu akbar. Ask Allah to forgive and have mercy on the deceased. Use the first line for a man or the second for a woman.',
          'തക്ബീർ ചൊല്ലി പാപമോചനവും കരുണയും ചോദിക്കുക. പുരുഷന് ആദ്യ വരി, സ്ത്രീക്ക് രണ്ടാമത്തെ വരി.',
          'كبّر وادعُ للميت بالمغفرة والرحمة. الأولى للرجل والثانية للمرأة.',
        ),
        illustration: 1,
        arabic: 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ\nاللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا',
        reading: 'Allāhummaghfir lahū warḥamh.\nAllāhummaghfir lahā warḥamhā.',
      ),
      _Instruction(
        t(
          'Fourth takbeer & Salam',
          'നാലാം തക്ബീറും സലാമും',
          'التكبيرة الرابعة والتسليم',
        ),
        maliki
            ? t(
                'Say Allāhu akbar, repeat the dua and give one Salam with the imam.',
                'തക്ബീർ ചൊല്ലി ദുആ ആവർത്തിച്ച് ഇമാമിനൊപ്പം ഒരു സലാം പറയുക.',
                'كبّر وكرر الدعاء ثم سلّم تسليمة واحدة مع الإمام.',
              )
            : t(
                'Say Allāhu akbar. Remain standing and follow the imam in Salam.',
                'തക്ബീർ ചൊല്ലുക. നിന്നുകൊണ്ട് ഇമാമിനെ പിന്തുടർന്ന് സലാം പറയുക.',
                'كبّر وابق قائمًا وتابع الإمام في التسليم.',
              ),
        arabic: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
        reading: 'As-salāmu ʿalaykum wa raḥmatullāh',
      ),
    ];
  }

  List<_Instruction> wuduSteps(_School school) {
    final note = switch (school) {
      _School.general => t(
        'Schools differ on the minimum area.',
        'തടവേണ്ട ഏറ്റവും കുറഞ്ഞ ഭാഗം മദ്ഹബുകൾക്കനുസരിച്ച് വ്യത്യാസപ്പെടും.',
        'يختلف الحد الأدنى بين المذاهب.',
      ),
      _School.shafii => t(
        'Wiping part of the head suffices.',
        'തലയുടെ ഒരു ഭാഗം തടവിയാൽ മതി.',
        'يكفي مسح بعض الرأس.',
      ),
      _School.hanafi => t(
        'Wipe at least a quarter of the head.',
        'തലയുടെ നാലിലൊന്നെങ്കിലും തടവണം.',
        'امسح ربع الرأس على الأقل.',
      ),
      _School.maliki || _School.hanbali => t(
        'Wipe the whole head.',
        'തല മുഴുവനും തടവണം.',
        'يجب مسح الرأس كله.',
      ),
    };
    return [
      _Instruction(
        t('Intention & hands', 'നിയ്യത്തും കൈകളും', 'النية والكفان'),
        t(
          'Use clean, purifying water. Remove barriers such as paint. Intend purification, say Bismillāh and wash both hands to the wrists three times. Rub as you wash and continue without long pauses.',
          'ശുദ്ധീകരിക്കാൻ പറ്റുന്ന വെള്ളം ഉപയോഗിക്കുക. പെയിന്റ് പോലുള്ള തടസ്സങ്ങൾ നീക്കുക. ശുദ്ധി കരുതി ബിസ്മില്ലാഹ് ചൊല്ലി ഇരു കൈപ്പത്തികളും മണിബന്ധം വരെ മൂന്നുതവണ കഴുകുക. തേച്ചുകഴുകുക. നീണ്ട ഇടവേള ഒഴിവാക്കുക.',
          'استعمل ماءً طهورًا وأزل ما يمنع وصوله. انوِ الطهارة وسمّ الله واغسل كفيك إلى الرسغين ثلاثًا. ادلك ووالِ بين الأعضاء.',
        ),
        illustration: 6,
      ),
      _Instruction(
        t('Mouth & nose', 'വായും മൂക്കും', 'المضمضة والاستنشاق'),
        t(
          'Rinse your mouth, gently draw water into your nose and blow it out. Repeat for three rounds.',
          'വായിൽ വെള്ളം കൊപ്പളിക്കുക. മൂക്കിൽ സാവധാനം വെള്ളം കയറ്റി ചീറ്റുക. മൂന്നുതവണ ചെയ്യുക.',
          'تمضمض واستنشق برفق ثم استنثر، ثلاث مرات.',
        ),
      ),
      _Instruction(
        t('Face', 'മുഖം', 'الوجه'),
        t(
          'Keep the intention as you begin washing your face. Wash from the usual hairline to the chin and from ear to ear, three times.',
          'മുഖം കഴുകിത്തുടങ്ങുമ്പോൾ നിയ്യത്ത് ഉണ്ടായിരിക്കണം. സാധാരണ മുടി മുളയ്ക്കുന്നിടം മുതൽ താടി വരെയും ചെവി മുതൽ ചെവി വരെയും മൂന്നുതവണ കഴുകുക.',
          'استحضر النية عند أول غسل الوجه. اغسل من منابت الشعر المعتادة إلى الذقن ومن الأذن إلى الأذن ثلاثًا.',
        ),
        illustration: 7,
      ),
      _Instruction(
        t('Hands & arms', 'കൈകൾ', 'اليدان والمرفقان'),
        t(
          'Wash from fingertips through the elbows, including between fingers. Wash the right three times, then the left three times.',
          'വിരലുകൾക്കിടയിലും വിരൽത്തുമ്പ് മുതൽ കൈമുട്ട് ഉൾപ്പെടെയും കഴുകുക. ആദ്യം വലതും പിന്നെ ഇടതും മൂന്നുതവണ വീതം.',
          'اغسل من أطراف الأصابع إلى المرفقين معهما وخلل الأصابع. ابدأ باليمنى ثم اليسرى ثلاثًا لكل منهما.',
        ),
        illustration: 8,
      ),
      _Instruction(
        t('Head & ears', 'തലയും ചെവികളും', 'الرأس والأذنان'),
        '${t("With wet hands wipe from the front to the back of your head and return. Wipe both ears.", "നനഞ്ഞ കൈകളാൽ തലയുടെ മുൻഭാഗം മുതൽ പിന്നിലേക്കും തിരിച്ചും തടവുക. ചെവികളും തടവുക.", "امسح بيدين مبللتين من مقدم الرأس إلى القفا ثم ارجع وامسح الأذنين.")}\n\n${schoolName(school)} · $note',
        illustration: 9,
      ),
      _Instruction(
        t('Feet', 'പാദങ്ങൾ', 'القدمان'),
        t(
          'Wash both feet including ankles, heels and between toes. Start with the right, three times each. One thorough wash of each washed part suffices. Three is a Sunnah practice.',
          'ഞെരിയാണികൾ, ഉപ്പൂറ്റികൾ, വിരലുകൾക്കിട എന്നിവ ഉൾപ്പെടെ വലതും പിന്നെ ഇടതും മൂന്നുതവണ വീതം കഴുകുക. കഴുകേണ്ട ഭാഗങ്ങൾ ഒരിക്കൽ പൂർണമായി കഴുകിയാൽ മതി. മൂന്ന് സുന്നത്താണ്.',
          'اغسل القدمين مع الكعبين والعقبين وبين الأصابع، اليمنى ثم اليسرى ثلاثًا. تكفي غسلة تامة لكل عضو مغسول والتثليث سنة.',
        ),
        illustration: 10,
      ),
    ];
  }

  List<_Instruction> ghuslSteps() => [
    _Instruction(
      t('When to bathe', 'എപ്പോൾ കുളിക്കണം', 'متى يجب الغسل'),
      t(
        'Ghusl is required after intercourse or emission of semen and when menstruation or postnatal bleeding ends. In privacy, intend purification as you begin washing.',
        'ലൈംഗികബന്ധം, മനിയ്യ് പുറപ്പെടൽ, ഹൈള് അല്ലെങ്കിൽ നിഫാസ് അവസാനിക്കൽ എന്നിവയ്ക്ക് ശേഷം കുളി നിർബന്ധമാണ്. സ്വകാര്യതയിൽ കുളി തുടങ്ങുമ്പോൾ ശുദ്ധി കരുതുക.',
        'يجب الغسل بعد الجماع أو خروج المني وعند انقطاع الحيض أو النفاس. استتر وانوِ رفع الحدث عند بدء الغسل.',
      ),
    ),
    _Instruction(
      t('Clean & perform Wudu', 'വൃത്തിയാക്കി വുദൂ ചെയ്യുക', 'التنظيف والوضوء'),
      t(
        'Say Bismillāh. Wash hands and private parts and remove impurities. Perform Wudu including rinsing the mouth and nose.',
        'ബിസ്മില്ലാഹ് ചൊല്ലുക. കൈകളും സ്വകാര്യഭാഗങ്ങളും കഴുകി നജസ് നീക്കുക. വായും മൂക്കും കഴുകി വുദൂ ചെയ്യുക.',
        'سمّ الله واغسل يديك وفرجك وأزل النجاسة ثم توضأ مع المضمضة والاستنشاق.',
      ),
      illustration: 6,
    ),
    _Instruction(
      t('Hair & scalp', 'മുടിയും ശിരസ്സും', 'الشعر وفروة الرأس'),
      t(
        'Work water through the hair to the roots. Pour water over the head three times, wetting all the hair.',
        'മുടിയുടെ വേരുകളിൽ വെള്ളമെത്തിക്കുക. തലയിൽ മൂന്നുതവണ വെള്ളമൊഴിച്ച് മുടി മുഴുവൻ നനയ്ക്കുക.',
        'خلل الشعر حتى يصل الماء إلى أصوله ثم صب الماء على الرأس ثلاثًا وبلل الشعر كله.',
      ),
      illustration: 9,
    ),
    _Instruction(
      t('Whole body', 'ശരീരം മുഴുവൻ', 'تعميم البدن'),
      t(
        'Let water flow over the entire body, right side then left. Rub the skin and continue without long pauses. Check folds, navel, behind ears and between toes. Wash feet if deferred.',
        'ആദ്യം വലതും പിന്നെ ഇടതും ഉൾപ്പെടെ ശരീരം മുഴുവൻ വെള്ളമൊഴിച്ച് ഇടവേളയില്ലാതെ തേച്ചുകഴുകുക. മടക്കുകൾ, പൊക്കിൾ, ചെവിക്കുപിന്നിൽ, കാൽവിരലുകൾക്കിട എന്നിവ ശ്രദ്ധിക്കുക. പാദങ്ങൾ മാറ്റിവച്ചെങ്കിൽ ഇപ്പോൾ കഴുകുക.',
        'عمّم البدن بالماء وابدأ باليمين ثم اليسار مع الدلك والموالاة. تعهد الثنيات والسرة وخلف الأذنين وبين الأصابع واغسل قدميك إن أخّرتهما.',
      ),
    ),
  ];

  List<_Instruction> drySteps(_School school) {
    final elbows = school == _School.hanafi || school == _School.shafii;
    return [
      _Instruction(
        t(
          'When water cannot be used',
          'വെള്ളം ഉപയോഗിക്കാൻ കഴിയാത്തപ്പോൾ',
          'عند تعذر استعمال الماء',
        ),
        t(
          'If water cannot be found after searching or its use would cause harm, tayammum can replace Wudu or Ghusl. For this example, wait for prayer time and use clean, dry earth with fine dust.',
          'തിരഞ്ഞിട്ടും വെള്ളം കിട്ടാതിരിക്കുകയോ ഉപയോഗം ദോഷകരമാകുകയോ ചെയ്താൽ വുദൂവിനോ കുളിക്കോ പകരം തയമ്മും ചെയ്യാം. ഈ മാതൃകയിൽ സമയം പ്രവേശിച്ച ശേഷം പൊടിയുള്ള ശുദ്ധമായ ഉണങ്ങിയ മണ്ണ് ഉപയോഗിക്കുക.',
          'عند فقد الماء بعد طلبه أو تضررك باستعماله يجوز التيمم بدل الوضوء أو الغسل. في هذا المثال انتظر دخول الوقت واستعمل ترابًا طاهرًا جافًا له غبار.',
        ),
      ),
      _Instruction(
        t('Intention & face', 'നിയ്യത്തും മുഖവും', 'النية والوجه'),
        t(
          'Say Bismillāh. Intend permission to perform the obligatory prayer as you touch the dust with both palms. Transfer the dust and wipe the entire face.',
          'ബിസ്മില്ലാഹ് ചൊല്ലുക. ഇരു കൈപ്പത്തികളും മണ്ണിൽ വയ്ക്കുമ്പോൾ ഫർള് നമസ്കാരം അനുവദനീയമാക്കാൻ കരുതുക. പൊടി എടുത്ത് മുഖം മുഴുവൻ തടവുക.',
          'سمّ الله وانوِ استباحة الفريضة عند وضع كفيك على التراب وانقل الغبار وامسح وجهك كله.',
        ),
        illustration: 11,
      ),
      _Instruction(
        schoolName(school),
        elbows
            ? t(
                'Touch fresh dust again. Wipe both hands and forearms up to and including the elbows, including between fingers.',
                'പുതിയ പൊടി വീണ്ടും എടുത്ത് വിരലുകൾക്കിടയിലും കൈമുട്ടുകൾ ഉൾപ്പെടെയും ഇരു കൈകളും തടവുക.',
                'خذ ترابًا جديدًا وامسح اليدين والذراعين مع المرفقين وخلل الأصابع.',
              )
            : school == _School.general
            ? t(
                'Wipe both hands including between the fingers. Select a school for guidance on wrists and elbows.',
                'വിരലുകൾക്കിടയുൾപ്പെടെ കൈകൾ തടവുക. മണിബന്ധം വരെയോ കൈമുട്ട് വരെയോ എന്നറിയാൻ മദ്ഹബ് തിരഞ്ഞെടുക്കുക.',
                'امسح اليدين وخلل الأصابع. اختر المذهب لتفاصيل الرسغين والمرفقين.',
              )
            : t(
                'Wipe both hands through the wrists, including between fingers. This is the minimum extent.',
                'വിരലുകൾക്കിടയുൾപ്പെടെ കൈകൾ കുറഞ്ഞത് മണിബന്ധം വരെ തടവുക.',
                'امسح اليدين إلى الرسغين على الأقل وخلل الأصابع.',
              ),
      ),
    ];
  }
}
