part of 'daily.dart';

enum _Form { daily, pair, eid, eclipse }

extension _PrayerTypes on _AcademyState {
  String get prayerTypesTitle => t(
    'More prayers & Qunoot',
    'മറ്റു നമസ്കാരങ്ങളും ഖുനൂത്തും',
    'صلوات أخرى والقنوت',
  );

  _Instruction get fajrQunoot => _Instruction(
    t(
      'Fajr Qunoot · Shafi‘i',
      'സുബ്ഹിലെ ഖുനൂത്ത് · ശാഫിഈ',
      'قنوت الفجر · الشافعي',
    ),
    t(
      'Remain standing after the second Rukoo, before Sujood. Raise your palms in dua. This is a Sunnah in the Shafi‘i school. If missed, the prayer remains valid and Sujood Sahw is recommended before Salam.\n\nO Allah, guide me with those You guide, grant me well-being and take me into Your care. Bless Your gifts to me and protect me from harm in what You decree. You judge and none judges You. No one You support is disgraced and no one You oppose gains honor. Our Lord, You are blessed and exalted.',
      'രണ്ടാം റക്അത്തിൽ റുകൂഇൽ നിന്ന് നിവർന്ന ശേഷം സുജൂദിന് മുമ്പ് കൈപ്പത്തികൾ ഉയർത്തി ദുആ ചെയ്യുക. ശാഫിഈ മദ്ഹബിൽ ഇത് സുന്നത്താണ്. വിട്ടുപോയാലും നമസ്കാരം സാധുവാണ്. സലാമിന് മുമ്പ് സഹ്‌വിന്റെ സുജൂദ് സുന്നത്താണ്.\n\nഅല്ലാഹുവേ, നീ നേർവഴി നൽകിയവരോടൊപ്പം എന്നെയും നയിക്കേണമേ. സൗഖ്യവും സംരക്ഷണവും നൽകേണമേ. നീ തന്നതിൽ അനുഗ്രഹം ചൊരിയുകയും നിന്റെ വിധിയിലെ തിന്മയിൽ നിന്ന് കാക്കുകയും ചെയ്യേണമേ. നീ വിധിക്കുന്നു. നിന്റെ മേൽ ആരും വിധിക്കില്ല. നീ സംരക്ഷിക്കുന്നവൻ നിന്ദ്യനാകില്ല. നീ എതിർക്കുന്നവന് പ്രതാപമില്ല. നാഥാ, നീ അനുഗൃഹീതനും ഉന്നതനുമാണ്.',
      'بعد الاعتدال من ركوع الركعة الثانية وقبل السجود ارفع كفيك وادعُ. القنوت من سنن الأبعاض عند الشافعية، فإن تركته فصلاتك صحيحة ويسن سجود السهو قبل السلام.',
    ),
    illustration: 12,
    arabic: 'اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ، وَعَافِنِي فِيمَنْ عَافَيْتَ، وَتَوَلَّنِي فِيمَنْ تَوَلَّيْتَ، وَبَارِكْ لِي فِيمَا أَعْطَيْتَ، وَقِنِي شَرَّ مَا قَضَيْتَ، إِنَّكَ تَقْضِي وَلَا يُقْضَى عَلَيْكَ، وَإِنَّهُ لَا يَذِلُّ مَنْ وَالَيْتَ، وَلَا يَعِزُّ مَنْ عَادَيْتَ، تَبَارَكْتَ رَبَّنَا وَتَعَالَيْتَ',
    reading: 'Allāhumma ihdinī fīman hadayt, wa ʿāfinī fīman ʿāfayt, wa tawallanī fīman tawallayt, wa bārik lī fīmā aʿṭayt, wa qinī sharra mā qaḍayt. Innaka taqḍī wa lā yuqḍā ʿalayk. Wa innahū lā yadhillu man wālayt, wa lā yaʿizzu man ʿādayt. Tabārakta rabbanā wa taʿālayt.',
  );

