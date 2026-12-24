const languages = ['English', 'മലയാളം', 'العربية'];
const examples = <(bool, List<String>)>[
  (
    false,
    [
      'What are the five pillars of Islam?',
      'ഇസ്‌ലാമിന്റെ അഞ്ചു തൂണുകൾ ഏതൊക്കെയാണ്?',
      'ما أركان الإسلام الخمسة؟',
    ],
  ),
  (
    true,
    [
      'Why do Muslims fast?',
      'എന്തിനാണ് നോമ്പ് അനുഷ്ഠിക്കുന്നത്?',
      'لماذا نصوم؟',
    ],
  ),
  (
    false,
    [
      'Why do intentions matter in Islam?',
      'നിയ്യത്തിന് എന്തു പ്രാധാന്യമുണ്ട്?',
      'ما أهمية النية في الإسلام؟',
    ],
  ),
  (
    true,
    [
      'What does the Quran say about patience?',
      'ക്ഷമയെക്കുറിച്ച് ഖുർആൻ എന്താണ് പറയുന്നത്?',
      'ماذا يقول القرآن عن الصبر؟',
    ],
  ),
  (
    true,
    [
      'Does Allah hear my dua?',
      'അല്ലാഹു എന്റെ ദുആ കേൾക്കുമോ?',
      'هل يسمع الله دعائي؟',
    ],
  ),
  (
    true,
    [
      'Can someone be forced to accept Islam?',
      'മതത്തിൽ നിർബന്ധമുണ്ടോ?',
      'هل في الدين إكراه؟',
    ],
  ),
  (
    true,
    [
      'Can Allah forgive my sins?',
      'അല്ലാഹു എന്റെ പാപങ്ങൾ പൊറുക്കുമോ?',
      'هل يغفر الله ذنوبي؟',
    ],
  ),
  (true, ['What is tawhid?', 'എന്താണ് തൗഹീദ്?', 'ما هو التوحيد؟']),
  (
    true,
    [
      'How should I treat my parents?',
      'മാതാപിതാക്കളോട് എങ്ങനെ പെരുമാറണം?',
      'كيف أعامل والديّ؟',
    ],
  ),
  (
    true,
    [
      'What does Islam say about backbiting?',
      'പരദൂഷണത്തെക്കുറിച്ച് ഖുർആൻ എന്താണ് പറയുന്നത്?',
      'ماذا يقول القرآن عن الغيبة؟',
    ],
  ),
  (
    true,
    [
      'Why is salah important?',
      'നമസ്കാരത്തിന്റെ പ്രാധാന്യം എന്താണ്?',
      'ما أهمية الصلاة؟',
    ],
  ),
  (
    false,
    [
      'What should I wish for my brother in Islam?',
      'ഒരു മുസ്‌ലിം സഹോദരന് എന്ത് ആഗ്രഹിക്കണം?',
      'ماذا أحب لأخي المسلم؟',
    ],
  ),
  (
    false,
    [
      'How should Muslims treat their neighbors?',
      'അയൽക്കാരോട് എങ്ങനെ പെരുമാറണം?',
      'كيف أعامل جيراني؟',
    ],
  ),
  (
    false,
    [
      'What did the Prophet teach about anger?',
      'കോപത്തെക്കുറിച്ച് നബി എന്താണ് പഠിപ്പിച്ചത്?',
      'ماذا قال النبي عن الغضب؟',
    ],
  ),
  (
    false,
    [
      'What is the virtue of learning the Quran?',
      'ഖുർആൻ പഠിക്കുന്നതിന്റെ ശ്രേഷ്ഠത എന്താണ്?',
      'ما فضل تعلم القرآن؟',
    ],
  ),
  (
    false,
    [
      'What does the hadith say about doubtful matters?',
      'സംശയകരമായ കാര്യങ്ങളെക്കുറിച്ച് ഹദീസ് എന്താണ് പറയുന്നത്?',
      'ماذا يقول الحديث عن الشبهات؟',
    ],
  ),
  (
    false,
    [
      'Does a small act of charity matter?',
      'ചെറിയ ദാനത്തിനും വിലയുണ്ടോ?',
      'هل للصدقة القليلة قيمة؟',
    ],
  ),
];
String clean(String s) => s
    .trim()
    .toLowerCase()
    .replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => (m[0]!.codeUnitAt(0) - 0x660).toString(),
    )
    .replaceAll(RegExp('[ً-ٟـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll(RegExp('[؟?.,،!]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
