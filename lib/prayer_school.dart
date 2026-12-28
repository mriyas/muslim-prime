part of 'daily.dart';

extension _SchoolNotes on _AcademyState {
  String schoolReference(_School s) => switch (s) {
    _School.general => 'Bukhari 735, 739 · Abu Dawud 1425',
    _School.shafii => 'al-Nawawi, al-Majmuʿ',
    _School.hanafi => 'al-Shurunbulali, Nur al-Idah',
    _School.maliki => 'Ibn Abi Zayd, al-Risala',
    _School.hanbali => 'Ibn Qudamah, al-Mughni',
  };

  _Instruction posture(_School s) => _Instruction(
    '${t("Qiyam", "ഖിയാം", "القيام")} · ${schoolName(s)}',
    switch (s) {
      _School.general => t(
        'Stand calmly. One example is to rest your right hand over your left. Schools differ on hand position and when to raise the hands.',
        'ശാന്തമായി നിൽക്കുക. വലതുകൈ ഇടതിനു മുകളിൽ വയ്ക്കുന്നത് ഒരു മാതൃകയാണ്. കൈയുടെ സ്ഥാനത്തിലും ഉയർത്തുന്ന സമയത്തിലും വ്യത്യാസങ്ങളുണ്ട്.',
        'قف مطمئنًا. من الهيئات وضع اليمنى على اليسرى. يختلف موضع اليدين ووقت رفعهما بين المذاهب.',
      ),
      _School.shafii => t(
        'Rest your right hand over the left below your chest and above the navel. Raising both hands before bowing, on rising from it and when standing after the first tashahhud is Sunnah.',
        'നെഞ്ചിന് താഴെ പൊക്കിളിന് മുകളിൽ ഇടതുകൈയിൽ വലതുകൈ വയ്ക്കുക. റുകൂഇന് മുമ്പും നിവരുമ്പോഴും ആദ്യ തശഹ്ഹുദിന് ശേഷം എഴുന്നേൽക്കുമ്പോഴും കൈ ഉയർത്തൽ സുന്നത്താണ്.',
        'ضع اليمنى على اليسرى تحت الصدر وفوق السرة. يسن رفع اليدين عند الركوع والرفع منه والقيام من التشهد الأول.',
      ),
      _School.hanafi => t(
        'A common practice for men is to fold the right hand over the left below the navel and for women at the chest. In daily prayers raise the hands at the opening only. Say Āmīn quietly.',
        'പുരുഷന്മാർ പൊക്കിളിന് താഴെയും സ്ത്രീകൾ നെഞ്ചിലും ഇടതുകൈക്ക് മുകളിൽ വലതുകൈ വയ്ക്കുന്നതാണ് പതിവ്. അഞ്ചുനേരത്ത് തുടക്കത്തിൽ മാത്രം കൈ ഉയർത്തുക. ആമീൻ പതുക്കെ പറയുക.',
        'يضع الرجل يمينه على يساره تحت السرة والمرأة على صدرها. في الصلوات الخمس ارفع اليدين عند الإحرام فقط وأسرّ بآمين.',
      ),
      _School.maliki => t(
        'One common practice is to let the arms rest at the sides. Folding the hands is also transmitted. In this example raise the hands only at the opening.',
        'കൈകൾ ഇരുവശത്തും തൂക്കിയിടുന്നത് പ്രചാരത്തിലുള്ള രീതിയാണ്. കൈകെട്ടുന്ന രീതിയും ഉണ്ട്. ഈ മാതൃകയിൽ തുടക്കത്തിൽ മാത്രം കൈ ഉയർത്തുക.',
        'من الهيئات المشهورة إرسال اليدين، وروي القبض أيضًا. في هذا المثال ترفع اليدان عند الإحرام فقط.',
      ),
      _School.hanbali => t(
        'Place the right hand over the left. Below the navel is one reported position. Raise both hands before bowing and on rising from it.',
        'ഇടതുകൈക്ക് മുകളിൽ വലതുകൈ വയ്ക്കുക. പൊക്കിളിന് താഴെ വയ്ക്കുന്നത് ഒരു രീതിയാണ്. റുകൂഇന് മുമ്പും അതിൽ നിന്ന് ഉയരുമ്പോഴും കൈകൾ ഉയർത്തുക.',
        'ضع اليمنى على اليسرى ومن المواضع المروية تحت السرة. ارفع يديك عند الركوع والرفع منه.',
      ),
    },
  );

