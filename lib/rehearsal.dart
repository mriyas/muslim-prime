part of 'daily.dart';

int? _verseId(String value) {
  final parts = normalized(value).split(':');
  if (parts.length != 2) return null;
  final s = int.tryParse(parts.first.trim()) ?? 0,
      a = int.tryParse(parts.last.trim()) ?? 0;
  if (s < 1 || s > 114 || a < 1 || a > surahStarts[s] - surahStarts[s - 1]) {
    return null;
  }
  return surahStarts[s - 1] + a - 1;
}

class _Rehearsal extends StatefulWidget {
  final _AcademyState hub;
  final int? start;
  final PhoneSession? session;
  const _Rehearsal(this.hub, this.start, {this.session});
  @override
  State<_Rehearsal> createState() => _RehearsalState();
}

class _RehearsalState extends State<_Rehearsal> {
  _AcademyState get h => widget.hub;
  late int id = widget.start ?? 1;
  late final keyField = TextEditingController(text: reference(id));
  late final phones = widget.session ?? PhoneSession();
  final files = Recitations();
  AudioPlayer? player;
  bool detailed = true;
  bool playing = false, recording = false, working = false;
  int generation = 0, offset = 0, manualJump = 0;
  List<String> heard = [];
  String? error;
  bool get busy => recording || working || playing;
  Future<Passage?> load(int n) async =>
      (await h.home.widget.corpus?.ref(surah(n), ayah(n)))?.firstOrNull;
  late Future<Passage?> verse = load(id);
  void move(int? target) {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (target == null) {
      setState(
        () => error = h.t(
          'Enter a valid reference such as 1:2',
          '1:2 പോലെ ശരിയായ നമ്പർ നൽകുക',
          'أدخل مرجعًا صحيحًا مثل 1:2',
        ),
      );
      return;
    }
    setState(() {
      manualJump++;
      id = target;
      keyField.text = reference(id);
      offset = 0;
      heard = [];
      error = null;
      verse = load(id);
    });
    h.prefs.setInt('mentor.verse', id);
  }

  Future<void> listen() async {
    if (playing) {
      generation++;
      player?.stop();
      setState(() => playing = false);
      return;
    }
    final token = ++generation;
    setState(() {
      playing = true;
      error = null;
    });
    try {
      h.home.widget.stop();
      if (files.root == null) await files.init();
      if (!mounted || generation != token) return;
      final audio = player ??= AudioPlayer();
      await audio
          .setAudioSource(
            AudioSource.uri(files.source(h.prefs.getInt('q.voice') ?? 0, id)),
          )
          .timeout(const Duration(seconds: 18));
      if (!mounted || generation != token) return;
      await audio.play();
    } catch (_) {
      if (mounted && generation == token) {
        error = h.t(
          'Download this surah in Quran or connect to play.',
          'സൂറ ഡൗൺലോഡ് ചെയ്യുക അല്ലെങ്കിൽ ഇന്റർനെറ്റ് ഉപയോഗിക്കുക.',
          'نزّل السورة أو اتصل بالإنترنت.',
        );
      }
    } finally {
      if (mounted && generation == token) setState(() => playing = false);
    }
  }