  void openPrayerTypes(_School school) {
    Widget group(String name) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: heading(name),
    );
    Widget entry(String name, String body, String source, {_Form? form}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: home.panel(
            ExpansionTile(
              key: PageStorageKey(name),
              title: Text(name, style: titleStyle),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                text(body),
                gap,
                Text(
                  source,
                  style: const TextStyle(color: muted),
                  textDirection: TextDirection.ltr,
                ),
                if (form != null)
                  TextButton.icon(
                    icon: const Icon(Icons.view_carousel_outlined),
                    label: Text(
                      t(
                        'Walk through two rakʿahs',
                        'രണ്ട് റക്അത്ത് പഠിക്കുക',
                        'تعلّم ركعتين',
                      ),
                    ),
                    onPressed: () => openGuide(
                      name,
                      prayerSteps(2, form: form, school: school),
                      '$source · ${schoolReference(school)}',
                    ),
                  ),
              ],
            ),
          ),
        );
    Widget pair(String name, String body, String source) =>
        entry(name, body, source, form: _Form.pair);
    home.page(
      prayerTypesTitle,
      (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          studyLink(
            Icons.front_hand_outlined,
            t(
              'Qunoot · Fajr & Witr',
              'ഖുനൂത്ത് · സുബ്ഹും വിത്റും',
              'القنوت · الفجر والوتر',
            ),
            () => openGuide(
              t('Qunoot', 'ഖുനൂത്ത്', 'القنوت'),
              [
                if (school == _School.maliki)
                  malikiQunoot
                else if (school == _School.hanafi || school == _School.hanbali)
                  _Instruction(
                    '${schoolName(school)} · ${prayerNames[lang][0]}',
                    t(
                      'This school omits routine Qunoot in Fajr. Continue from standing after Rukoo to Sujood. See the next step for Witr.',
                      'ഈ മദ്ഹബിൽ പതിവായി സുബ്ഹിൽ ഖുനൂത്ത് ഇല്ല. റുകൂഇൽ നിന്ന് നിവർന്ന് സുജൂദിലേക്ക് പോകുക. വിത്റിന് അടുത്ത ഘട്ടം കാണുക.',
                      'لا يقنت في الفجر عادةً في هذا المذهب. بعد الاعتدال انتقل إلى السجود. انظر الخطوة التالية للوتر.',
                    ),
                  )
                else
                  fajrQunoot,
                if (school == _School.general) malikiQunoot,
                _Instruction(
                  t('Witr Qunoot', 'വിത്റിലെ ഖുനൂത്ത്', 'قنوت الوتر'),
                  t(
                    'In the Shafi‘i school, recite it after rising from the final bow in the second half of Ramadan. In the Hanafi school, Qunoot is wajib throughout the year in the third rakʿah after recitation and an extra takbeer, before bowing. Hanbalis recommend it after the final bow year round. The usual Maliki practice omits it in Witr.',
                    'ശാഫിഈ മദ്ഹബിൽ റമദാനിന്റെ രണ്ടാം പകുതിയിൽ അവസാന റക്അത്തിലെ റുകൂഇന് ശേഷം ഖുനൂത്ത് സുന്നത്താണ്. ഹനഫി മദ്ഹബിൽ വർഷം മുഴുവനും മൂന്നാം റക്അത്തിൽ ഓത്തിന് ശേഷം അധിക തക്ബീർ ചൊല്ലി റുകൂഇന് മുമ്പ് ഖുനൂത്ത് വാജിബാണ്. ഹൻബലിയിൽ വർഷം മുഴുവനും അവസാന റുകൂഇന് ശേഷം സുന്നത്താണ്. മാലികിയിൽ സാധാരണ വിത്റിൽ ഖുനൂത്തില്ല.',
                    'عند الشافعية يسن بعد الاعتدال في الركعة الأخيرة في النصف الثاني من رمضان. وعند الحنفية يجب طوال السنة في الثالثة بعد القراءة وتكبيرة زائدة قبل الركوع.',
                  ),
                  arabic: school == _School.maliki ? null : fajrQunoot.arabic,
                  reading: school == _School.maliki ? null : fajrQunoot.reading,
                ),
                _Instruction(
                  t('Qunoot al-Nazilah', 'ഖുനൂത്തുന്നാസില', 'قنوت النوازل'),
                  t(
                    'In a calamity the imam may supplicate for relief in the last rakʿah after bowing. Follow the imam and say Āmīn to the petitions. Practice varies by school.',
                    'വിപത്തിൽ അവസാന റക്അത്തിലെ റുകൂഇന് ശേഷം ഇമാം ആശ്വാസത്തിനായി ദുആ ചെയ്താൽ പിന്തുടർന്ന് ആമീൻ പറയുക. മദ്ഹബുകളിൽ വ്യത്യാസമുണ്ട്.',
                    'عند النازلة قد يدعو الإمام برفع البلاء بعد الركوع في الركعة الأخيرة. تابعه وأمّن على الدعاء. تختلف التفاصيل بين المذاهب.',
                  ),
                ),
              ],
              'Abu Dawud 1425, 1443 · Tirmidhi 464 · SeekersGuidance, What Is the Qunut and How to Perform It?',
            ),
          ),
          gap,
          prayerHelpLink(school),
          group(t('In congregation', 'ജമാഅത്തായി', 'صلاة الجماعة')),
          entry(
            t('Jamaʿah', 'ജമാഅത്ത്', 'الجماعة'),
            t(
              'Form straight rows. Intend to follow the imam. Begin after his opening takbeer and follow his movements without preceding him. If late, join his current posture after the standing takbeer and complete missed units after his Salam.',
              'സ്വഫ് നേരെയാക്കുക. ഇമാമിനെ പിന്തുടരാൻ കരുതുക. ഇമാമിന്റെ തക്ബീറിന് ശേഷം തുടങ്ങി ഇമാമിനെ മറികടക്കാതെ പിന്തുടരുക. വൈകിയാൽ നിന്ന് തക്ബീർ ചൊല്ലി ഇമാമുള്ള നിലയിൽ ചേരുക. സലാമിന് ശേഷം വിട്ടവ പൂർത്തിയാക്കുക.',
              'سوّوا الصفوف وانوِ الاقتداء وكبّر بعد الإمام وتابعه ولا تسبقه. إن تأخرت فكبّر قائمًا ثم اتبعه على حاله وأتم ما فات بعد سلامه.',
            ),
            'Bukhari 636, 722',
          ),
          entry(
            t('Jumuʿah', 'ജുമുഅ', 'الجمعة'),
            t(
              'On Friday at Dhuhr time, listen quietly to the two khutbahs and pray two rakʿahs with the imam in place of Dhuhr. If you miss Jumuʿah entirely, pray Dhuhr.',
              'വെള്ളിയാഴ്ച ളുഹർ സമയത്ത് രണ്ട് ഖുതുബകളും ശ്രദ്ധിച്ചുകേട്ട് ഇമാമിനൊപ്പം ളുഹറിന് പകരം രണ്ട് റക്അത്ത് നമസ്കരിക്കുക. ജുമുഅ മുഴുവനായി നഷ്ടപ്പെട്ടാൽ ളുഹർ നമസ്കരിക്കുക.',
              'يوم الجمعة وقت الظهر أنصت للخطبتين ثم صلّ ركعتين مع الإمام بدل الظهر. إن فاتتك الجمعة كلها فصلّ الظهر.',
            ),
            'Quran 62:9 · Bukhari 928, 934 · Nasa’i 1420',
          ),
          group(
            t('Sunnah & voluntary', 'സുന്നത്ത് നമസ്കാരങ്ങൾ', 'السنن والنوافل'),
          ),
          pair(
            t('Rawatib', 'റവാതിബ്', 'الرواتب'),
            t(
              'One twelve-rakʿah schedule in pairs is two before Fajr, four before Dhuhr, two after Dhuhr, two after Maghrib and two after Isha.',
              'ഈരണ്ടായി പന്ത്രണ്ട് റക്അത്ത്. സുബ്ഹിന് മുമ്പ് രണ്ട്, ളുഹറിന് മുമ്പ് നാല്, ശേഷം രണ്ട്, മഗ്‌രിബിനും ഇശാഇനും ശേഷം രണ്ട് വീതം.',
              'اثنتا عشرة ركعة مثنى مثنى. ركعتان قبل الفجر وأربع قبل الظهر وركعتان بعدها وركعتان بعد المغرب وركعتان بعد العشاء.',
            ),
            'Tirmidhi 415',
          ),
          entry(
            t('Witr', 'വിത്റ്', 'الوتر'),
            school == _School.hanafi
                ? t(
                    'Pray three rakʿahs after Isha before dawn, with one final Salam sequence. Sit for tashahhud after two. Recite Fatihah and a surah in all three. In the third, raise the hands for an extra takbeer after recitation, fold them and recite Qunoot before bowing.',
                    'ഇശാഇന് ശേഷം ഫജ്റിന് മുമ്പ് മൂന്ന് റക്അത്ത്. രണ്ടിന് ശേഷം തശഹ്ഹുദിന് ഇരിക്കുക. മൂന്നിലും ഫാതിഹയും സൂറത്തും ഓതുക. മൂന്നാമത്തേതിൽ ഓത്തിന് ശേഷം കൈ ഉയർത്തി തക്ബീർ ചൊല്ലി കൈകെട്ടി റുകൂഇന് മുമ്പ് ഖുനൂത്ത് ചൊല്ലുക. അവസാനം സലാം.',
                    'صلّ ثلاث ركعات بعد العشاء وقبل الفجر بسلام في آخرها وتشهد بعد ركعتين. اقرأ الفاتحة وسورة في كل ركعة. في الثالثة بعد القراءة ارفع يديك وكبّر ثم اقبض واقنت قبل الركوع.',
                  )
                : t(
                    'After Isha and before dawn, end the night with an odd number. One example is two rakʿahs and Salam, then one with Fatihah, a surah, bowing, two prostrations, final sitting and Salam. See Qunoot above.',
                    'ഇശാഇന് ശേഷം ഫജ്റിന് മുമ്പ് ഒറ്റ സംഖ്യയിൽ അവസാനിപ്പിക്കുക. ഉദാഹരണമായി രണ്ട് റക്അത്ത് കഴിഞ്ഞ് സലാം, പിന്നെ ഫാതിഹയും സൂറത്തും റുകൂഉം രണ്ട് സുജൂദും അവസാന ഇരുത്തവും സലാമുമായി ഒന്ന്. ഖുനൂത്ത് മുകളിൽ കാണാം.',
                    'بعد العشاء وقبل الفجر اختم بوتر. مثال ذلك ركعتان بتسليم ثم واحدة بالفاتحة وسورة وركوع وسجدتين وجلوس أخير وتسليم. راجع القنوت أعلاه.',
                  ),
            'Bukhari 990, 998 · Tirmidhi 464',
          ),
          pair(
            t('Tahajjud', 'തഹജ്ജുദ്', 'التهجد'),
            t(
              'Wake after sleep and pray in pairs before Fajr. The last third of the night is a special time for dua. If you already prayed Witr, do not repeat it.',
              'ഉറക്കമുണർന്ന് ഫജ്റിന് മുമ്പ് ഈരണ്ടായി നമസ്കരിക്കുക. അവസാന മൂന്നിലൊന്ന് ദുആയ്ക്ക് ശ്രേഷ്ഠമാണ്. വിത്റ് നേരത്തെ ചെയ്തെങ്കിൽ ആവർത്തിക്കരുത്.',
              'صلّ بعد النوم مثنى مثنى قبل الفجر واغتنم الثلث الأخير للدعاء. من أوتر فلا يعيد الوتر.',
            ),
            'Bukhari 990, 1145 · Abu Dawud 1439',
          ),
          pair(
            t('Taraweeh', 'തറാവീഹ്', 'التراويح'),
            t(
              'On Ramadan nights after Isha, pray in pairs with Salam after each pair. Follow the imam through the congregation’s chosen number, then pray Witr.',
              'റമദാനിൽ ഇശാഇന് ശേഷം ഈരണ്ടായി സലാം വീട്ടി ഇമാമിനെ പിന്തുടരുക. അവസാനം വിത്റ് നമസ്കരിക്കുക.',
              'في ليالي رمضان بعد العشاء صلّ مثنى مثنى وسلّم بعد كل ركعتين وتابع الإمام حتى ينتهي ثم أوتر.',
            ),
            'Bukhari 37, 2010 · Tirmidhi 806',
          ),
          pair(
            t(
              'Duha · Ishraq · Awwabin',
              'ളുഹാ · ഇശ്റാഖ് · അവ്വാബീൻ',
              'الضحى والإشراق والأوابين',
            ),
            t(
              'Pray two or more in pairs after the sun has risen well above the horizon and before its zenith. Early Duha is often called Ishraq. Awwabin in Muslim 748 refers to later Duha when the ground grows hot. Some communities also use the name for voluntary prayer after Maghrib.',
              'സൂര്യൻ ഉയർന്ന ശേഷം മധ്യാഹ്നത്തിന് മുമ്പ് ഈരണ്ടായി നമസ്കരിക്കുക. ആദ്യസമയത്തെ ളുഹാ ഇശ്റാഖ് എന്നും അറിയപ്പെടുന്നു. മുസ്‌ലിം 748 ൽ അവ്വാബീൻ വെയിൽ ചൂടാകുമ്പോഴുള്ള ളുഹായാണ്. ചിലർ മഗ്‌രിബിനു ശേഷമുള്ള സുന്നത്തിനും ഈ പേര് ഉപയോഗിക്കുന്നു.',
              'صلّ ركعتين أو أكثر مثنى مثنى بعد ارتفاع الشمس وقبل الاستواء. تسمى أول الضحى بالإشراق وصلاة الأوابين في مسلم عند اشتداد الحر. ويطلقها بعض الناس أيضًا على نفل بعد المغرب.',
            ),
            'Muslim 720, 748a, 831',
          ),
          pair(
            t('Tahiyyatul Masjid', 'തഹിയ്യത്തുൽ മസ്ജിദ്', 'تحية المسجد'),
            t(
              'On entering a mosque, pray two before sitting. If the obligatory prayer has begun, join it directly.',
              'പള്ളിയിൽ കയറിയാൽ ഇരിക്കും മുമ്പ് രണ്ട് റക്അത്ത് നമസ്കരിക്കുക. ഫർള് തുടങ്ങിയെങ്കിൽ അതിൽ ചേരുക.',
              'عند دخول المسجد صلّ ركعتين قبل الجلوس. إذا أقيمت المكتوبة فالتحق بها.',
            ),
            'Bukhari 444 · Muslim 710',
          ),
          pair(
            t('After Wudu', 'വുദൂവിന് ശേഷം', 'سنة الوضوء'),
            t(
              'After completing Wudu, pray two attentive rakʿahs, focusing on the prayer.',
              'വുദൂ കഴിഞ്ഞ് മനസ്സാന്നിധ്യത്തോടെ രണ്ട് റക്അത്ത് നമസ്കരിക്കുക.',
              'بعد إتمام الوضوء صلّ ركعتين مقبلًا عليهما بقلبك.',
            ),
            'Bukhari 159',
          ),
          pair(
            t('Istikhara', 'ഇസ്തിഖാറ', 'الاستخارة'),
            t(
              'For a permissible choice, pray two voluntary units. Then name the matter in your dua and ask Allah to ease it if good for your faith and life or turn it away if harmful.',
              'അനുവദനീയ കാര്യത്തിൽ തീരുമാനമെടുക്കാൻ രണ്ട് റക്അത്ത് സുന്നത്ത് നമസ്കരിക്കുക. കാര്യം പറഞ്ഞ് മതത്തിനും ജീവിതത്തിനും നല്ലതെങ്കിൽ എളുപ്പമാക്കാനും ദോഷമെങ്കിൽ അകറ്റാനും പ്രാർഥിക്കുക.',
              'عند الاختيار في أمر مباح صلّ ركعتين من غير الفريضة ثم سمّ حاجتك واسأل الله تيسيرها إن كانت خيرًا لدينك ومعاشك وصرفها إن كانت شرًا.',
            ),
            'Bukhari 1166',
          ),
          pair(
            t('Tawbah', 'തൗബ', 'التوبة'),
            t(
              'Leave the sin, regret it, resolve to avoid it and restore others’ rights. Make Wudu, pray two and ask forgiveness.',
              'പാപം ഉപേക്ഷിച്ച് ഖേദിക്കുക. ആവർത്തിക്കില്ലെന്ന് തീരുമാനിച്ച് മറ്റുള്ളവരുടെ അവകാശങ്ങൾ തിരികെ നൽകുക. വുദൂ ചെയ്ത് രണ്ട് റക്അത്ത് നമസ്കരിച്ച് മാപ്പ് ചോദിക്കുക.',
              'أقلع عن الذنب واندم واعزم على عدم العودة ورد الحقوق. توضأ وصلّ ركعتين واستغفر الله.',
            ),
            'Quran 3:135 · Abu Dawud 1521',
          ),
          pair(
            t('Hajat', 'ഹാജത്ത്', 'الحاجة'),
            t(
              'For a need, you may pray two voluntary units and ask Allah for help. The report prescribing a particular formula is weak.',
              'ആവശ്യത്തിനായി രണ്ട് റക്അത്ത് സുന്നത്ത് നമസ്കരിച്ച് സഹായം തേടാം. പ്രത്യേക രീതിയെക്കുറിച്ചുള്ള റിപ്പോർട്ട് ദുർബലമാണ്.',
              'يمكنك صلاة ركعتين نافلة وسؤال الله حاجتك. الحديث في الصيغة المخصوصة ضعيف.',
            ),
            'Tirmidhi 479',
          ),
          entry(
            t('Salat al-Tasbeeh', 'തസ്ബീഹ് നമസ്കാരം', 'صلاة التسابيح'),
            t(
              'Scholars dispute this report. It describes four units. In each say Subḥānallāh, alḥamdulillāh, lā ilāha illallāh, Allāhu akbar 15 times after recitation and 10 each in bowing, standing again, first prostration, sitting, second prostration and sitting again. Total 75 per unit.',
              'അഭിപ്രായഭേദമുള്ള റിപ്പോർട്ട്. നാല് റക്അത്ത്. ഓരോന്നിലും സുബ്ഹാനല്ലാഹ്, അൽഹംദുലില്ലാഹ്, ലാ ഇലാഹ ഇല്ലല്ലാഹ്, അല്ലാഹു അക്ബർ എന്ന് ഓത്തിന് ശേഷം 15 തവണ. റുകൂഅ്, ഇഅ്തിദാൽ, ആദ്യ സുജൂദ്, ഇരുത്തം, രണ്ടാം സുജൂദ്, തുടർന്നുള്ള ഇരുത്തം എന്നിവയിൽ 10 വീതം. ആകെ 75.',
              'حديثها مختلف فيه. أربع ركعات في كل منها سبحان الله والحمد لله ولا إله إلا الله والله أكبر ١٥ مرة بعد القراءة و١٠ في كل من الركوع والاعتدال والسجدة الأولى والجلوس والثانية والجلوس بعدها، فالمجموع ٧٥.',
            ),
            'Abu Dawud 1297',
          ),
          group(
            t('Special occasions', 'പ്രത്യേക സന്ദർഭങ്ങൾ', 'صلوات المناسبات'),
          ),
          entry(
            t(
              'Eid al-Fitr & Eid al-Adha',
              'ഈദുൽ ഫിത്വറും ഈദുൽ അദ്ഹയും',
              'عيد الفطر وعيد الأضحى',
            ),
            t(
              'On either Eid morning after the sun rises well above the horizon and before noon, pray two and then listen to the khutbah. The Shafi‘i example adds seven takbeers in the first unit and five in the second before recitation. Follow your imam.',
              'രണ്ട് പെരുന്നാളിലും സൂര്യൻ ഉയർന്ന ശേഷം മധ്യാഹ്നത്തിന് മുമ്പ് രണ്ട് റക്അത്ത് നമസ്കരിച്ച് ഖുതുബ കേൾക്കുക. ശാഫിഈ രീതിയിൽ ഓത്തിന് മുമ്പ് ആദ്യ റക്അത്തിൽ ഏഴും രണ്ടാമത്തേതിൽ അഞ്ചും അധിക തക്ബീറുകൾ. ഇമാമിനെ പിന്തുടരുക.',
              'في صباح العيدين بعد ارتفاع الشمس وقبل الزوال صلّ ركعتين ثم استمع للخطبة. عند الشافعية سبع تكبيرات زائدة في الأولى وخمس في الثانية قبل القراءة. اتبع إمامك.',
            ),
            'Bukhari 963 · Abu Dawud 1151 · al-Nawawi, al-Majmuʿ',
            form: _Form.eid,
          ),
          entry(
            t(
              'Kusuf & Khusuf · Eclipses',
              'സൂര്യഗ്രഹണവും ചന്ദ്രഗ്രഹണവും',
              'كسوف الشمس وخسوف القمر',
            ),
            school == _School.hanafi
                ? t(
                    'For a solar eclipse pray two units with one bow each, lengthen the recitation and make dua. For a lunar eclipse pray individually.',
                    'സൂര്യഗ്രഹണത്തിന് ഓരോ റുകൂഉമായി രണ്ട് റക്അത്ത്. ഓത്ത് ദീർഘിപ്പിച്ച് ദുആ ചെയ്യുക. ചന്ദ്രഗ്രഹണത്തിന് ഒറ്റയ്ക്ക് നമസ്കരിക്കുക.',
                    'لكسوف الشمس صلّ ركعتين بركوع واحد في كل ركعة وأطل القراءة وادع. ولخسوف القمر صلّ منفردًا.',
                  )
                : t(
                    'During a solar or lunar eclipse pray two units. In each, stand and recite, bow, stand and recite again, bow again, rise and prostrate twice. Lengthen recitation and make dua until the eclipse passes.',
                    'സൂര്യഗ്രഹണമോ ചന്ദ്രഗ്രഹണമോ നടക്കുമ്പോൾ രണ്ട് റക്അത്ത്. ഓരോന്നിലും നിന്ന് ഓതുക, റുകൂഅ് ചെയ്യുക, വീണ്ടും നിന്ന് ഓതി റുകൂഅ് ചെയ്യുക, നിവർന്ന് രണ്ട് സുജൂദ് ചെയ്യുക. ഓത്ത് ദീർഘിപ്പിച്ച് ഗ്രഹണം തീരുംവരെ പ്രാർഥിക്കുക.',
                    'عند كسوف الشمس أو خسوف القمر صلّ ركعتين في كل ركعة قيام وقراءة ثم ركوع ثم قيام وقراءة وركوع آخر فاعتدال وسجدتان. أطِل القراءة وادعُ حتى الانجلاء.',
                  ),
            'Bukhari 1046 · Muslim 901',
            form: _Form.eclipse,
          ),
          entry(
            t('Istisqa · Rain', 'മഴയ്ക്കുള്ള നമസ്കാരം', 'الاستسقاء'),
            t(
              'During drought gather humbly, seek forgiveness and ask for rain. One Shafi‘i form follows the two units of Eid with extra takbeers. Join the imam in dua.',
              'വരൾച്ചയിൽ വിനയത്തോടെ ഒത്തുചേർന്ന് പാപമോചനവും മഴയും തേടുക. ശാഫിഈ മാതൃകയിൽ പെരുന്നാൾ പോലെ അധിക തക്ബീറുകളോടെ രണ്ട് റക്അത്ത്. ഇമാമിനൊപ്പം പ്രാർഥിക്കുക.',
              'عند الجفاف اخرجوا متواضعين واستغفروا واسألوا الله الغيث. عند الشافعية ركعتان كالعيد بتكبيرات زائدة. شارك الإمام في الدعاء.',
            ),
            'Bukhari 1024 · Tirmidhi 558',
            form: _Form.eid,
          ),
          group(
            t('Special circumstances', 'പ്രത്യേക സാഹചര്യങ്ങൾ', 'أحوال خاصة'),
          ),
          entry(
            t(
              'Travel · Qasr & Jamʿ',
              'യാത്ര · ഖസ്‌റും ജംഉം',
              'السفر · القصر والجمع',
            ),
            t(
              'On qualifying journeys, shorten Dhuhr, Asr and Isha to two. Fajr and Maghrib stay unchanged. Where combining is permitted, pray Dhuhr with Asr or Maghrib with Isha in either time, each with its own Salam. Check distance, duration and intention with your teacher.',
              'നിബന്ധനകൾ ഒത്ത യാത്രയിൽ ളുഹർ, അസർ, ഇശാഅ് രണ്ടായി ചുരുക്കാം. സുബ്ഹും മഗ്‌രിബും മാറില്ല. ജംഅ് അനുവദനീയമെങ്കിൽ ളുഹറും അസറും അല്ലെങ്കിൽ മഗ്‌രിബും ഇശാഉം രണ്ടിലൊരു സമയത്ത് പ്രത്യേകം സലാമോടെ നമസ്കരിക്കാം. ദൂരം, താമസം, നിയ്യത്ത് എന്നിവ ചോദിച്ചറിയുക.',
              'في السفر المستوفي للشروط تقصر الظهر والعصر والعشاء إلى ركعتين ولا تقصر الفجر والمغرب. عند جواز الجمع صلّ الظهر مع العصر أو المغرب مع العشاء في وقت إحداهما بتسليم لكل صلاة. تحقق من المسافة والمدة والنية.',
            ),
            'Quran 4:101 · Muslim 686, 705 · Safinat al-Naja',
          ),
          entry(
            t(
              'Illness · Sitting or lying down',
              'രോഗം · ഇരുന്നും കിടന്നും',
              'المرض · الصلاة قاعدًا أو مضطجعًا',
            ),
            t(
              'Stand for as much of the obligatory prayer as you can. If unable, sit. If unable to sit, pray on your side facing the Qibla as able. If bowing and prostrating are impossible, gesture with the head, lower for prostration.',
              'കഴിയുന്നിടത്തോളം ഫർള് നിന്ന് നമസ്കരിക്കുക. കഴിയില്ലെങ്കിൽ ഇരുന്നും അതിനും കഴിയില്ലെങ്കിൽ ഖിബ്‌ലക്ക് തിരിഞ്ഞ് വശം ചരിഞ്ഞും നമസ്കരിക്കുക. റുകൂഉം സുജൂദും സാധ്യമല്ലെങ്കിൽ തല കൊണ്ട് സൂചിപ്പിക്കുക. സുജൂദിന് കൂടുതൽ താഴ്ത്തുക.',
              'قم في الفرض بقدر استطاعتك فإن عجزت فقاعدًا فإن عجزت فعلى جنب مستقبل القبلة بحسب قدرتك. عند العجز عن الركوع والسجود أومئ برأسك واجعل السجود أخفض.',
            ),
            'Bukhari 1117 · al-Nawawi, al-Majmuʿ',
          ),
          entry(
            t('Aircraft & vehicles', 'വിമാനവും വാഹനവും', 'الطائرة والمركبة'),
            t(
              'Plan a safe stop within prayer time. On a plane, follow crew instructions. Stand and face the Qibla when able. If time would expire, pray as able. In Shafi‘i practice, repetition may be needed if a condition like facing Qibla could not be met.',
              'സമയത്തിനുള്ളിൽ സുരക്ഷിതമായി നിർത്താൻ ആസൂത്രണം ചെയ്യുക. വിമാനത്തിൽ ജീവനക്കാരുടെ നിർദ്ദേശം പാലിക്കുക. കഴിയുമെങ്കിൽ ഖിബ്‌ലക്ക് തിരിഞ്ഞ് നിൽക്കുക. സമയം തീരാൻ പോകുന്നെങ്കിൽ കഴിവനുസരിച്ച് നമസ്കരിക്കുക. ശാഫിഈ രീതിയിൽ നിബന്ധനകൾ പാലിക്കാനായില്ലെങ്കിൽ ആവർത്തിക്കേണ്ടിവരാം.',
              'خطط لتوقف آمن في الوقت واتبع تعليمات طاقم الطائرة. قم واستقبل القبلة إن استطعت. عند خوف خروج الوقت صلّ بحسب استطاعتك وقد تلزم الإعادة عند الشافعية إذا تعذر شرط كالاستقبال.',
            ),
            'Bukhari 400 · SeekersGuidance, Moving vehicle (Shafi‘i)',
          ),
          entry(
            t(
              'Qada · Missed prayers',
              'ഖളാഅ് · നഷ്ടമായ നമസ്കാരം',
              'قضاء الفوائت',
            ),
            t(
              'If you slept through a prayer or forgot it, pray it when you wake or remember. Identify the missed prayer in your intention and follow its normal sequence. Ask about multiple missed prayers or travel.',
              'ഉറക്കത്തിലോ മറവിയാലോ നഷ്ടപ്പെട്ടത് ഉണരുമ്പോഴോ ഓർമ വരുമ്പോഴോ നമസ്കരിക്കുക. നഷ്ടപ്പെട്ട നമസ്കാരം കരുതി സാധാരണ ക്രമം പാലിക്കുക. പലതും നഷ്ടപ്പെട്ടാലോ യാത്രയിലോ പണ്ഡിതനോട് ചോദിക്കുക.',
              'من نام عن صلاة أو نسيها فليصلها عند الاستيقاظ أو التذكر. عيّن الصلاة الفائتة في النية وصلّها بهيئتها المعتادة. اسأل عن تعدد الفوائت والسفر.',
            ),
            'Bukhari 597 · Muslim 684',
          ),
          entry(
            t('Prayer during fear', 'ഭയാവസ്ഥയിലെ നമസ്കാരം', 'صلاة الخوف'),
            t(
              'When danger prevents normal prayer, pray as circumstances permit, even on foot or riding. Congregational forms vary with the situation. Follow a knowledgeable imam and resume ordinary prayer when safe.',
              'അപകടം സാധാരണ നമസ്കാരത്തിന് തടസ്സമായാൽ നടന്നോ വാഹനത്തിലോ കഴിവനുസരിച്ച് നമസ്കരിക്കുക. ജമാഅത്തിന്റെ രീതി സാഹചര്യത്തിനനുസരിച്ച് മാറും. അറിവുള്ള ഇമാമിനെ പിന്തുടരുക. സുരക്ഷിതമായാൽ പതിവുരീതി തുടരുക.',
              'عند شدة الخوف صلّ بحسب استطاعتك ماشيًا أو راكبًا. تختلف صور الجماعة بحسب الحال فاتبع إمامًا عالمًا وعند الأمن عد إلى الصلاة المعتادة.',
            ),
            'Quran 2:239, 4:102–103',
          ),
        ],
      ),
    );
  }
}
