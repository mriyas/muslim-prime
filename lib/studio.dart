part of 'main.dart';

class _Intro extends StatelessWidget {
  final String title, subtitle, status;
  const _Intro(this.title, this.subtitle, this.status);
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(26)),
    child: PatternBanner(
      child: Padding(
        padding: const EdgeInsets.all(21),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.offline_pin_outlined, color: gold, size: 17),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    status,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: gold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 19),
            Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -.6,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                height: 1.5,
                fontSize: 15,
                color: Color(0xffd6eee5),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Question extends StatelessWidget {
  final String text;
  const _Question(this.text);
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Container(
      margin: const EdgeInsetsDirectional.only(start: 30, bottom: 14, top: 6),
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
      decoration: const BoxDecoration(
        color: pine,
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(21),
          topEnd: Radius.circular(21),
          bottomStart: Radius.circular(21),
          bottomEnd: Radius.circular(4),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.45),
      ),
    ),
  );
}

class _Working extends StatelessWidget {
  final String text;
  const _Working(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 15),
    child: Column(
      children: [
        Text(text, style: const TextStyle(color: pine)),
        const SizedBox(height: 10),
        const LinearProgressIndicator(minHeight: 2),
      ],
    ),
  );
}

/// A separate conversation keeps the library search and reading position intact.
class _PassageDesk extends StatefulWidget {
  final _HomeState host;
  final Passage source;
  const _PassageDesk(this.host, this.source);
  @override
  State<_PassageDesk> createState() => _PassageDeskState();
}

class _PassageDeskState extends State<_PassageDesk> {
  final field = TextEditingController();
  final scroll = ScrollController();
  final turns = <(String, Grounded?)>[];
  String? pending;
  _HomeState get host => widget.host;
  Passage get source => widget.source;
  @override
  void dispose() {
    field.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> ask(String question, {bool spoken = false}) async {
    if (!mounted ||
        host.busy ||
        question.trim().isEmpty ||
        host.modelPath == null ||
        !host.enabled) {
      return;
    }
    FocusScope.of(context).unfocus();
    field.clear();
    host.update(() => host.busy = true);
    setState(() => pending = question.trim());
    scroll.jumpTo(0);
    Grounded? answer;
    try {
      answer = await generate(host.modelPath!, pending!, [source], host.lang);
    } catch (e) {
      debugPrint('Passage generation unavailable: $e');
    } finally {
      if (host.mounted) host.update(() => host.busy = false);
    }
    if (!mounted) return;
    setState(() {
      turns.insert(0, (pending!, answer));
      if (turns.length > 8) turns.removeLast();
      pending = null;
    });
    if (spoken && ModalRoute.of(context)?.isCurrent == true) {
      await host.speak(answer?.explanation ?? host.noEvidence, host.lang);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: host.changes,
    builder: (context, _, child) {
      final t = host.t;
      final lang = host.lang;
      final available = host.modelPath != null && host.enabled;
      return Directionality(
        textDirection: lang == 2 ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: Text(source.label, style: titleStyle),
            actions: [
              IconButton(
                icon: const Icon(Icons.stop_circle_outlined),
                onPressed: host.stop,
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Column(
                  children: [
                    if (available)
                      host.composer(
                        field,
                        () => ask(field.text),
                        onHeard: (q) => ask(q, spoken: true),
                      ),
                    Expanded(
                      child: ListView(
                        controller: scroll,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        children: [
                          if (turns.isEmpty && pending == null) ...[
                            _Intro(
                              t(
                                'Ask about this text',
                                'ഈ ഭാഗത്തെക്കുറിച്ച് ചോദിക്കൂ',
                                'اسأل عن هذا النص',
                              ),
                              t(
                                'Each question uses only the passage below.',
                                'ഈ ഭാഗത്തെ മാത്രം അടിസ്ഥാനമാക്കി മറുപടി നൽകും.',
                                'تستند كل إجابة إلى النص أدناه فقط.',
                              ),
                              host.statusLabel,
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (!available) host.modelControls(),
                          if (pending != null) ...[
                            _Question(pending!),
                            _Working(
                              t(
                                'Reading the passage…',
                                'വായിക്കുന്നു…',
                                'جارٍ قراءة النص…',
                              ),
                            ),
                          ],
                          if (turns.isNotEmpty) turn(turns.first),
                          if (available)
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final prompt in [
                                  t(
                                    'What does this mean?',
                                    'ഇതിന്റെ അർത്ഥമെന്താണ്?',
                                    'ما معنى هذا النص؟',
                                  ),
                                  t(
                                    'What is the main lesson?',
                                    'പ്രധാന പാഠം എന്താണ്?',
                                    'ما الدرس الأساسي؟',
                                  ),
                                ])
                                  ActionChip(
                                    label: Text(prompt),
                                    onPressed: host.busy
                                        ? null
                                        : () => ask(prompt),
                                  ),
                              ],
                            ),
                          PassageView(source, lang, host.speak, expanded: true),
                          if (turns.length > 1)
                            ExpansionTile(
                              title: Text(
                                t(
                                  'Earlier questions',
                                  'മുൻ ചോദ്യങ്ങൾ',
                                  'الأسئلة السابقة',
                                ),
                              ),
                              children: [
                                for (final entry in turns.skip(1)) turn(entry),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget turn((String, Grounded?) entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Question(entry.$1),
      if (entry.$2 != null)
        host.answer(entry.$2!, source, pinned: true)
      else
        host.paragraph(host.noEvidence),
      const SizedBox(height: 12),
    ],
  );
}
