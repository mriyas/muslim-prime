part of 'daily.dart';

typedef _School = WorshipSchool;

class _Instruction {
  final String title, body;
  final int? illustration;
  final String? arabic, reading;
  final int? chapter;
  const _Instruction(
    this.title,
    this.body, {
    this.illustration,
    this.arabic,
    this.reading,
    this.chapter,
  });
}

// Each sheet contains two rows of three square illustrations.
Widget _figure(int index, double size) => SizedBox.square(
  dimension: size,
  child: index == 12
      ? Image.asset('assets/worship/qunoot.png', excludeFromSemantics: true)
      : ClipRect(
          child: OverflowBox(
            alignment: Alignment((index % 3) - 1.0, index % 6 < 3 ? -1 : 1),
            minWidth: size * 3,
            maxWidth: size * 3,
            minHeight: size * 2,
            maxHeight: size * 2,
            child: Image.asset(
              'assets/worship/${index < 6 ? 'salah' : 'wudu'}.png',
              excludeFromSemantics: true,
            ),
          ),
        ),
);

extension _Worship on _AcademyState {
  String get guideTitle =>
      t('Namaz & purification', 'നമസ്കാരവും ശുദ്ധിയും', 'الصلاة والطهارة');
  String schoolName(_School school) => switch (school) {
    _School.general => t('Overview', 'പൊതുവിവരം', 'نظرة عامة'),
    _School.shafii => t('Shafi‘i', 'ശാഫിഈ', 'الشافعي'),
    _School.hanafi => t('Hanafi', 'ഹനഫി', 'الحنفي'),
    _School.maliki => t('Maliki', 'മാലികി', 'المالكي'),
    _School.hanbali => t('Hanbali', 'ഹൻബലി', 'الحنبلي'),
  };
  Widget worshipEntry() => home.panel(
    ListTile(
      leading: _figure(2, 52),
      title: Text(guideTitle, style: titleStyle),
      subtitle: Text(
        t(
          'Prayer types · Fiqh · Fasting',
          'നമസ്കാരങ്ങൾ · ഫിഖ്ഹ് · നോമ്പ്',
          'أنواع الصلاة · الفقه · الصيام',
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        var school = _School.values.firstWhere(
          (s) => s.name == prefs.getString('worship.school'),
          orElse: () => _School.general,
        );
        home.page(
          guideTitle,
          (_) => StatefulBuilder(
            builder: (context, update) {
              Widget link(
                String name,
                int art,
                List<_Instruction> steps,
                String sources,
              ) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: home.panel(
                  ListTile(
                    leading: _figure(art, 54),
                    title: Text(name, style: titleStyle),
                    subtitle: Text(
                      '${steps.length} ${t("steps", "ഘട്ടങ്ങൾ", "خطوات")}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openGuide(name, steps, sources),
                  ),
                ),
              );
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  panel([
                    Text(
                      t(
                        'Imam · Optional',
                        'ഇമാം · ഐച്ഛികം',
                        'الإمام · اختياري',
                      ),
                      style: titleStyle,
                    ),
                    DropdownButton<_School>(
                      value: school,
                      isExpanded: true,
                      items: [
                        for (final s in _School.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(schoolName(s)),
                          ),
                      ],
                      onChanged: (s) {
                        if (s == null) return;
                        update(() => school = s);
                        prefs.setString('worship.school', s.name);
                      },
                    ),
                  ]),
                  gap,
                  text(
                    t(
                      'Study examples awaiting scholarly review. Ask a qualified teacher about differences and personal circumstances.',
                      'പണ്ഡിത പരിശോധന പൂർത്തിയായിട്ടില്ല. അഭിപ്രായ വ്യത്യാസങ്ങളും സ്വന്തം സാഹചര്യങ്ങളും പണ്ഡിതനോട് ചോദിക്കുക.',
                      'أمثلة تعليمية بانتظار المراجعة العلمية. اسأل أهل العلم عن الخلاف وحالتك الخاصة.',
                    ),
                  ),
                  gap,
                  studyLink(
                    Icons.menu_book_rounded,
                    fiqhTitle,
                    () => openFiqh(school),
                  ),
                  const SizedBox(height: 8),
                  studyLink(
                    Icons.mosque_outlined,
                    prayerTypesTitle,
                    () => openPrayerTypes(school),
                  ),
                  const SizedBox(height: 8),
                  prayerHelpLink(school),
                  gap,
                  heading(
                    t(
                      'Daily prayers',
                      'അഞ്ചു നേരത്തെ നമസ്കാരം',
                      'الصلوات الخمس',
                    ),
                  ),
                  gap,
                  for (final (i, id) in obligations.indexed)
                    link(
                      '${prayerNames[lang][id]} · ${DailyFard.values[i].units}',
                      i,
                      prayerSteps(
                        DailyFard.values[i].units,
                        fajr: id == 0,
                        school: school,
                      ),
                      'Quran 4:103 · 2:144 · Bukhari 735, 756, 757, 812, 831, 3370 · Muslim 772, 582, 591 · Quran 2:201 · Abu Dawud 775 · ${schoolReference(school)}${id == 0 ? ' · Abu Dawud 1425 · al-Nawawi, al-Majmuʿ (Qunut)' : ''}',
                    ),
                  link(
                    t('Janazah', 'ജനാസ', 'صلاة الجنازة'),
                    1,
                    funeralSteps(school),
                    'Bukhari 1333, 1335 · Muslim 963a · ${schoolReference(school)}',
                  ),
                  gap,
                  heading(t('Purification', 'ശുദ്ധി', 'الطهارة')),
                  gap,
                  link(
                    t('Wudu', 'വുദൂ', 'الوضوء'),
                    6,
                    wuduSteps(school),
                    'Quran 5:6 · Bukhari 159, 185 · Kuwaiti Fiqh Encyclopedia, Wudu’',
                  ),
                  link(
                    t('Ghusl', 'കുളി', 'الغسل'),
                    9,
                    ghuslSteps(),
                    'Quran 5:6 · Bukhari 248, 249, 320',
                  ),
                  link(
                    t('Tayammum', 'തയമ്മും', 'التيمم'),
                    11,
                    drySteps(school),
                    'Quran 5:6 · Bukhari 338 · Kuwaiti Fiqh Encyclopedia 22, Rusgh',
                  ),
                ],
              );
            },
          ),
        );
      },
    ),
  );

  void openGuide(
    String title,
    List<_Instruction> steps,
    String sources, {
    _School? school,
  }) {
    int i = 0;
    home.page(
      title,
      (_) => StatefulBuilder(
        builder: (context, update) {
          final step = steps[i];
          final chapter = step.chapter;
          final last = i == steps.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      '${i + 1} / ${steps.length}',
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: meter((i + 1) / steps.length)),
                    IconButton(
                      icon: const Icon(Icons.format_list_numbered),
                      tooltip: t('Steps', 'ഘട്ടങ്ങൾ', 'الخطوات'),
                      onPressed: () async {
                        final selected = await showModalBottomSheet<int>(
                          context: context,
                          useSafeArea: true,
                          builder: (c) => Directionality(
                            textDirection: home.dir,
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                for (final (n, item) in steps.indexed)
                                  ListTile(
                                    selected: n == i,
                                    leading: Text('${n + 1}'),
                                    title: Text(item.title),
                                    onTap: () => Navigator.pop(c, n),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (context.mounted && selected != null) {
                          update(() => i = selected);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  key: ValueKey(i),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    panel([
                      if (school != null)
                        Text(
                          schoolName(school),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: muted,
                          ),
                        ),
                      if (step.illustration case final art?)
                        Center(
                          child: _figure(
                            art,
                            math.min(
                              206.0,
                              MediaQuery.sizeOf(context).width * .52,
                            ),
                          ),
                        ),
                      gap,
                      heading(step.title),
                      gap,
                      text(step.body),
                      if (step.arabic case final line?) ...[
                        gap,
                        Text(
                          line,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            height: 1.8,
                            color: pine,
                          ),
                        ),
                      ],
                      if (lang != 2 && step.reading != null) ...[
                        gap,
                        text(step.reading!),
                      ],
                      if (chapter != null) ...[
                        gap,
                        OutlinedButton.icon(
                          onPressed: () => home.detail(
                            step.title,
                            (chapter, 1),
                            0,
                            '',
                            end: chapter == 1 ? 7 : 4,
                          ),
                          icon: const Icon(Icons.menu_book),
                          label: Text(
                            t('Read & listen', 'ഓതുക, കേൾക്കുക', 'اقرأ واستمع'),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => recite(surahStarts[chapter - 1]),
                          icon: const Icon(Icons.mic),
                          label: Text(reciteTitle),
                        ),
                      ],
                    ]),
                    gap,
                    Text(
                      sources,
                      style: const TextStyle(color: muted),
                      textDirection: TextDirection.ltr,
                    ),
                    gap,
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: t('Previous', 'മുമ്പത്തേത്', 'السابق'),
                      onPressed: i == 0 ? null : () => update(() => i--),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () =>
                            last ? Navigator.pop(context) : update(() => i++),
                        child: Text(
                          last
                              ? t('Finish', 'പൂർത്തിയാക്കുക', 'إنهاء')
                              : t('Next', 'അടുത്തത്', 'التالي'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
