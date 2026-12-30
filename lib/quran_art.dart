part of 'quran.dart';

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

Widget surahArt(
  BuildContext context,
  int s,
  String family,
  double size,
  double width,
) => quranHeading(
  family,
  s,
  arabicTitles[s - 1],
  size,
  width,
  context.colors.primary,
);
Widget juzArt(BuildContext context, int n) =>
    quranHeading('JuzName', n, 'الجزء $n', 22, 100, context.colors.primary);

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
Widget surahBand(BuildContext context, int s, bool pages) => Container(
  margin: const EdgeInsets.symmetric(vertical: 12),
  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: context.colors.brass.withValues(alpha: .35)),
    color: context.colors.goldSurface,
  ),
  child: Row(
    textDirection: TextDirection.ltr,
    children: [
      _rule(),
      Text('  ✦', style: TextStyle(color: context.colors.brass)),
      Flexible(
        flex: 3,
        child: surahArt(
          context,
          s,
          pages ? 'SurahNameV4' : 'SurahNameV2',
          36,
          190,
        ),
      ),
      Text('✦  ', style: TextStyle(color: context.colors.brass)),
      _rule(reverse: true),
    ],
  ),
);

Widget divisionMark(BuildContext context, int quarter) {
  final hizb = quarter ~/ 4 + 1;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      textDirection: TextDirection.ltr,
      children: [
        _rule(),
        const SizedBox(width: 12),
        if (quarter % 8 == 0)
          juzArt(context, quarter ~/ 8 + 1)
        else if (quarter % 4 == 0)
          Semantics(
            label: 'الحزب $hizb',
            excludeSemantics: true,
            child: Row(
              children: [
                Text(
                  eastern(hizb),
                  style: TextStyle(color: context.colors.brass, fontSize: 16),
                ),
                Text(
                  ' \uf07e',
                  style: TextStyle(
                    fontFamily: 'Symbols',
                    fontSize: 26,
                    color: context.colors.brass,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            '۞',
            semanticsLabel: 'ربع الحزب',
            style: TextStyle(
              fontFamily: 'QPCHafs',
              fontSize: 28,
              color: context.colors.brass,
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
  final Color color;
  const _BasmalaPainter(this.pages, this.color);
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
          color: color,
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
  bool shouldRepaint(_BasmalaPainter old) =>
      old.pages != pages || old.color != color;
}

Widget _opening(BuildContext context, String text, bool pages, double size) {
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
        painter: _BasmalaPainter(pages, context.colors.onSurface),
        size: Size(size * (pages ? 8.4 : 7.7), size * 1.42),
      ),
    ),
  );
}

Widget _number(BuildContext context, int n, double size) => Text(
  eastern(n),
  semanticsLabel: 'آية $n',
  textDirection: TextDirection.ltr,
  style: TextStyle(
    fontFamily: 'QPCHafs',
    letterSpacing: 0,
    fontSize: size * 1.06,
    height: 1.25,
    color: context.colors.brass,
  ),
);

Widget verseArt(
  BuildContext context,
  Passage v,
  String font,
  double size,
  bool pages,
) {
  final (intro, body) = splitOpening(v);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (intro.isNotEmpty)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          textDirection: TextDirection.rtl,
          children: [
            Flexible(child: _opening(context, intro, pages, size)),
            if (body.isEmpty) ...[
              const SizedBox(width: 8),
              _number(context, v.number, size),
            ],
          ],
        ),
      if (body.isNotEmpty)
        Text.rich(
          TextSpan(children: [..._ayahSpans(context, v, body, font, size)]),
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

List<TextSpan> _ayahSpans(
  BuildContext context,
  Passage v,
  String body,
  String font,
  double size,
) => [
  ...readingSpans(font, body),
  if (sajdaVerses.contains(v.id))
    TextSpan(
      text: ' ۩',
      semanticsLabel: ' سجدة',
      style: TextStyle(fontFamily: 'QPCHafs', color: context.colors.brass),
    ),
  TextSpan(
    text: '\u00a0\u2060${eastern(v.number)}',
    semanticsLabel: ' آية ${v.number}',
    style: TextStyle(
      fontFamily: 'QPCHafs',
      letterSpacing: 0,
      color: context.colors.brass,
      fontSize: size * 1.06,
    ),
  ),
];
