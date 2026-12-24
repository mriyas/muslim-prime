part of 'quran.dart';

const _brass = Color(0xff976926);

const opening = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

// Preserve the two connected readings with an initial shadda literally.
(String, String) splitOpening(Passage v) {
  final ar = v.text(2);
  if (v.number != 1 || v.chapter == 9) return ('', ar);
  if (v.chapter == 1) return (ar, '');
  final end = ar.indexOf(' ', ar.indexOf('ٱلرَّحِيمِ'));
  if (!ar.contains('ٱلرَّحِيمِ') || end < 0) return ('', ar);
  return (ar.substring(0, end), ar.substring(end + 1));
}

String eastern(int n) =>
    String.fromCharCodes('$n'.codeUnits.map((c) => c + 0x660 - 48));

// Direct glyphs match the fonts' surahNNN / juzNNN ligatures even when
// letter spacing or accessibility settings would disable Latin ligatures.
int headingCode(int n, String family) =>
    family == 'SurahNameV2' && n == 102 ? 0xe102 : 0xe000 + n;
Widget _label(String family, int n, String label, double size, double width) =>
    SizedBox(
      width: width,
      height: size * 1.48,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          String.fromCharCode(headingCode(n, family)),
          semanticsLabel: label,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: family,
            fontSize: size,
            height: 1.42,
            color: pine,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
Widget surahArt(int s, String family, double size, double width) =>
    _label(family, s, arabicTitles[s - 1], size, width);
Widget juzArt(int n) => _label('JuzName', n, 'الجزء $n', 22, 100);

Widget _rule({bool reverse = false}) => Expanded(
  child: Container(
    height: 1,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: const [Color(0x00b79552), Color(0xffb79552)],
        begin: reverse ? Alignment.centerRight : Alignment.centerLeft,
        end: reverse ? Alignment.centerLeft : Alignment.centerRight,
      ),
    ),
  ),
);
Widget surahBand(int s, bool pages) => Container(
  margin: const EdgeInsets.symmetric(vertical: 12),
  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: const Color(0xffe6d5ae)),
    gradient: const LinearGradient(
      colors: [Color(0xfffaf6e9), Color(0xfff5ebd5), Color(0xfffaf6e9)],
    ),
  ),
  child: Row(
    textDirection: TextDirection.ltr,
    children: [
      _rule(),
      const Text('  ✦', style: TextStyle(color: _brass)),
      Flexible(
        flex: 3,
        child: surahArt(s, pages ? 'SurahNameV4' : 'SurahNameV2', 36, 190),
      ),
      const Text('✦  ', style: TextStyle(color: _brass)),
      _rule(reverse: true),
    ],
  ),
);

Widget divisionMark(int quarter) {
  final hizb = quarter ~/ 4 + 1;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      textDirection: TextDirection.ltr,
      children: [
        _rule(),
        const SizedBox(width: 12),
        if (quarter % 8 == 0)
          juzArt(quarter ~/ 8 + 1)
        else if (quarter % 4 == 0)
          Semantics(
            label: 'الحزب $hizb',
            excludeSemantics: true,
            child: Row(
              children: [
                Text(
                  eastern(hizb),
                  style: const TextStyle(color: _brass, fontSize: 16),
                ),
                const Text(
                  ' \uf07e',
                  style: TextStyle(
                    fontFamily: 'Symbols',
                    fontSize: 26,
                    color: _brass,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            '۞',
            semanticsLabel: 'ربع الحزب',
            style: const TextStyle(
              fontFamily: 'QPCHafs',
              fontSize: 28,
              color: _brass,
            ),
          ),
        const SizedBox(width: 12),
        _rule(reverse: true),
      ],
    ),
  );
}

// Both fonts have large ascenders shared by unrelated calligraphic designs.
// Center only the selected glyph using its ink bounds in 2048-unit em space.
class _BasmalaPainter extends CustomPainter {
  final bool pages;
  const _BasmalaPainter(this.pages);
  @override
  void paint(Canvas canvas, Size box) {
    final width = pages ? 16582 : 11511;
    final height = pages ? 2133 : 2042;
    final scale = math.min(box.width / width, box.height / height);
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: pages ? '\uf023' : '\uf06c',
        style: TextStyle(
          fontFamily: pages ? 'Symbols' : 'BasmalahVer01',
          fontSize: 2048 * scale,
          color: ink,
        ),
      ),
    )..layout();
    final baseline = glyph.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    glyph.paint(
      canvas,
      Offset(
        (box.width - width * scale) / 2 - 6 * scale,
        (box.height - height * scale) / 2 +
            (pages ? 1627 : 1542) * scale -
            baseline,
      ),
    );
    glyph.dispose();
  }

  @override
  bool shouldRepaint(_BasmalaPainter old) => old.pages != pages;
}

Widget _opening(String text, bool pages, double size) {
  if (text != opening) {
    return Text(
      text,
      style: amiri.copyWith(fontFamily: 'QPCHafs', fontSize: size),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
    );
  }
  return Semantics(
    label: text,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: CustomPaint(
        painter: _BasmalaPainter(pages),
        size: Size(size * (pages ? 8.4 : 7.7), size * 1.42),
      ),
    ),
  );
}

Widget _number(int n, double size) => Text(
  eastern(n),
  semanticsLabel: 'آية $n',
  textDirection: TextDirection.ltr,
  style: TextStyle(
    fontFamily: 'QPCHafs',
    letterSpacing: 0,
    fontSize: size * 1.06,
    height: 1.25,
    color: _brass,
  ),
);

Widget verseArt(Passage v, String font, double size, bool pages) {
  final (intro, body) = splitOpening(v);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (intro.isNotEmpty)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          textDirection: TextDirection.rtl,
          children: [
            Flexible(child: _opening(intro, pages, size)),
            if (body.isEmpty) ...[
              const SizedBox(width: 8),
              _number(v.number, size),
            ],
          ],
        ),
      if (body.isNotEmpty)
        Text.rich(
          TextSpan(children: [..._ayahSpans(v, body, font, size)]),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: amiri.copyWith(
            fontFamily: font,
            fontSize: size,
            letterSpacing: 0,
          ),
        ),
    ],
  );
}

List<TextSpan> _ayahSpans(Passage v, String body, String font, double size) => [
  ...readingSpans(font, body),
  if (sajdaVerses.contains(v.id))
    const TextSpan(
      text: ' ۩',
      semanticsLabel: ' سجدة',
      style: TextStyle(fontFamily: 'QPCHafs', color: _brass),
    ),
  TextSpan(
    text: '\u00a0\u2060${eastern(v.number)}',
    semanticsLabel: ' آية ${v.number}',
    style: TextStyle(
      fontFamily: 'QPCHafs',
      letterSpacing: 0,
      color: _brass,
      fontSize: size * 1.06,
    ),
  ),
];
