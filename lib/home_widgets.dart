part of 'daily.dart';

const widgetBridge = MethodChannel('prime/widgets');

extension _HomeWidgets on _DailyState {
  String get widgetsTitle => ['Widgets', 'വിജറ്റുകൾ', 'الأدوات'][lang];
  String get playTitle =>
      ['Play Quran', 'ഖുർആൻ കേൾക്കുക', 'تشغيل القرآن'][lang];
  String get ayahTitle => lang == 0 ? 'Today’s ayah' : strings.verseOfDay;
  Widget widgetCard() => _homeCard(
    palette: _TilePalette.sapphire,
    title: widgetsTitle,
    detail: '${strings.prayerTimes} · $playTitle · $ayahTitle',
    icon: Icons.widgets_outlined,
    tap: () => showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(title: Text(widgetsTitle, style: titleStyle)),
            for (final item in [
              ('prayer', strings.prayerTimes, Icons.mosque_outlined),
              ('quran', playTitle, Icons.play_circle_outline),
              ('ayah', ayahTitle, Icons.auto_stories_outlined),
            ])
              ListTile(
                leading: Icon(item.$3, color: pine),
                title: Text(item.$2),
                trailing: const Icon(Icons.add_circle_outline, color: pine),
                onTap: () async {
                  Navigator.pop(sheet);
                  bool pinned = false;
                  try {
                    pinned =
                        await widgetBridge.invokeMethod<bool>('pin', item.$1) ??
                        false;
                  } on PlatformException {
                    // Launchers can disable pinning.
                  }
                  if (mounted && !pinned) {
                    message(
                      [
                        'Long-press your home screen, then choose Widgets → Muslim Prime.',
                        'ഹോം സ്‌ക്രീനിൽ അമർത്തിപ്പിടിച്ച് വിജറ്റുകൾ → Muslim Prime തിരഞ്ഞെടുക്കുക.',
                        'اضغط مطولاً على الشاشة الرئيسية ثم اختر الأدوات ← Muslim Prime.',
                      ][lang],
                    );
                  }
                },
              ),
          ],
        ),
      ),
    ),
  );

  void refreshWidgets() {
    if (!widget.homeWidgets || prefs == null || widget.corpus == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      handleWidget();
      publishWidgets();
    });
  }

  Future<void> publishWidgets() async {
    final corpus = widget.corpus;
    if (corpus == null) return;
    final language = lang;
    try {
      final verses = await Future.wait(
        dailyAyahs.map((ref) async {
          final passage = (await corpus.ref(ref.$1, ref.$2)).first;
          final text = passage.text(language).split('\n\n').first;
          return {
            'ref': '${ref.$1}:${ref.$2}',
            'text': text.replaceAll(RegExp(r'\(\d+\)'), '').trim(),
          };
        }),
      );
      if (!mounted || language != lang) return;
      await widgetBridge.invokeMethod<void>('content', {
        'verses': jsonEncode(verses),
        'openPrime': strings.openPrime,
        'surahsLabel': strings.quranSurahs,
        'playLabel': playTitle,
        'ayahLabel': ayahTitle,
        'shareLabel': strings.quranShare,
      });
    } catch (error) {
      debugPrint('Widget update failed: $error');
    }
  }

  Future<void> handleWidget() async {
    if (prefs == null || widget.corpus == null || widget.recording) return;
    final target = await widgetBridge.invokeMethod<String>('take');
    if (!mounted || target == null || target == 'home') return;
    final ref = dailyAyahs
        .where(
          (r) =>
              target == 'share:${r.$1}:${r.$2}' ||
              target == 'read:${r.$1}:${r.$2}',
        )
        .firstOrNull;
    if (ref == null && target != 'prayer') {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    select(target == 'prayer' ? 1 : 0);
    if (target == 'prayer') {
      if (point == null) await configure();
    } else if (ref != null) {
      if (target.startsWith('share:')) {
        await shareAyah(ref);
      } else {
        await detail(strings.quran, ref, 0, '');
      }
    }
  }
}