  Future<void> record(List<String> words) async {
    final t = h.t;
    if (recording) {
      setState(() {
        recording = false;
        working = true;
      });
      h.home.widget.stop();
      return;
    }
    final path = h.home.widget.voicePath?.call();
    if (path == null) {
      setState(
        () => error = t(
          'Finish any active question and check the Whisper download in Ask AI.',
          'ചോദ്യം പൂർത്തിയാക്കി Ask AI ൽ Whisper ഡൗൺലോഡ് പരിശോധിക്കുക.',
          'أنه سؤالك وتحقق من تحميل Whisper في المساعد.',
        ),
      );
      return;
    }
    setState(() {
      working = true;
      heard = [];
      error = null;
    });
    try {
      final ok = await speech.invokeMethod<bool>('permission');
      if (!mounted) return;
      if (ok != true) {
        error = t(
          'Microphone permission needed',
          'മൈക്ക് അനുമതി വേണം',
          'اسمح باستخدام الميكروفون',
        );
        return;
      }
      setState(() {
        working = false;
        recording = true;
      });
      final text = await speech.invokeMethod<String>('listen', {
        'path': path,
        'lang': 'ar',
      });
      if (!mounted) return;
      heard = spokenWords(text ?? '');
      if (heard.isEmpty) throw const FormatException();
      final check = compareWords(words, heard);
      h.prefs.setInt('mentor.verse', id);
      if (check.matched.length != words.length || check.extra.isNotEmpty) {
        h.prefs.setInt('mentor.retry', id);
        h.prefs.setInt('mentor.retryOffset', offset);
      } else if (h.prefs.getInt('mentor.retry') == id &&
          h.prefs.getInt('mentor.retryOffset') == offset) {
        h.prefs.remove('mentor.retry');
        h.prefs.remove('mentor.retryOffset');
      }
    } catch (_) {
      if (mounted) {
        error = t(
          'No clear Arabic transcript. Try again in a quiet place.',
          'വ്യക്തമായി കേട്ടില്ല. ശാന്തമായ സ്ഥലത്ത് ആവർത്തിക്കുക.',
          'لم يظهر نص عربي واضح. حاول مجددًا في مكان هادئ.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          recording = false;
          working = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    if (h.prefs.getInt('mentor.retry') == id) {
      offset = h.prefs.getInt('mentor.retryOffset') ?? 0;
    }
  }

  @override
  void dispose() {
    generation++;
    if (recording) h.home.widget.stop();
    player?.dispose();
    if (widget.session == null) phones.dispose();
    files.dispose();
    keyField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = h.t;
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: busy || id == 1 ? null : () => move(id - 1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextField(
                enabled: !busy,
                controller: keyField,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.go,
                onSubmitted: (v) => move(_verseId(v)),
                decoration: InputDecoration(
                  labelText: t(
                    'Surah : Ayah',
                    'സൂറ : ആയത്ത്',
                    'السورة : الآية',
                  ),
                  suffixIcon: IconButton(
                    onPressed: busy
                        ? null
                        : () => move(_verseId(keyField.text)),
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: busy || id == 6236 ? null : () => move(id + 1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        gap,
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final mode in [true, false])
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(
                  mode ? Icons.graphic_eq : Icons.short_text,
                  size: 18,
                ),
                label: Text(
                  mode
                      ? t('Tajweed', 'തജ്‌വീദ്', 'التجويد')
                      : t('Transcript', 'വാക്കുകൾ', 'النص'),
                ),
                selected: mode == detailed,
                onSelected: busy
                    ? null
                    : (_) {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          detailed = mode;
                          heard = [];
                          error = null;
                        });
                      },
              ),
          ],
        ),
        gap,
        if (detailed && error != null) Text(error!),
      ],
    );
    if (detailed) {
      return FutureBuilder<Passage?>(
        key: ValueKey(manualJump),
        future: verse,
        builder: (context, s) {
          if (s.data == null) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                controls,
                if (s.connectionState != ConnectionState.done)
                  const LinearProgressIndicator()
                else
                  Text(
                    t(
                      'Library unavailable',
                      'ശേഖരം ലഭ്യമല്ല',
                      'المكتبة غير متاحة',
                    ),
                  ),
              ],
            );
          }
          return Coach(
            s.data!,
            h.lang,
            h.prefs,
            start: offset,
            session: phones,
            corpus: h.home.widget.corpus,
            onAdvanced: (passage) {
              if (!mounted) return;
              setState(() {
                id = passage.id;
                keyField.text = reference(id);
                offset = 0;
                error = null;
                heard = [];
                verse = Future.value(passage);
              });
            },
            controls: controls,
            onOffset: (v) => offset = v,
            onAsk: () => h.askVerse(id),
          );
        },
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        controls,
        FutureBuilder<Passage?>(
          key: ValueKey(id),
          future: verse,
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (s.data == null) {
              return Text(
                t('Library unavailable', 'ശേഖരം ലഭ്യമല്ല', 'المكتبة غير متاحة'),
              );
            }
            final all = spokenWords(s.data!.text(2));
            final words = all.skip(offset).take(8).toList();
            final check = compareWords(words, heard);
            final last = offset + words.length >= all.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                h.home._banner(
                  '${reference(id)}  ·  ${offset ~/ 8 + 1} / ${(all.length + 7) ~/ 8}',
                  surahTitles[surah(id) - 1],
                  t(
                    'Listen to the full ayah. Recite just the words below, then pause.',
                    'ആയത്ത് കേൾക്കുക. താഴെയുള്ള വാക്കുകൾ മാത്രം ഓതി നിർത്തുക.',
                    'استمع إلى الآية ثم اتل الكلمات أدناه فقط وتوقف.',
                  ),
                  emblem: Icons.graphic_eq_rounded,
                ),
                gap,
                h.panel([
                  Wrap(
                    textDirection: TextDirection.rtl,
                    alignment: WrapAlignment.center,
                    spacing: 5,
                    runSpacing: 6,
                    children: [
                      for (final (i, word) in words.indexed)
                        Container(
                          decoration: BoxDecoration(
                            color: heard.isEmpty
                                ? paper
                                : check.matched.contains(i)
                                ? _tints[1]
                                : _tints[0],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          child: ArabicPassage(
                            word,
                            selectable: false,
                            style: const TextStyle(
                              fontSize: 29,
                              height: 2.1,
                              color: ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                  gap,
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: recording || working ? null : listen,
                        icon: Icon(playing ? Icons.stop : Icons.headphones),
                        label: Text(
                          playing
                              ? t('Stop', 'നിർത്തുക', 'إيقاف')
                              : t('Listen', 'കേൾക്കുക', 'استمع'),
                        ),
                      ),
                      h.home._button(
                        recording
                            ? t('Finish', 'നിർത്തുക', 'إنهاء')
                            : t('Recite', 'ഓതുക', 'اتل'),
                        recording ? Icons.stop_circle : Icons.mic_rounded,
                        playing || working ? null : () => record(words),
                      ),
                    ],
                  ),
                  if (recording || working) ...[
                    gap,
                    const LinearProgressIndicator(),
                    Text(
                      recording
                          ? t(
                              'Listening · up to 25 seconds',
                              'കേൾക്കുന്നു · 25 സെക്കൻഡ്',
                              'أستمع · حتى ٢٥ ثانية',
                            )
                          : t('Please wait…', 'കാത്തിരിക്കൂ…', 'انتظر…'),
                    ),
                  ],
                  if (error != null) ...[
                    gap,
                    Text(
                      error!,
                      style: const TextStyle(color: Color(0xff9c4220)),
                    ),
                  ],
                  if (heard.isNotEmpty) ...[
                    gap,
                    h.meter(check.matched.length / words.length),
                    gap,
                    Text(
                      '${check.matched.length} / ${words.length}  ·  ${t("Words matched", "പൊരുത്തമുള്ള വാക്കുകൾ", "كلمات متطابقة")}',
                      style: titleStyle,
                    ),
                    if (check.matched.length < words.length)
                      Text(
                        t(
                          'Repeat the words in gold.',
                          'സ്വർണ നിറത്തിലുള്ള വാക്കുകൾ ആവർത്തിക്കുക.',
                          'كرر الكلمات الذهبية.',
                        ),
                      ),
                    Text(t('Speech transcript', 'കേട്ടത്', 'النص المسموع')),
                    ArabicPassage(heard.join(' ')),
                    if (check.extra.isNotEmpty) ...[
                      Text(
                        t(
                          'Unmatched transcript words',
                          'പൊരുത്തമില്ലാത്തവ',
                          'كلمات لم تتطابق',
                        ),
                      ),
                      ArabicPassage(check.extra.map((i) => heard[i]).join(' ')),
                    ],
                  ],
                  if (all.length > 8)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        for (final step in [-8, 8])
                          TextButton(
                            onPressed: busy || (step < 0 ? offset == 0 : last)
                                ? null
                                : () => setState(() {
                                    offset += step;
                                    heard = [];
                                    error = null;
                                  }),
                            child: Text(
                              step < 0
                                  ? t(
                                      'Previous part',
                                      'മുമ്പത്തെ ഭാഗം',
                                      'الجزء السابق',
                                    )
                                  : t(
                                      'Next part',
                                      'അടുത്ത ഭാഗം',
                                      'الجزء التالي',
                                    ),
                            ),
                          ),
                      ],
                    ),
                ]),
                gap,
                h.hint(
                  t(
                    'Whisper can miss words. This compares transcript order only. Ask a teacher to assess Tajweed and pronunciation.',
                    'Whisper വാക്കുകൾ തെറ്റിക്കാം. ക്രമം മാത്രം പരിശോധിക്കുന്നു. തജ്‌വീദും ഉച്ചാരണവും അധ്യാപകനോട് പരിശോധിക്കുക.',
                    'قد يخطئ Whisper في الكلمات. المقارنة لترتيب الكلمات فقط. راجع التجويد والنطق مع معلم.',
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => h.askVerse(id),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(
                    t('Ask about ayah', 'ആയത്ത് ചോദിക്കുക', 'اسأل عن الآية'),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
