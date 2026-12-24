part of 'daily.dart';

extension _Fiqh on _AcademyState {
  String get fiqhTitle =>
      t('Fiqh & fasting', 'ഫിഖ്ഹും നോമ്പും', 'الفقه والصيام');
  Widget studyLink(IconData icon, String title, VoidCallback open) =>
      home.panel(
        ListTile(
          leading: Icon(icon, color: pine),
          title: Text(title, style: titleStyle),
          trailing: const Icon(Icons.chevron_right),
          onTap: open,
        ),
        color: const Color(0xffd2efe5),
      );

  void openFiqh(_School selected) {
    var school = selected == _School.general ? _School.shafii : selected;
    final topics = [
      t('Namaz', 'നമസ്കാരം', 'الصلاة'),
      t('Wudu', 'വുദൂ', 'الوضوء'),
      t('Ghusl', 'കുളി', 'الغسل'),
      t('Ramadan fasting', 'റമദാൻ നോമ്പ്', 'صيام رمضان'),
    ];
    final labels = [
      t('Sharth · Conditions', 'ശർത്വുകൾ · നിബന്ധനകൾ', 'الشروط'),
      t('Farl · Essentials', 'ഫർളുകൾ · നിർബന്ധ കാര്യങ്ങൾ', 'الفروض والأركان'),
      t('Sunnah · Recommended', 'സുന്നത്തുകൾ', 'السنن'),
      t('What invalidates it?', 'അസാധുവാക്കുന്ന കാര്യങ്ങൾ', 'المبطلات'),
    ];
    const sources = [
      'Quran 2:144, 4:103 · Bukhari 757, 831 · Muslim 537a',
      'Quran 5:6 · Bukhari 135, 159, 185',
      'Quran 5:6 · Bukhari 248, 249',
      'Quran 2:183–187 · Bukhari 1923, 1933, 1957 · Abu Dawud 2380',
    ];
    home.page(
      fiqhTitle,
      (_) => StatefulBuilder(
        builder: (context, update) {
          final content = fiqhLessons(school);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (selected == _School.general) ...[
                heading(
                  t(
                    'Compare schools',
                    'മദ്ഹബുകൾ താരതമ്യം ചെയ്യുക',
                    'مقارنة المذاهب',
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final choice in _School.values.skip(1))
                      ChoiceChip(
                        label: Text(schoolName(choice)),
                        selected: school == choice,
                        onSelected: (_) => update(() => school = choice),
                      ),
                  ],
                ),
                gap,
              ],
              heading(
                '${schoolName(school)} · ${t("Fiqh", "ഫിഖ്ഹ്", "الفقه")}',
              ),
              const SizedBox(height: 6),
              text(
                t(
                  'Selected rulings for ordinary cases. Ask a qualified teacher about exceptions.',
                  'സാധാരണ സാഹചര്യങ്ങളിലെ പ്രധാന വിധികൾ. പ്രത്യേക സാഹചര്യങ്ങൾ പണ്ഡിതനോട് ചോദിക്കുക.',
                  'أحكام مختارة للحالات المعتادة. اسأل أهل العلم عن الاستثناءات.',
                ),
              ),
              gap,
              for (final (i, topic) in topics.indexed) ...[
                home.panel(
                  ExpansionTile(
                    title: Text(topic, style: titleStyle),
                    children: [
                      for (final (j, label) in labels.indexed)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  color: pine,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 6),
                              text(content[i][j]),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '${fiqhReference(school)} · ${sources[i]}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    ],
                  ),
                ),
                gap,
              ],
            ],
          );
        },
      ),
    );
  }

  String fiqhReference(_School school) => switch (school) {
    _School.shafii => 'Safinat al-Naja',
    _School.maliki => 'al-Akhdari · Ibn Abi Zayd, al-Risala',
    _School.hanafi => 'Nur al-Idah · Maraqi al-Falah',
    _School.hanbali => 'Zad al-Mustaqniʿ · al-Rawd al-Murbiʿ',
    _School.general => throw ArgumentError('Choose a fiqh school'),
  };

  List<List<String>> fiqhLessons(_School school) {
    final conditionsPrayer = t(
      'Check the prayer time. Have ritual purity, remove unexcused impurity from body, clothing and place, cover the awrah and face the Qibla. Know which prayer is obligatory and distinguish its essentials from optional acts.',
      'സമയം ഉറപ്പാക്കുക. ശുദ്ധിയുണ്ടായിരിക്കണം. ശരീരം, വസ്ത്രം, സ്ഥലം എന്നിവയിൽ ഒഴിവാക്കപ്പെടാത്ത നജസ് ഉണ്ടാകരുത്. ഔറത്ത് മറയ്ക്കുക. ഖിബ്‌ലക്ക് തിരിയുക. ഫർള് നമസ്കാരവും അതിലെ നിർബന്ധ കാര്യങ്ങളും തിരിച്ചറിയുക.',
      'تحقق من دخول الوقت والطهارة من الحدث والنجاسة غير المعفو عنها في البدن والثوب والمكان وستر العورة واستقبال القبلة. اعرف فرضية الصلاة وميّز فروضها عن سننها.',
    );
    final conditionsWudu = t(
      'Use purifying water. Remove anything that stops water reaching the skin or nails. Wait for menstrual or postnatal bleeding to end for ritual purification. Continuous discharge has special rules.',
      'ശുദ്ധീകരിക്കാൻ പറ്റുന്ന വെള്ളം ഉപയോഗിക്കുക. തൊലിയിലോ നഖത്തിലോ വെള്ളം എത്താൻ തടസ്സമുള്ളത് നീക്കുക. ഹൈളും നിഫാസും അവസാനിച്ചിരിക്കണം. തുടർച്ചയായ സ്രാവത്തിന് പ്രത്യേക വിധികളുണ്ട്.',
      'استعمل ماءً طهورًا وأزل ما يمنع وصوله إلى البشرة والأظفار. يشترط انقطاع الحيض والنفاس للطهارة. لدائم الحدث أحكام خاصة.',
    );
    final conditionsBath = t(
      'For purification after menstruation or postnatal bleeding, wait until it ends. Use purifying water and remove impurities and waterproof barriers.',
      'ഹൈള് അല്ലെങ്കിൽ നിഫാസ് മൂലമുള്ള ശുദ്ധിക്ക് രക്തസ്രാവം അവസാനിക്കണം. ശുദ്ധീകരിക്കാൻ പറ്റുന്ന വെള്ളം ഉപയോഗിക്കുക. നജസും വെള്ളം തടയുന്ന വസ്തുക്കളും നീക്കുക.',
      'للطهارة من الحيض والنفاس انتظر انقطاع الدم. استعمل ماءً طهورًا وأزل النجاسة والحواجز المانعة لوصول الماء.',
    );
    final conditionsFast = t(
      'A valid day of fasting requires Islam, sound mind and freedom from menstruation and postnatal bleeding. Neither Eid is a fasting day. The obligation concerns adults who are able. Illness and qualifying travel can allow postponement.',
      'ഇസ്‌ലാം, ബുദ്ധി, ഹൈളും നിഫാസും ഇല്ലാതിരിക്കൽ, നോമ്പ് അനുവദനീയമായ ദിവസം എന്നിവ വേണം. രണ്ട് പെരുന്നാളിലും നോമ്പില്ല. പ്രായപൂർത്തിയും കഴിവുമുള്ളവർക്കാണ് നിർബന്ധം. രോഗം, നിബന്ധനയൊത്ത യാത്ര എന്നിവയിൽ ഇളവുണ്ടാകാം.',
      'يشترط الإسلام والعقل والنقاء من الحيض والنفاس وكون اليوم صالحًا للصوم فلا يصام العيدان. يجب على البالغ القادر، وقد يباح التأجيل للمرض أو السفر بشروطه.',
    );
    final fastingSunnah = t(
      'Take Suhoor close to dawn, finishing before Fajr. Break the fast promptly once sunset is certain, with dates or water. Make dua, give generously and read Quran.',
      'ഫജ്റിന് മുമ്പ് അവസാനിപ്പിക്കുന്ന വിധം അത്താഴം വൈകിക്കുക. സൂര്യാസ്തമയം ഉറപ്പായാൽ ഈത്തപ്പഴമോ വെള്ളമോ കൊണ്ട് ഉടൻ നോമ്പുതുറക്കുക. ദുആ, ദാനം, ഖുർആൻ പാരായണം എന്നിവ വർധിപ്പിക്കുക.',
      'أخّر السحور إلى قبيل الفجر وعجّل الفطر عند تحقق الغروب على تمر أو ماء. أكثر من الدعاء والصدقة وتلاوة القرآن.',
    );
    final bathSunnah = t(
      'Say Bismillāh. Wash hands and private parts, perform Wudu, work water into the hair and pour over the head three times. Begin with the right side and rub the body.',
      'ബിസ്മില്ലാഹ് ചൊല്ലുക. കൈകളും സ്വകാര്യഭാഗങ്ങളും കഴുകി വുദൂ ചെയ്യുക. മുടിക്കിടയിൽ വെള്ളമെത്തിച്ച് തലയിൽ മൂന്നുതവണ ഒഴിക്കുക. വലതുവശം മുതൽ തേച്ചുകഴുകുക.',
      'سمّ الله واغسل اليدين والفرج وتوضأ وخلل الشعر وصب الماء على الرأس ثلاثًا وابدأ باليمين وادلك البدن.',
    );
    final bathInvalid = t(
      'Without intention or with a dry patch the bath is incomplete. Wash any missed area. A new major event such as intercourse, semen emission or the end of a new menstrual period requires Ghusl again. Passing wind during or after bathing only requires fresh Wudu before prayer.',
      'നിയ്യത്തില്ലെങ്കിലോ വെള്ളം എത്താത്ത ഭാഗമുണ്ടെങ്കിലോ കുളി പൂർത്തിയാകില്ല. വിട്ടുപോയ ഭാഗം കഴുകുക. വീണ്ടും ബന്ധപ്പെടുക, മനിയ്യ് പുറപ്പെടുക, പുതിയ ഹൈള് അവസാനിക്കുക തുടങ്ങിയവയ്ക്ക് വീണ്ടും കുളിക്കണം. കുളിക്കിടയിലോ ശേഷമോ കാറ്റ് പോയാൽ നമസ്കാരത്തിന് വുദൂ പുതുക്കിയാൽ മതി.',
      'لا يكتمل الغسل بلا نية أو مع بقاء موضع جاف. اغسل ما فاتك. يجب غسل جديد بجماع أو خروج مني أو انتهاء حيضة جديدة. خروج الريح أثناء الغسل أو بعده يوجب الوضوء للصلاة فقط.',
    );
    final fastDaily = t(
      'Each night after sunset and before true dawn, intend in your heart to fast the next day of Ramadan. From true dawn until sunset, abstain from everything that breaks the fast. No spoken formula is required.',
      'ഓരോ രാത്രിയും സൂര്യാസ്തമയത്തിനു ശേഷം ഫജ്റിനു മുമ്പ് നാളത്തെ റമദാൻ നോമ്പ് മനസ്സിൽ കരുതുക. ഫജ്റ് മുതൽ സൂര്യാസ്തമയം വരെ നോമ്പ് മുറിക്കുന്നവ ഒഴിവാക്കുക. വായകൊണ്ട് പറയേണ്ടതില്ല.',
      'انوِ بقلبك كل ليلة بين المغرب والفجر الصادق صوم غد من رمضان. أمسك عن المفطرات من الفجر الصادق إلى غروب الشمس. لا يلزم التلفظ.',
    );
    final fastInvalid = t(
      'Deliberately eating, drinking, having intercourse, inducing vomiting or causing ejaculation by direct stimulation breaks the fast. Menstruation or postnatal bleeding also ends it. Forgetful eating or drinking does not. Stop as soon as you remember and continue fasting. Ask a scholar about making up a day or expiation.',
      'മനപ്പൂർവം തിന്നൽ, കുടിക്കൽ, ലൈംഗികബന്ധം, ഛർദിപ്പിക്കൽ, നേരിട്ടുള്ള ഉത്തേജനത്തിലൂടെ സ്ഖലനം വരുത്തൽ എന്നിവ നോമ്പ് മുറിക്കും. ഹൈളോ നിഫാസോ തുടങ്ങിയാലും മുറിയും. മറന്ന് കഴിക്കുകയോ കുടിക്കുകയോ ചെയ്താൽ ഓർമ വന്ന ഉടനെ നിർത്തി നോമ്പ് തുടരുക. ഖളാഅ്, കഫ്ഫാറത്ത് എന്നിവ പണ്ഡിതനോട് ചോദിക്കുക.',
      'يفسد الصوم بتعمد الأكل والشرب والجماع والاستقاءة والإنزال بالمباشرة، وببدء الحيض أو النفاس. من أكل أو شرب ناسيًا فليكف فور تذكره وليتم صومه. اسأل أهل العلم عن القضاء والكفارة.',
    );
    return switch (school) {
      _School.general => throw ArgumentError('Choose a fiqh school'),
      _School.shafii => [
        [
          conditionsPrayer,
          t(
            'Begin with intention and opening takbeer. Stand if able for the obligatory prayer and recite Al-Fatihah.\n\nBow, rise upright, prostrate twice and sit between them. Settle briefly in each position.\n\nSit for the final tashahhud, recite it, invoke blessings on the Prophet ﷺ and give the first Salam. Keep the prescribed order.',
            'നിയ്യത്ത്, തക്ബീറത്തുൽ ഇഹ്റാം, ഫർള് നമസ്കാരത്തിൽ കഴിയുമെങ്കിൽ നിൽക്കൽ, ഫാതിഹ ഓതൽ.\n\nറുകൂഅ്, ഇഅ്തിദാൽ, രണ്ട് സുജൂദുകൾ, ഇടയിലുള്ള ഇരുത്തം. ഓരോ നിലയിലും അടങ്ങുക.\n\nഅവസാന ഇരുത്തം, അവസാന തശഹ്ഹുദ്, നബി ﷺ യുടെ മേൽ സ്വലാത്ത്, ഒന്നാം സലാം. ക്രമം പാലിക്കുക.',
            'النية وتكبيرة الإحرام والقيام في الفرض للقادر وقراءة الفاتحة.\n\nالركوع والاعتدال والسجود مرتين والجلوس بينهما مع الطمأنينة في كل منها.\n\nالجلوس الأخير والتشهد فيه والصلاة على النبي ﷺ والتسليمة الأولى. التزم بالترتيب.',
          ),
          t(
            'Examples include raising the hands at the opening, the opening dua, an extra surah in the first two units when praying alone, the first tashahhud in longer prayers, Fajr qunut and the second Salam.',
            'തുടക്കത്തിൽ കൈ ഉയർത്തൽ, പ്രാരംഭ ദുആ, ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ ആദ്യ രണ്ട് റക്അത്തിൽ സൂറത്ത് ഓതൽ, നീണ്ട നമസ്കാരത്തിലെ ആദ്യ തശഹ്ഹുദ്, സുബ്ഹിലെ ഖുനൂത്ത്, രണ്ടാം സലാം എന്നിവ ഉദാഹരണങ്ങളാണ്.',
            'منها رفع اليدين عند الإحرام ودعاء الاستفتاح وقراءة سورة في الأوليين للمنفرد والتشهد الأول في الثلاثية والرباعية وقنوت الصبح والتسليمة الثانية.',
          ),
          t(
            'Losing ritual purity, turning the chest away from Qibla without excuse, deliberate ordinary speech, eating or drinking, substantial consecutive unrelated movements or deciding to end the prayer invalidate it. An omitted pillar must be corrected. Sujood Sahw alone cannot replace it.',
            'ശുദ്ധി നഷ്ടപ്പെടൽ, കാരണമില്ലാതെ നെഞ്ച് ഖിബ്‌ലയിൽ നിന്ന് തിരിക്കൽ, മനപ്പൂർവം സംസാരിക്കൽ, തിന്നൽ, കുടിക്കൽ, തുടർച്ചയായ വലിയ അനാവശ്യ ചലനങ്ങൾ, നമസ്കാരം അവസാനിപ്പിക്കാൻ തീരുമാനിക്കൽ എന്നിവ അസാധുവാക്കും. വിട്ടുപോയ റുക്നിന് സഹ്‌വിന്റെ സുജൂദ് മാത്രം പോരാ.',
            'من المبطلات الحدث وتحويل الصدر عن القبلة بلا عذر وتعمد الكلام العادي والأكل والشرب والحركات الكثيرة المتوالية الأجنبية ونية قطع الصلاة. يجب تدارك الركن المتروك ولا يكفي سجود السهو وحده.',
          ),
        ],
        [
          conditionsWudu,
          t(
            '1. Intend purification as you start washing the face.\n2. Wash the entire face.\n3. Wash hands and arms including elbows.\n4. Wipe part of the head.\n5. Wash feet including ankles.\n6. Follow this order.',
            '1. മുഖം കഴുകിത്തുടങ്ങുമ്പോൾ നിയ്യത്ത് ചെയ്യുക.\n2. മുഖം മുഴുവൻ കഴുകുക.\n3. കൈമുട്ടുകൾ ഉൾപ്പെടെ കൈകൾ കഴുകുക.\n4. തലയുടെ ഒരു ഭാഗം തടവുക.\n5. ഞെരിയാണി ഉൾപ്പെടെ കാൽ കഴുകുക.\n6. ക്രമം പാലിക്കുക.',
            '١. النية عند أول غسل الوجه.\n٢. غسل الوجه كله.\n٣. غسل اليدين مع المرفقين.\n٤. مسح بعض الرأس.\n٥. غسل الرجلين مع الكعبين.\n٦. الترتيب.',
          ),
          t(
            'Begin with Bismillāh. Wash the hands, rinse the mouth and nose, start with the right, wash three times, wipe the whole head and ears, and avoid long pauses.',
            'ബിസ്മില്ലാഹ് ചൊല്ലുക. കൈപ്പത്തികൾ കഴുകുക. വായും മൂക്കും കഴുകുക. വലതിനെ മുൻഗണിക്കുക. മൂന്നു തവണ കഴുകുക. തല മുഴുവനും ചെവികളും തടവുക. നീണ്ട ഇടവേള ഒഴിവാക്കുക.',
            'التسمية وغسل الكفين والمضمضة والاستنشاق والتيامن والتثليث ومسح الرأس كله والأذنين والموالاة.',
          ),
          t(
            'Passing wind, urine or stool, loss of awareness and sleep unless firmly seated break Wudu. In this school, direct skin contact between a man and woman of marriageable age who are not permanent mahrams, including spouses, also breaks it. So does touching human genitalia or the anal opening with the inner hand or fingers without a barrier. Mere doubt does not cancel certain purity.',
            'കാറ്റ്, മൂത്രം, മലം എന്നിവ പുറപ്പെടൽ, ബോധം നഷ്ടപ്പെടൽ, ഇരിപ്പിടത്തിൽ ഉറച്ചിരുന്നല്ലാതെയുള്ള ഉറക്കം എന്നിവ വുദൂ മുറിക്കും. ഈ മദ്ഹബിൽ വിവാഹപ്രായമുള്ള മഹ്റമല്ലാത്ത സ്ത്രീപുരുഷന്മാരുടെ നേരിട്ടുള്ള തൊലി സ്പർശവും (ദമ്പതികൾ ഉൾപ്പെടെ), കൈപ്പത്തിയുടെയോ വിരലുകളുടെയോ ഉൾവശം കൊണ്ട് മറയില്ലാതെ മനുഷ്യന്റെ മുൻഗുഹ്യഭാഗമോ മലദ്വാരമോ തൊടലും വുദൂ മുറിക്കും. സംശയം മാത്രം ശുദ്ധി ഇല്ലാതാക്കില്ല.',
            'من النواقض خروج الريح أو البول أو الغائط وزوال العقل إلا نوم الجالس الممكّن مقعدته. وفي هذا المذهب ينقض تلاقي بشرتي رجل وامرأة كبيرين غير محرمين ولو زوجين بلا حائل، ومس قبل الآدمي أو حلقة دبره بباطن الكف أو الأصابع بلا حائل. لا يزول يقين الطهارة بالشك.',
          ),
        ],
        [
          conditionsBath,
          t(
            'Intend to lift major ritual impurity as you start washing. Make water flow over all external skin and hair, including roots, folds, the navel and between toes.',
            'കുളി തുടങ്ങുമ്പോൾ വലിയ അശുദ്ധി നീക്കാൻ നിയ്യത്ത് ചെയ്യുക. തൊലി, രോമങ്ങൾ, മുടിവേരുകൾ, മടക്കുകൾ, പൊക്കിൾ, വിരലുകൾക്കിട എന്നിവയിലെല്ലാം വെള്ളം ഒഴുകണം.',
            'انوِ رفع الحدث الأكبر عند أول الغسل وعمّم ظاهر الجلد والشعر بالماء بما في ذلك الأصول والثنيات والسرة وبين الأصابع.',
          ),
          bathSunnah,
          bathInvalid,
        ],
        [conditionsFast, fastDaily, fastingSunnah, fastInvalid],
      ],
      _School.hanafi => [
        [
          t(
            'After the time enters, purify yourself and remove unexcused impurity from clothing, body and place. Cover the awrah, face Qibla and intend the particular prayer before or with the opening takbeer.',
            'സമയം പ്രവേശിച്ചാൽ ശുദ്ധി വരുത്തുക. വസ്ത്രം, ശരീരം, സ്ഥലം എന്നിവയിൽ നിന്ന് നജസ് നീക്കുക. ഔറത്ത് മറച്ച് ഖിബ്‌ലയിലേക്ക് തിരിയുക. തുടങ്ങുന്ന തക്ബീറിന് മുമ്പോ അതോടൊപ്പമോ ഏത് നമസ്കാരമെന്ന് കരുതുക.',
            'بعد دخول الوقت تطهر وأزل النجاسة غير المعفو عنها عن الثوب والبدن والمكان. استر العورة واستقبل القبلة وعيّن الصلاة بالنية قبل تكبيرة الإحرام أو معها.',
          ),
          t(
            'Open with takbeer. Stand if able, recite Quran when praying alone, bow, prostrate twice per rakʿah and sit at the end long enough for tashahhud. Quran recitation is Farl in two units of an obligatory prayer.\n\nWajib duties include reciting Al-Fatihah and another passage in the first two units when praying alone, settling in each posture, the first sitting in longer prayers and ending with Salam.',
            'തക്ബീർ ചൊല്ലി തുടങ്ങുക. കഴിയുമെങ്കിൽ നിൽക്കുക. ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ ഖുർആൻ ഓതുക. റുകൂഅ്, ഓരോ റക്അത്തിലും രണ്ട് സുജൂദ്, അവസാനം തശഹ്ഹുദിന്റെ നേരം ഇരിക്കൽ എന്നിവ നിർബന്ധമാണ്. ഫർള് നമസ്കാരത്തിലെ രണ്ട് റക്അത്തിൽ ഖുർആൻ ഓതൽ ഫർളാണ്.\n\nഒറ്റയ്ക്ക് ആദ്യ രണ്ടിൽ ഫാതിഹയും കൂടുതൽ ഖുർആനും ഓതൽ, ഓരോ നിലയിലും അടങ്ങൽ, നീണ്ട നമസ്കാരത്തിലെ ആദ്യ ഇരുത്തം, സലാം എന്നിവ വാജിബുകളിൽ ഉൾപ്പെടുന്നു.',
            'ابدأ بتكبيرة الإحرام وقم إن استطعت واقرأ القرآن إن كنت منفردًا واركع واسجد مرتين في كل ركعة واقعد أخيرًا قدر التشهد. القراءة فرض في ركعتين من الفرض.\n\nمن الواجبات للمنفرد قراءة الفاتحة وما تيسر معها في الأوليين وتعديل الأركان والقعدة الأولى في الثلاثية والرباعية والخروج بالسلام.',
          ),
          t(
            'Raise the hands at the opening, fold the right over the left, recite Thana and say Āmīn quietly. Recite the tasbeeh three times in bowing and prostration. Witr Qunoot is Wajib.',
            'തുടക്കത്തിൽ കൈ ഉയർത്തുക. ഇടതിനു മുകളിൽ വലതു കൈ വയ്ക്കുക. സനാഅ് ചൊല്ലുക. ആമീൻ പതുക്കെ പറയുക. റുകൂഇലും സുജൂദിലും തസ്ബീഹ് മൂന്നുതവണ ചൊല്ലുക. വിത്റിലെ ഖുനൂത്ത് വാജിബാണ്.',
            'رفع اليدين عند الإحرام ووضع اليمنى على اليسرى وقراءة الثناء والإسرار بآمين والتسبيح ثلاثًا في الركوع والسجود. قنوت الوتر واجب.',
          ),
          t(
            'Losing purity, ordinary conversation even by mistake, eating, drinking, audible laughter, turning the chest away from Qibla without excuse or extensive unrelated activity can invalidate prayer. An omitted Farl cannot be repaired by Sujood Sahw alone.',
            'ശുദ്ധി നഷ്ടപ്പെടൽ, അബദ്ധത്തിൽ പോലും സാധാരണ സംസാരം, ഭക്ഷണം, കുടിക്കൽ, ശബ്ദത്തോടെ ചിരി, കാരണമില്ലാതെ നെഞ്ച് ഖിബ്‌ലയിൽ നിന്ന് തിരിക്കൽ, വലിയ അനാവശ്യ ചലനങ്ങൾ എന്നിവ നമസ്കാരം അസാധുവാക്കാം. വിട്ട ഫർളിന് സഹ്‌വിന്റെ സുജൂദ് മാത്രം പോരാ.',
            'من المفسدات الحدث وكلام الناس ولو سهوًا والأكل والشرب والضحك بصوت وتحويل الصدر عن القبلة بلا عذر والعمل الكثير الأجنبي. لا يجبر سجود السهو وحده فرضًا متروكًا.',
          ),
        ],
        [
          conditionsWudu,
          t(
            'Wash the face, wash both arms including elbows, wipe at least one quarter of the head and wash the feet including ankles. A complete wash once suffices.',
            'മുഖവും കൈമുട്ടുകൾ ഉൾപ്പെടെ കൈകളും കഴുകുക. തലയുടെ നാലിലൊന്നെങ്കിലും തടവുക. ഞെരിയാണികൾ ഉൾപ്പെടെ കാലുകൾ കഴുകുക. പൂർണമായി ഒരിക്കൽ കഴുകിയാൽ മതി.',
            'اغسل الوجه واليدين مع المرفقين وامسح ربع الرأس على الأقل واغسل الرجلين مع الكعبين. تكفي غسلة كاملة واحدة.',
          ),
          t(
            'Intend Wudu, say Bismillāh, wash hands, rinse mouth and nose, wipe the whole head and ears, wash three times in order and avoid long pauses.',
            'നിയ്യത്ത്, ബിസ്മില്ലാഹ്, കൈപ്പത്തി കഴുകൽ, വായും മൂക്കും കഴുകൽ, തല മുഴുവനും ചെവികളും തടവൽ, ക്രമത്തിൽ മൂന്നുതവണ കഴുകൽ, നീണ്ട ഇടവേള ഒഴിവാക്കൽ.',
            'النية والتسمية وغسل الكفين والمضمضة والاستنشاق ومسح جميع الرأس والأذنين وتثليث الغسل والترتيب والموالاة.',
          ),
          t(
            'Examples include urine, stool, wind, fainting, sleep without a firmly seated posture, blood or pus flowing beyond a wound and a mouthful of vomit. Simply touching a spouse does not break Wudu.',
            'മൂത്രം, മലം, കാറ്റ്, ബോധക്ഷയം, ഉറച്ചിരിക്കാതെയുള്ള ഉറക്കം, മുറിവിനപ്പുറം ഒഴുകുന്ന രക്തം അല്ലെങ്കിൽ പഴുപ്പ്, വായ നിറയെ ഛർദി എന്നിവ വുദൂ മുറിക്കും. ഇണയെ തൊടുന്നത് കൊണ്ട് മാത്രം മുറിയില്ല.',
            'من النواقض البول والغائط والريح والإغماء والنوم دون تمكين المقعدة وسيلان الدم أو القيح عن موضع الجرح والقيء ملء الفم. مجرد لمس الزوج أو الزوجة لا ينقض الوضوء.',
          ),
        ],
        [
          conditionsBath,
          t(
            'Rinse the entire mouth, rinse the nose up to the soft part and wash the whole outer body, including hair roots, the navel and skin folds.',
            'വായ മുഴുവൻ കഴുകുക. മൂക്കിന്റെ മൃദുഭാഗം വരെ വെള്ളമെത്തിക്കുക. മുടിവേരുകൾ, പൊക്കിൾ, തൊലിയുടെ മടക്കുകൾ ഉൾപ്പെടെ ശരീരം മുഴുവൻ കഴുകുക.',
            'اغسل الفم كله وداخل الأنف إلى ما لان منه وجميع ظاهر البدن بما فيه أصول الشعر والسرة وثنايا الجلد.',
          ),
          t(
            'Begin with intention and Bismillāh. Wash the hands and private parts, perform Wudu and wash the body three times, beginning with the head and then the right side.',
            'നിയ്യത്തും ബിസ്മില്ലാഹും കൊണ്ട് തുടങ്ങുക. കൈകളും സ്വകാര്യഭാഗങ്ങളും കഴുകി വുദൂ ചെയ്യുക. ആദ്യം തലയും തുടർന്ന് വലതുവശവും തുടങ്ങി ശരീരം മൂന്നു തവണ കഴുകുക.',
            'ابدأ بالنية والتسمية واغسل اليدين والفرج ثم توضأ واغسل البدن ثلاثًا مبتدئًا بالرأس ثم باليمين.',
          ),
          t(
            'If you missed the mouth, nose or a patch of skin, wash the missed area to complete Ghusl. Omitting the intention alone does not invalidate it. Intercourse or a new emission of semen with desire requires a new bath. Passing wind requires only Wudu for prayer.',
            'വായോ മൂക്കോ തൊലിയുടെ ഭാഗമോ വിട്ടാൽ അത് കഴുകി കുളി പൂർത്തിയാക്കുക. നിയ്യത്ത് വിട്ടതുകൊണ്ട് മാത്രം കുളി അസാധുവാകില്ല. ലൈംഗികബന്ധമോ വികാരത്തോടെ വീണ്ടും മനിയ്യ് പുറപ്പെടലോ ഉണ്ടായാൽ വീണ്ടും കുളിക്കണം. കാറ്റ് പോയാൽ നമസ്കാരത്തിന് വുദൂ മാത്രം മതി.',
            'إذا فات الفم أو الأنف أو موضع من الجلد فاغسل ما فات لإتمام الغسل. ترك النية وحده لا يبطله. يجب غسل جديد بالجماع أو خروج المني بشهوة من جديد. خروج الريح يوجب الوضوء للصلاة فقط.',
          ),
        ],
        [
          conditionsFast,
          t(
            'Intend each Ramadan day and abstain from dawn to sunset. Intend at night whenever possible. For the current Ramadan day, if nothing has broken the fast since dawn, intention is possible before the midpoint between true dawn and sunset. Makeup fasts require intention before dawn.',
            'ഓരോ റമദാൻ ദിവസവും നിയ്യത്ത് ചെയ്ത് ഫജ്റ് മുതൽ സൂര്യാസ്തമയം വരെ നോമ്പെടുക്കുക. രാത്രി തന്നെ കരുതുന്നതാണ് നല്ലത്. അന്നത്തെ റമദാൻ നോമ്പിന് ഫജ്റിനു ശേഷം നോമ്പ് മുറിക്കുന്നതൊന്നും ചെയ്തിട്ടില്ലെങ്കിൽ ഫജ്റിനും സൂര്യാസ്തമയത്തിനും ഇടയിലെ പകുതി സമയത്തിനു മുമ്പ് കരുതാം. ഖളാഇന് ഫജ്റിന് മുമ്പ് കരുതണം.',
            'انوِ لكل يوم وأمسك من الفجر إلى الغروب. الأفضل تبييت النية ويجوز لأداء رمضان أن تنوي قبل منتصف المدة بين الفجر الصادق والغروب إن لم يحصل مفطر منذ الفجر. ويشترط في القضاء تبييت النية.',
          ),
          fastingSunnah,
          t(
            'Deliberate eating, drinking, intercourse and deliberately vomiting a mouthful break the fast. Menstruation or postnatal bleeding ends it. Eating or drinking forgetfully does not. Stop when you remember and continue fasting.',
            'മനപ്പൂർവം തിന്നൽ, കുടിക്കൽ, ലൈംഗികബന്ധം, വായ നിറയെ ഛർദിപ്പിക്കൽ എന്നിവ നോമ്പ് മുറിക്കും. ഹൈളോ നിഫാസോ തുടങ്ങിയാലും മുറിയും. മറന്ന് കഴിക്കുകയോ കുടിക്കുകയോ ചെയ്താൽ ഓർമ വന്ന ഉടൻ നിർത്തി നോമ്പ് തുടരുക.',
            'يفسد الصوم بتعمد الأكل أو الشرب أو الجماع أو تعمد القيء ملء الفم وببدء الحيض أو النفاس. من أكل أو شرب ناسيًا يكف عند التذكر ويتم صومه.',
          ),
        ],
      ],
      _School.maliki => [
        [
          conditionsPrayer,
          t(
            'Intend the prayer and give the opening takbeer standing if able. When praying alone, stand and recite Al-Fatihah. Bow, rise, prostrate twice and sit between them. Keep the order and settle in each posture. Sit for the concluding Salam and give it once.',
            'നിയ്യത്ത് ചെയ്ത് കഴിയുമെങ്കിൽ നിന്ന് തക്ബീർ ചൊല്ലുക. ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ നിന്ന് ഫാതിഹ ഓതുക. റുകൂഅ്, നിവരൽ, രണ്ട് സുജൂദ്, ഇടയിലെ ഇരുത്തം എന്നിവ ക്രമത്തിൽ നിർവഹിക്കുക. ഓരോ നിലയിലും അടങ്ങുക. അവസാന സലാമിനായി ഇരുന്ന് ഒരു സലാം പറയുക.',
            'انوِ الصلاة وكبّر للإحرام قائمًا إن استطعت. للمنفرد قراءة الفاتحة قائمًا. اركع وارفع واسجد سجدتين واجلس بينهما مع الاعتدال والطمأنينة والترتيب. اجلس للسلام وسلّم تسليمة واحدة.',
          ),
          t(
            'Examples include a surah after Al-Fatihah in the first two units when praying alone, the transition takbeers and both tashahhuds. Quiet Qunoot before the second bow in Fajr is recommended.',
            'ഒറ്റയ്ക്ക് നമസ്കരിക്കുമ്പോൾ ആദ്യ രണ്ടിൽ ഫാതിഹയ്ക്ക് ശേഷം സൂറത്ത്, നില മാറുമ്പോഴുള്ള തക്ബീറുകൾ, രണ്ട് തശഹ്ഹുദുകൾ എന്നിവ സുന്നത്തുകളാണ്. സുബ്ഹിൽ രണ്ടാം റുകൂഇന് മുമ്പ് പതുക്കെ ഖുനൂത്ത് ചൊല്ലുന്നത് അഭികാമ്യമാണ്.',
            'من السنن قراءة سورة بعد الفاتحة في الأوليين للمنفرد وتكبيرات الانتقال والتشهدان. يندب القنوت سرًا قبل ركوع الركعة الثانية من الصبح.',
          ),
          t(
            'Losing purity, abandoning the intention, deliberately adding an extra bow, deliberate unrelated speech, eating, drinking, audible laughter or excessive unrelated movements invalidate the prayer. A forgotten pillar needs correction.',
            'ശുദ്ധി നഷ്ടപ്പെടൽ, നിയ്യത്ത് ഉപേക്ഷിക്കൽ, മനപ്പൂർവം അധിക റുകൂഅ് ചെയ്യൽ, അനാവശ്യ സംസാരം, തിന്നൽ, കുടിക്കൽ, ശബ്ദത്തോടെ ചിരി, അമിതമായ അനാവശ്യ ചലനങ്ങൾ എന്നിവ നമസ്കാരം മുറിക്കും. മറന്ന റുക്ന് തിരുത്തണം.',
            'من المبطلات الحدث ورفض النية وتعمد زيادة ركوع والكلام عمدًا لغير إصلاح الصلاة والأكل والشرب والقهقهة والفعل الكثير الأجنبي. يجب تدارك الركن المنسي.',
          ),
        ],
        [
          conditionsWudu,
          t(
            'Seven essentials are intention, washing the face, washing hands and arms through the elbows, wiping the entire head, washing feet through the ankles, rubbing the washed parts and continuity when able and mindful.',
            'ഏഴ് ഫർളുകൾ. നിയ്യത്ത്, മുഖം കഴുകൽ, കൈമുട്ട് ഉൾപ്പെടെ കൈകൾ കഴുകൽ, തല മുഴുവൻ തടവൽ, ഞെരിയാണികൾ ഉൾപ്പെടെ കാലുകൾ കഴുകൽ, കഴുകുന്ന ഭാഗങ്ങൾ തേക്കൽ, ഓർമയും കഴിവുമുള്ളപ്പോൾ തുടർച്ച പാലിക്കൽ.',
            'الفرائض سبعة. النية وغسل الوجه وغسل اليدين مع المرفقين ومسح جميع الرأس وغسل الرجلين مع الكعبين والدلك والموالاة مع الذكر والقدرة.',
          ),
          t(
            'Wash the hands at the beginning, rinse the mouth, draw water into the nose and expel it, return the hands when wiping the head, wipe the ears with fresh water and follow the usual order.',
            'തുടക്കത്തിൽ കൈപ്പത്തികൾ കഴുകുക. വായിൽ വെള്ളം കൊപ്പളിക്കുക. മൂക്കിൽ വെള്ളം കയറ്റി ചീറ്റുക. തല തടവുമ്പോൾ കൈകൾ തിരികെ കൊണ്ടുവരുക. പുതിയ വെള്ളം കൊണ്ട് ചെവികൾ തടവുക. ക്രമം പാലിക്കുക.',
            'غسل الكفين أولًا والمضمضة والاستنشاق والاستنثار ورد مسح الرأس ومسح الأذنين وتجديد الماء لهما وترتيب الفرائض.',
          ),
          t(
            'Urine, stool, wind, deep sleep and loss of awareness break Wudu. Touching someone who ordinarily attracts desire breaks it if pleasure was intended or felt. Directly touching one’s own penis with the palm or fingers also breaks it.',
            'മൂത്രം, മലം, കാറ്റ്, ഗാഢനിദ്ര, ബോധക്ഷയം എന്നിവ വുദൂ മുറിക്കും. സാധാരണ ആകർഷണം തോന്നാവുന്നയാളെ സുഖം ഉദ്ദേശിച്ചോ അനുഭവിച്ചോ സ്പർശിച്ചാലും സ്വന്തം ലിംഗം കൈപ്പത്തിയോ വിരലുകളോ കൊണ്ട് നേരിട്ട് തൊട്ടാലും വുദൂ മുറിയും.',
            'من النواقض البول والغائط والريح والنوم الثقيل وزوال العقل ولمس من يُلتذ به عادة مع قصد اللذة أو وجودها ومس الذكر المتصل بباطن الكف أو الأصابع بلا حائل.',
          ),
        ],
        [
          conditionsBath,
          t(
            'Intend purification, wash all visible skin, work water through the hair to the roots, rub the body and maintain continuity when able and mindful.',
            'ശുദ്ധി കരുതുക. പുറംതൊലി മുഴുവൻ കഴുകുക. മുടിക്കിടയിലൂടെ വേരുകളിൽ വെള്ളമെത്തിക്കുക. ശരീരം തേച്ചുകഴുകുക. ഓർമയും കഴിവുമുള്ളപ്പോൾ തുടർച്ച പാലിക്കുക.',
            'انوِ الطهارة وعمّم ظاهر الجسد بالماء وخلل الشعر حتى أصوله وادلك البدن ووالِ مع الذكر والقدرة.',
          ),
          t(
            'Wash the hands first. Rinse the mouth and nose, expel the water and wash the openings of the ears gently. Begin with Wudu and give priority to the right side.',
            'ആദ്യം കൈപ്പത്തികൾ കഴുകുക. വായും മൂക്കും കഴുകി മൂക്കിലെ വെള്ളം ചീറ്റുക. ചെവിയുടെ പുറത്തെ തുറവുകൾ മൃദുവായി കഴുകുക. വുദൂ ചെയ്ത് വലതുവശത്തിന് മുൻഗണന നൽകുക.',
            'اغسل الكفين أولًا وتمضمض واستنشق واستنثر واغسل صماخي الأذنين برفق. ابدأ بالوضوء وقدّم اليمين.',
          ),
          t(
            'Missing the intention, leaving a dry patch, omitting required rubbing or deliberately breaking continuity when able prevents completion. A new major event such as intercourse requires another bath. Passing wind alone requires Wudu before prayer.',
            'നിയ്യത്തില്ലായ്മ, വെള്ളം എത്താത്ത ഭാഗം, നിർബന്ധമായ തേക്കൽ വിടൽ, കഴിവുണ്ടായിട്ടും മനപ്പൂർവം തുടർച്ച മുറിക്കൽ എന്നിവ കുളിയുടെ സാധുതയെ ബാധിക്കും. വീണ്ടും ലൈംഗികബന്ധമുണ്ടായാൽ വീണ്ടും കുളിക്കണം. കാറ്റ് പോയാൽ നമസ്കാരത്തിന് വുദൂ മതി.',
            'لا يصح الغسل مع ترك النية أو بقاء موضع جاف أو ترك الدلك الواجب أو تعمد قطع الموالاة مع القدرة. الجنابة الجديدة كالجماع توجب غسلًا جديدًا والريح توجب الوضوء للصلاة فقط.',
          ),
        ],
        [
          conditionsFast,
          t(
            'One intention on the first night can cover an uninterrupted Ramadan. Renew it before dawn when resuming after an interruption such as menstruation. Intending nightly is also valid. Abstain from dawn until sunset.',
            'തുടർച്ചയായ റമദാൻ നോമ്പിന് ആദ്യരാത്രിയിലെ ഒരു നിയ്യത്ത് മതിയാകും. ഹൈള് പോലുള്ള കാരണങ്ങളാൽ തുടർച്ച മുറിഞ്ഞാൽ വീണ്ടും നോമ്പ് തുടങ്ങുമ്പോൾ ഫജ്റിനു മുമ്പ് നിയ്യത്ത് പുതുക്കുക. ഓരോ രാത്രിയും കരുതാം. ഫജ്റ് മുതൽ സൂര്യാസ്തമയം വരെ നോമ്പെടുക്കുക.',
            'تكفي نية واحدة أول ليلة لرمضان المتتابع. جدّدها قبل الفجر عند استئناف الصوم بعد انقطاع كالحيض. ويصح تجديدها كل ليلة. أمسك من الفجر إلى الغروب.',
          ),
          fastingSunnah,
          t(
            'Eating, drinking, intercourse, deliberate vomiting and the onset of menstruation or postnatal bleeding break the fast. If you eat or drink forgetfully during Ramadan, stop, abstain for the rest of the day and make up that day. Forgetfulness alone entails no Kaffarah.',
            'തിന്നൽ, കുടിക്കൽ, ലൈംഗികബന്ധം, മനപ്പൂർവം ഛർദിപ്പിക്കൽ, ഹൈള് അല്ലെങ്കിൽ നിഫാസ് തുടങ്ങൽ എന്നിവ നോമ്പ് മുറിക്കും. റമദാനിൽ മറന്ന് കഴിക്കുകയോ കുടിക്കുകയോ ചെയ്താൽ ഉടൻ നിർത്തി ശേഷിച്ച ദിവസം വിട്ടുനിൽക്കുക. ആ ദിവസം ഖളാഅ് വീട്ടണം. മറവിക്ക് മാത്രം കഫ്ഫാറത്തില്ല.',
            'يفسد الصوم بالأكل والشرب والجماع وتعمد القيء وبدء الحيض أو النفاس. من أكل أو شرب ناسيًا في رمضان يكف عند التذكر ويمسك بقية اليوم ويقضيه ولا كفارة عليه للنسيان.',
          ),
        ],
      ],
      _School.hanbali => [
        [
          conditionsPrayer,
          t(
            'Begin with the opening takbeer standing if able. Recite Al-Fatihah when praying alone. Bow, rise upright, prostrate twice and sit between them, pausing calmly in order. Sit for the final tashahhud, recite it, send blessings on the Prophet ﷺ and give both Salams.\n\nWajib acts include transition takbeers, the prescribed words on rising, glorifying Allah once in each bow and prostration, asking forgiveness between prostrations and the first sitting and tashahhud.',
            'കഴിയുമെങ്കിൽ നിന്ന് തക്ബീർ ചൊല്ലുക. ഒറ്റയ്ക്ക് ഫാതിഹ ഓതുക. റുകൂഅ്, നിവരൽ, രണ്ട് സുജൂദ്, ഇടയിലെ ഇരുത്തം എന്നിവ ക്രമത്തിലും അടക്കത്തോടെയും നിർവഹിക്കുക. അവസാന ഇരുത്തത്തിൽ തശഹ്ഹുദും നബി ﷺ യുടെ മേൽ സ്വലാത്തും രണ്ട് സലാമും ചൊല്ലുക.\n\nനില മാറുമ്പോഴുള്ള തക്ബീറുകൾ, ഉയരുമ്പോഴുള്ള ദിക്ർ, റുകൂഇലും സുജൂദിലും ഓരോ തസ്ബീഹ്, ഇടയിൽ പാപമോചനം തേടൽ, ആദ്യ ഇരുത്തവും തശഹ്ഹുദും വാജിബാണ്.',
            'كبّر للإحرام قائمًا إن استطعت واقرأ الفاتحة للمنفرد واركع واعتدل واسجد مرتين واجلس بينهما بالترتيب والطمأنينة. اجلس للتشهد الأخير واقرأه وصلّ على النبي ﷺ وسلّم تسليمتين.\n\nمن الواجبات تكبيرات الانتقال والتسميع والتحميد للمنفرد والتسبيح مرة في الركوع والسجود وقول رب اغفر لي بين السجدتين والتشهد الأول والجلوس له.',
          ),
          t(
            'Raise the hands at the opening, before bowing and on rising. Recite the opening dua, another surah after Al-Fatihah in the first two units and additional tasbeeh beyond the first in bowing and prostration.',
            'തുടക്കത്തിലും റുകൂഇന് മുമ്പും ഉയരുമ്പോഴും കൈ ഉയർത്തുക. പ്രാരംഭ ദുആയും ആദ്യ രണ്ട് റക്അത്തിൽ ഫാതിഹയ്ക്ക് ശേഷം സൂറത്തും ഓതുക. റുകൂഇലും സുജൂദിലും ആദ്യ തസ്ബീഹിന് പുറമെ കൂടുതൽ ചൊല്ലുക.',
            'رفع اليدين عند الإحرام والركوع والرفع منه ودعاء الاستفتاح وقراءة سورة بعد الفاتحة في الأوليين والزيادة على تسبيحة في الركوع والسجود.',
          ),
          t(
            'Examples include losing purity, deliberately leaving a Wajib act, ordinary intentional speech, eating, drinking, turning away from Qibla without excuse and excessive continuous unrelated movements. Forgetting a Wajib calls for Sujood Sahw. A missing pillar must be corrected.',
            'ശുദ്ധി നഷ്ടപ്പെടൽ, വാജിബ് മനപ്പൂർവം വിടൽ, മനപ്പൂർവം സംസാരിക്കൽ, തിന്നൽ, കുടിക്കൽ, കാരണമില്ലാതെ ഖിബ്‌ലയിൽ നിന്ന് തിരിയൽ, തുടർച്ചയായ വലിയ അനാവശ്യ ചലനങ്ങൾ എന്നിവ നമസ്കാരം മുറിക്കും. വാജിബ് മറന്നാൽ സഹ്‌വിന്റെ സുജൂദ് ചെയ്യണം. വിട്ട റുക്ന് തിരുത്തണം.',
            'من المبطلات الحدث وترك واجب عمدًا وتعمد الكلام والأكل والشرب والانحراف عن القبلة بلا عذر والحركة الكثيرة المتوالية لغير الصلاة. يجبر نسيان الواجب بسجود السهو ويجب تدارك الركن المتروك.',
          ),
        ],
        [
          '$conditionsWudu\n\n${t('Intention is a condition. Say Bismillāh when you remember.', 'നിയ്യത്ത് ശർത്വാണ്. ഓർമയുള്ളപ്പോൾ ബിസ്മില്ലാഹ് ചൊല്ലണം.', 'النية شرط والتسمية واجبة مع الذكر.')}',
          t(
            'Wash the face including the mouth and nose, wash hands and arms through the elbows, wipe the entire head including ears, wash the feet through the ankles, maintain order and continue without a long interruption.',
            'വായും മൂക്കും ഉൾപ്പെടെ മുഖം കഴുകുക. കൈമുട്ടുകൾ ഉൾപ്പെടെ കൈകൾ കഴുകുക. ചെവികൾ ഉൾപ്പെടെ തല മുഴുവനും തടവുക. ഞെരിയാണി ഉൾപ്പെടെ കാലുകൾ കഴുകുക. ക്രമവും തുടർച്ചയും പാലിക്കുക.',
            'غسل الوجه ومنه الفم والأنف واليدين مع المرفقين ومسح جميع الرأس ومنه الأذنان وغسل الرجلين مع الكعبين والترتيب والموالاة.',
          ),
          t(
            'Use the siwak, begin the washed limbs with the right, wash three times and work water between the fingers and toes. Wipe the head once.',
            'മിസ്‌വാക്ക് ഉപയോഗിക്കുക. വലതുവശത്ത് നിന്ന് തുടങ്ങുക. മൂന്ന് തവണ കഴുകുക. കൈകാൽ വിരലുകൾക്കിടയിൽ വെള്ളം എത്തിക്കുക. തല ഒരിക്കൽ തടവുക.',
            'السواك والتيامن وتثليث الغسل وتخليل أصابع اليدين والرجلين ومسح الرأس مرة واحدة.',
          ),
          t(
            'Examples include urine, stool, wind, loss of awareness, deep sleep, direct touching of the private parts, skin contact with the opposite sex with desire and eating camel meat.',
            'മൂത്രം, മലം, കാറ്റ്, ബോധക്ഷയം, ഗാഢനിദ്ര, ഗുഹ്യഭാഗം നേരിട്ട് കൈകൊണ്ട് തൊടൽ, വികാരത്തോടെ എതിർലിംഗത്തിൽപ്പെട്ടയാളുടെ തൊലി സ്പർശിക്കൽ, ഒട്ടകമാംസം കഴിക്കൽ എന്നിവ വുദൂ മുറിക്കും.',
            'من النواقض البول والغائط والريح وزوال العقل والنوم العميق ومس الفرج باليد بلا حائل ولمس بشرة الجنس الآخر بشهوة وأكل لحم الإبل.',
          ),
        ],
        [
          '$conditionsBath\n\n${t('Intend purification and say Bismillāh when you remember.', 'ശുദ്ധി കരുതുക. ഓർമയുള്ളപ്പോൾ ബിസ്മില്ലാഹ് ചൊല്ലണം.', 'انوِ الطهارة وسمّ الله مع الذكر.')}',
          t(
            'Wash the whole body including hair and roots, skin folds, mouth and nose. Ensure water reaches all external areas.',
            'മുടിയും വേരുകളും തൊലിയുടെ മടക്കുകളും വായും മൂക്കും ഉൾപ്പെടെ ശരീരം മുഴുവൻ കഴുകുക. എല്ലാ പുറംഭാഗത്തും വെള്ളം എത്തിക്കുക.',
            'عمّم البدن بالماء بما في ذلك الشعر وأصوله وثنايا الجلد والفم والأنف. تأكد من وصول الماء إلى جميع الظاهر.',
          ),
          t(
            'Wash the hands and private parts, perform Wudu, work water into the roots, pour over the head three times and begin with the right side of the body.',
            'കൈകളും സ്വകാര്യഭാഗങ്ങളും കഴുകി വുദൂ ചെയ്യുക. മുടിവേരുകളിൽ വെള്ളമെത്തിച്ച് തലയിൽ മൂന്നു തവണ ഒഴിക്കുക. ശരീരത്തിന്റെ വലതുവശം മുതൽ തുടങ്ങുക.',
            'اغسل اليدين والفرج وتوضأ وخلل أصول الشعر وصب الماء على الرأس ثلاثًا وابدأ بشقك الأيمن.',
          ),
          '$bathInvalid\n\n${t('A missed mouth or nose rinse must be completed.', 'വായോ മൂക്കോ കഴുകാൻ വിട്ടാൽ അത് പൂർത്തിയാക്കണം.', 'من ترك المضمضة أو الاستنشاق فعليه إتمام ما ترك.')}',
        ],
        [
          conditionsFast,
          fastDaily,
          fastingSunnah,
          '$fastInvalid\n\n${t('In the traditional Hanbali ruling, wet cupping that draws blood also breaks the fast for the person receiving it and the practitioner.', 'പ്രസിദ്ധ ഹൻബലി വിധിയിൽ രക്തം പുറത്തുവരുന്ന ഹിജാമ ചെയ്താലും ചെയ്യിച്ചാലും നോമ്പ് മുറിയും.', 'في المشهور من المذهب يفسد صوم الحاجم والمحجوم إذا ظهر الدم بالحجامة.')}',
        ],
      ],
    };
  }
}