  _Instruction get openingDua => _Instruction(
    t(
      'Opening dua · Sunnah',
      'പ്രാരംഭ ദുആ · സുന്നത്ത്',
      'دعاء الاستفتاح · سنة',
    ),
    t(
      'Before Al-Fatihah, glorify Allah and praise Him. This is one opening formula.',
      'ഫാതിഹയ്ക്ക് മുമ്പ് അല്ലാഹുവിനെ സ്തുതിക്കുക. പ്രാരംഭ പ്രാർഥനയുടെ ഒരു രൂപമാണിത്.',
      'قبل الفاتحة سبّح الله واحمده. هذه إحدى صيغ الاستفتاح.',
    ),
    arabic: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
    reading: 'Subḥānaka Allāhumma wa biḥamdika, wa tabārakasmuka, wa taʿālā jadduka, wa lā ilāha ghayruk.',
  );
  _Instruction get beforeSalam => _Instruction(
    t(
      'Dua before Salam · Sunnah',
      'സലാമിന് മുമ്പുള്ള ദുആ · സുന്നത്ത്',
      'دعاء قبل السلام · سنة',
    ),
    t(
      'Ask for good in this world and the next, and protection from the Fire.',
      'ഇഹത്തിലും പരത്തിലും നന്മയും നരകശിക്ഷയിൽനിന്ന് രക്ഷയും തേടുക.',
      'اسأل الله خير الدنيا والآخرة والوقاية من عذاب النار.',
    ),
    arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    reading: 'Rabbanā ātinā fid-dunyā ḥasanatan wa fil-ākhirati ḥasanatan wa qinā ʿadhāban-nār.',
  );
  _Instruction get afterSalam => _Instruction(
    t('After Salam · Sunnah', 'സലാമിന് ശേഷം · സുന്നത്ത്', 'بعد السلام · سنة'),
    t(
      'Prayer is complete. Ask forgiveness three times, then say the second line once. Allah is the source of peace.',
      'നമസ്കാരം പൂർത്തിയായി. ആദ്യം മൂന്ന് തവണ പാപമോചനം തേടി രണ്ടാം വരി ഒരിക്കൽ ചൊല്ലുക. സമാധാനം അല്ലാഹുവിൽ നിന്നാണ്.',
      'انتهت الصلاة. استغفر ثلاثًا ثم قل الدعاء في السطر الثاني مرة واحدة.',
    ),
    arabic: 'أَسْتَغْفِرُ اللَّهَ\nاللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
    reading: 'Astaghfirullāh × 3\nAllāhumma antas-salāmu wa minkas-salām, tabārakta yā dhal-jalāli wal-ikrām.',
  );

  _Instruction get malikiQunoot => _Instruction(
    t(
      'Fajr Qunoot · Maliki',
      'സുബ്ഹിലെ ഖുനൂത്ത് · മാലികി',
      'قنوت الفجر · المالكي',
    ),
    t(
      'In the second rakʿah, quietly make dua after recitation before bowing. This is recommended. If forgotten, you may say it after rising from bowing. One short dua asks for good in both worlds.',
      'രണ്ടാം റക്അത്തിൽ ഓത്തിന് ശേഷം റുകൂഇന് മുമ്പ് പതുക്കെ ദുആ ചെയ്യുന്നത് അഭികാമ്യമാണ്. മറന്നാൽ റുകൂഇൽ നിന്ന് നിവർന്ന ശേഷം ചൊല്ലാം. ഇരുലോകത്തും നന്മ ചോദിക്കുന്ന ഒരു ചെറിയ ദുആ താഴെ.',
      'يندب القنوت سرًا بعد القراءة وقبل الركوع في الثانية. إن نسيته جاز بعد الرفع من الركوع. هذا مثال لدعاء قصير.',
    ),
    arabic: beforeSalam.arabic,
    reading: beforeSalam.reading,
  );
}
