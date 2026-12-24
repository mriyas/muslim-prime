import 'package:flutter/material.dart';

typedef DuaEntry = (int, int, List<String>);
const duaGroups = <(IconData, List<String>, List<DuaEntry>)>[
  (
    Icons.auto_awesome_outlined,
    ['Everyday prayers', 'ദിനംപ്രതിയുള്ള പ്രാർത്ഥനകൾ', 'أدعية جامعة'],
    [
      (2, 201, ['Good in both worlds', 'ഇരുലോക നന്മ', 'خير الدنيا والآخرة']),
      (3, 8, ['Steadfastness', 'സ്ഥിരത', 'الثبات']),
      (14, 40, ['Establishing prayer', 'നമസ്കാരം നിലനിർത്താൻ', 'إقامة الصلاة']),
      (
        2,
        127,
        ['Acceptance of good deeds', 'കർമങ്ങൾ സ്വീകരിക്കാൻ', 'قبول العمل'],
      ),
    ],
  ),
  (
    Icons.wb_twilight,
    ['Morning & evening', 'പ്രഭാതവും സായാഹ്നവും', 'الصباح والمساء'],
    [
      (
        0,
        3008,
        ['At dawn and dusk', 'രാവിലെയും വൈകുന്നേരവും', 'ذكر الصباح والمساء'],
      ),
      (0, 6093, ['Protection from harm', 'സംരക്ഷണം', 'الحفظ من الضرر']),
      (0, 5503, ['Seeking forgiveness', 'പാപമോചനം', 'سيد الاستغفار']),
      (0, 5485, ['Well-being', 'സൗഖ്യം', 'العافية']),
      (0, 3006, ['Seeking refuge', 'അഭയം തേടൽ', 'الاستعاذة']),
    ],
  ),
  (
    Icons.bedtime_outlined,
    ['Sleep & waking', 'ഉറക്കവും ഉണർവും', 'النوم والاستيقاظ'],
    [
      (0, 6167, ['Before sleep', 'ഉറങ്ങുന്നതിന് മുമ്പ്', 'قبل النوم']),
      (
        0,
        6076,
        [
          'Bedtime remembrance',
          'ഉറക്കത്തിന് മുമ്പുള്ള ദിക്റുകൾ',
          'التسبيح عند النوم',
        ],
      ),
      (
        0,
        3731,
        [
          'Remembering Allah on waking',
          'ഉണരുമ്പോൾ അല്ലാഹുവിനെ ഓർക്കൽ',
          'ذكر الله عند الاستيقاظ',
        ],
      ),
    ],
  ),
  (
    Icons.restaurant_outlined,
    ['Meals & home', 'ഭക്ഷണവും വീടും', 'الطعام والمنزل'],
    [
      (
        0,
        3037,
        [
          'Entering home and eating',
          'വീട്ടിൽ പ്രവേശിക്കുമ്പോഴും ഭക്ഷണം കഴിക്കുമ്പോഴും',
          'دخول المنزل والطعام',
        ],
      ),
      (0, 58120, ['Before eating', 'ഭക്ഷണത്തിന് മുമ്പ്', 'قبل الطعام']),
      (
        0,
        5798,
        [
          'Praise after food or drink',
          'ഭക്ഷണത്തിനും പാനീയത്തിനും ശേഷം',
          'الحمد بعد الأكل والشرب',
        ],
      ),
    ],
  ),
  (
    Icons.water_drop_outlined,
    ['Washroom & wudu', 'ശുചിമുറിയും വുദൂവും', 'الخلاء والوضوء'],
    [
      (
        0,
        3150,
        [
          'Entering the washroom',
          'ശുചിമുറിയിൽ പ്രവേശിക്കുമ്പോൾ',
          'دخول الخلاء',
        ],
      ),
      (
        0,
        10046,
        [
          'Leaving the washroom',
          'ശുചിമുറിയിൽ നിന്ന് ഇറങ്ങുമ്പോൾ',
          'الخروج من الخلاء',
        ],
      ),
      (0, 8388, ['After ablution', 'വുദൂവിന് ശേഷം', 'بعد الوضوء']),
    ],
  ),
  (
    Icons.mosque_outlined,
    ['Adhan & mosque', 'ബാങ്കും പള്ളിയും', 'الأذان والمسجد'],
    [
      (0, 3013, ['Responding to the Adhan', 'ബാങ്കിന് മറുപടി', 'إجابة المؤذن']),
      (0, 10635, ['After the Adhan', 'ബാങ്കിന് ശേഷം', 'بعد الأذان']),
      (
        0,
        65092,
        [
          'Entering and leaving the mosque',
          'പള്ളിയിൽ കയറുമ്പോഴും ഇറങ്ങുമ്പോഴും',
          'دخول المسجد والخروج منه',
        ],
      ),
    ],
  ),
  (
    Icons.access_time_rounded,
    ['During & after prayer', 'നമസ്കാരത്തിലും ശേഷവും', 'في الصلاة وبعدها'],
    [
      (
        0,
        65101,
        ['Rising from bowing', 'റുകൂഇൽ നിന്ന് ഉയരുമ്പോൾ', 'الرفع من الركوع'],
      ),
      (0, 3566, ['In prostration', 'സുജൂദിൽ', 'في السجود']),
      (
        0,
        5377,
        [
          'Blessings on the Prophet ﷺ',
          'നബിക്ക് സ്വലാത്ത്',
          'الصلاة على النبي ﷺ',
        ],
      ),
      (
        0,
        3103,
        [
          'After the final tashahhud',
          'അവസാന തശഹ്ഹുദിന് ശേഷം',
          'بعد التشهد الأخير',
        ],
      ),
      (0, 3518, ['Help in worship', 'ആരാധനയിൽ സഹായം', 'العون على العبادة']),
      (
        0,
        6259,
        [
          'Remembrance after prayer',
          'നമസ്കാരശേഷമുള്ള ദിക്ർ',
          'الذكر بعد الصلاة',
        ],
      ),
    ],
  ),
  (
    Icons.explore_outlined,
    ['Travel & safe arrival', 'യാത്രയും സുരക്ഷയും', 'السفر والنزول'],
    [
      (43, 13, ['Riding a mount', 'വാഹനത്തിൽ കയറുമ്പോൾ', 'عند الركوب']),
      (
        43,
        14,
        ['Returning to our Lord', 'നാഥനിലേക്കുള്ള മടക്കം', 'الرجوع إلى ربنا'],
      ),
      (23, 29, ['A blessed landing', 'അനുഗൃഹീതമായ ഇറക്കം', 'النزول المبارك']),
      (
        0,
        5932,
        [
          'Stopping at a new place',
          'പുതിയ സ്ഥലത്ത് തങ്ങുമ്പോൾ',
          'النزول في مكان',
        ],
      ),
    ],
  ),
  (
    Icons.favorite_border,
    ['Health & healing', 'ആരോഗ്യവും ശിഫയും', 'الصحة والشفاء'],
    [
      (
        21,
        83,
        ['The prayer of Ayyub', 'അയ്യൂബ് നബിയുടെ പ്രാർത്ഥന', 'دعاء أيوب'],
      ),
      (0, 5542, ['For someone who is ill', 'രോഗിക്ക് വേണ്ടി', 'الدعاء للمريض']),
      (
        0,
        6270,
        ['Visiting the sick', 'രോഗിയെ സന്ദർശിക്കുമ്പോൾ', 'عيادة المريض'],
      ),
      (0, 6018, ['When feeling pain', 'വേദന അനുഭവപ്പെടുമ്പോൾ', 'عند الألم']),
    ],
  ),
  (
    Icons.family_restroom,
    ['Parents & children', 'മാതാപിതാക്കളും മക്കളും', 'الوالدان والأبناء'],
    [
      (17, 24, ['For parents', 'മാതാപിതാക്കൾക്ക്', 'للوالدين']),
      (
        25,
        74,
        ['Family and children', 'കുടുംബത്തിനും മക്കൾക്കും', 'للأزواج والذرية'],
      ),
      (3, 38, ['Good offspring', 'സൽസന്താനങ്ങൾ', 'الذرية الطيبة']),
      (
        14,
        41,
        [
          'Forgiveness for family and believers',
          'കുടുംബത്തിനും വിശ്വാസികൾക്കും പാപമോചനം',
          'المغفرة للوالدين والمؤمنين',
        ],
      ),
    ],
  ),
  (
    Icons.work_outline,
    ['Provision & livelihood', 'ഉപജീവനം', 'الرزق والمعيشة'],
    [
      (28, 24, ['In need of good', 'നന്മ തേടുമ്പോൾ', 'الافتقار إلى الخير']),
      (
        0,
        3596,
        [
          'Guidance and sufficiency',
          'സന്മാർഗവും സ്വയംപര്യാപ്തതയും',
          'الهدى والغنى',
        ],
      ),
    ],
  ),
  (
    Icons.school_outlined,
    ['Learning & speech', 'പഠനവും സംസാരവും', 'العلم والبيان'],
    [
      (20, 114, ['Increase in knowledge', 'അറിവ് വർധിക്കാൻ', 'زيادة العلم']),
      (20, 25, ['An open heart', 'ഹൃദയവിശാലത', 'شرح الصدر']),
      (20, 26, ['Ease in a task', 'കാര്യങ്ങൾ എളുപ്പമാകാൻ', 'تيسير الأمر']),
      (20, 27, ['Clarity of speech', 'സംസാരത്തിൽ വ്യക്തത', 'حل عقدة اللسان']),
      (20, 28, ['Being understood', 'സംസാരം മനസ്സിലാക്കാൻ', 'فهم القول']),
    ],
  ),
  (
    Icons.history,
    ['Repentance & forgiveness', 'തൗബയും പാപമോചനവും', 'التوبة والاستغفار'],
    [
      (
        7,
        23,
        ['Acknowledging wrongdoing', 'തെറ്റ് ഏറ്റുപറയൽ', 'الاعتراف بالذنب'],
      ),
      (28, 16, ['The prayer of Musa', 'മൂസാ നബിയുടെ പ്രാർത്ഥന', 'دعاء موسى']),
      (
        23,
        118,
        ['Forgiveness and mercy', 'പാപമോചനവും കാരുണ്യവും', 'المغفرة والرحمة'],
      ),
    ],
  ),
  (
    Icons.spa_outlined,
    ['Gratitude & praise', 'നന്ദിയും സ്തുതിയും', 'الشكر والحمد'],
    [
      (
        27,
        19,
        ['Gratitude for blessings', 'അനുഗ്രഹങ്ങൾക്ക് നന്ദി', 'شكر النعم'],
      ),
      (
        46,
        15,
        [
          'Gratitude and righteous deeds',
          'നന്ദിയും സൽകർമവും',
          'الشكر والعمل الصالح',
        ],
      ),
      (
        0,
        4201,
        ['Glorifying Allah', 'അല്ലാഹുവിനെ സ്തുതിക്കൽ', 'التسبيح والحمد'],
      ),
    ],
  ),
  (
    Icons.landscape_outlined,
    ['Patience & strength', 'ക്ഷമയും കരുത്തും', 'الصبر والثبات'],
    [
      (
        2,
        250,
        ['Patience and firm steps', 'ക്ഷമയും ഉറപ്പും', 'الصبر وثبات الأقدام'],
      ),
      (7, 126, ['Remaining steadfast', 'സ്ഥൈര്യം തേടൽ', 'الثبات على الإسلام']),
      (
        18,
        10,
        [
          'Mercy and a sound way forward',
          'കാരുണ്യവും വഴികാട്ടലും',
          'الرحمة والرشد',
        ],
      ),
    ],
  ),
  (
    Icons.cloud_outlined,
    ['Distress & loss', 'പ്രയാസവും നഷ്ടവും', 'الكرب والمصيبة'],
    [
      (0, 5141, ['In distress', 'ദുഃഖത്തിൽ', 'عند الكرب']),
      (
        21,
        87,
        ['The prayer of Yunus', 'യൂനുസ് നബിയുടെ പ്രാർത്ഥന', 'دعاء يونس'],
      ),
      (0, 65772, ['Facing a calamity', 'വിപത്ത് നേരിടുമ്പോൾ', 'عند المصيبة']),
    ],
  ),
  (
    Icons.light_mode_outlined,
    ['Faith & guidance', 'വിശ്വാസവും സന്മാർഗവും', 'الإيمان والهداية'],
    [
      (1, 6, ['The straight path', 'നേർമാർഗം', 'الصراط المستقيم']),
      (
        0,
        5915,
        [
          'Guidance and sound judgement',
          'സന്മാർഗവും ശരിയായ തീരുമാനവും',
          'الهدى والسداد',
        ],
      ),
      (0, 5878, ['Purity of the soul', 'മനസ്സിന്റെ ശുദ്ധി', 'تزكية النفس']),
    ],
  ),
  (
    Icons.air,
    ['Wind & rain', 'കാറ്റും മഴയും', 'الرياح والمطر'],
    [
      (0, 5976, ['When the wind blows', 'കാറ്റ് വീശുമ്പോൾ', 'عند الريح']),
      (
        0,
        3174,
        [
          'Asking for rain and relief',
          'മഴയ്ക്കും ആശ്വാസത്തിനും',
          'الاستسقاء والاستصحاء',
        ],
      ),
    ],
  ),
  (
    Icons.volunteer_activism_outlined,
    ['Giving & generosity', 'ദാനവും ഉദാരതയും', 'الصدقة والكرم'],
    [
      (
        0,
        3379,
        [
          'The angels’ prayer for those who give',
          'ദാനം ചെയ്യുന്നവർക്കായി മലക്കുകളുടെ പ്രാർത്ഥന',
          'دعاء الملائكة للمنفق',
        ],
      ),
    ],
  ),
  (
    Icons.shield_outlined,
    ['Protection & evil eye', 'സംരക്ഷണവും കണ്ണേറും', 'الحفظ والعين'],
    [
      (
        0,
        5650,
        [
          'Ruqyah for harm and envy',
          'ദോഷത്തിനും അസൂയയ്ക്കും റുഖ്\u200cയ',
          'الرقية من الأذى والحسد',
        ],
      ),
      (
        0,
        5488,
        ['Preserving blessings', 'അനുഗ്രഹങ്ങൾ നിലനിൽക്കാൻ', 'حفظ النعم'],
      ),
      (
        23,
        97,
        [
          'Refuge from evil whispers',
          'ദുർമന്ത്രണങ്ങളിൽ നിന്ന് അഭയം',
          'الاستعاذة من همزات الشياطين',
        ],
      ),
      (
        23,
        98,
        [
          'Refuge from their presence',
          'അവരുടെ സാന്നിധ്യത്തിൽ നിന്ന് അഭയം',
          'الاستعاذة من حضورهم',
        ],
      ),
    ],
  ),
];
