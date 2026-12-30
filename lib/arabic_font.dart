import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

const readingFonts = {
  'QPCHafs': 'QPC Hafs',
  'Madina': 'New Madina',
  'OldMadina': 'Old Madina',
  'KFGQPCNastaleeq': 'KFGQPC Nastaleeq',
  'IndoPak': 'Digital Khatt IndoPak',
  'MeQuran': 'Me Quran',
  'AmiriQuran': 'Amiri Quran',
  'ScheherazadeNew': 'Scheherazade New',
  'NotoNaskh': 'Noto Naskh',
  'Lateef': 'Lateef',
};
// Some glyphs exist in the cmap but are dotted placeholders in this edition.
// Shape a complete word with an alternate font to keep combining marks attached.
final _missingMarks = {
  'IndoPak': RegExp('[\u06e0\u06e3\u06e5\u06e7\u06ea-\u06ec]'),
  'Madina': RegExp('[\u06ea\u06eb]'),
  'OldMadina': RegExp('[\u06ea\u06eb]'),
  'QPCHafs': RegExp('[\u06df\u06e3\u06eb]'),
  'KFGQPCNastaleeq': RegExp('[\u06df\u06ea-\u06ed]'),
};
String readingFont(String selected, String text) {
  final missing = _missingMarks[selected];
  if (missing == null || !text.contains(missing)) return selected;
  if (selected == 'QPCHafs' || selected == 'KFGQPCNastaleeq') {
    if (!text.contains(_missingMarks['Madina']!)) return 'Madina';
  }
  return 'AmiriQuran';
}

String savedReadingFont(SharedPreferences prefs) {
  final family = prefs.getString('q.font');
  return readingFonts.containsKey(family) ? family! : 'QPCHafs';
}

List<TextSpan> readingSpans(String family, String text) {
  // In QPC Hafs the Arabic comma slot contains an ornamental mark. Prose
  // such as hadith needs an ordinary comma while retaining the reader font.
  if (family == 'QPCHafs' && text.contains('،')) {
    return [
      for (final (i, phrase) in text.split('،').indexed) ...[
        if (i > 0)
          const TextSpan(
            text: '،',
            style: TextStyle(fontFamily: 'NotoNaskh'),
          ),
        ...readingSpans(family, phrase),
      ],
    ];
  }
  if (readingFont(family, text) == family) return [TextSpan(text: text)];
  return [
    for (final token in RegExp(r'\s+|\S+\s*').allMatches(text))
      TextSpan(
        text: token[0],
        style: TextStyle(fontFamily: readingFont(family, token[0]!)),
      ),
  ];
}

/// Above the Navigator so that existing routes also follow reader changes.
class ArabicFontScope extends StatefulWidget {
  final Widget child;
  const ArabicFontScope({super.key, required this.child});
  static void select(
    BuildContext context,
    SharedPreferences prefs,
    String family,
  ) {
    prefs.setString('q.font', family);
    context.findAncestorStateOfType<_ArabicFontScopeState>()?.change(family);
  }

  @override
  State<ArabicFontScope> createState() => _ArabicFontScopeState();
}

class _ArabicFontScopeState extends State<ArabicFontScope> {
  String family = 'QPCHafs';
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) change(savedReadingFont(prefs));
    });
  }

  void change(String next) {
    if (next != family) setState(() => family = next);
  }

  @override
  Widget build(BuildContext context) => _Family(family, child: widget.child);
}

class _Family extends InheritedWidget {
  final String value;
  const _Family(this.value, {required super.child});
  @override
  bool updateShouldNotify(_Family oldWidget) => value != oldWidget.value;
}

class ArabicPassage extends StatelessWidget {
  final String text;
  final TextStyle style;
  final bool selectable;
  final int? maxLines;

  /// Zero-based positions in the original, space-separated ayah.
  final Set<int> highlights;
  const ArabicPassage(
    this.text, {
    super.key,
    this.style = const TextStyle(fontSize: 22, height: 2),
    this.selectable = true,
    this.maxLines,
    this.highlights = const {},
  });
  @override
  Widget build(BuildContext context) {
    final family =
        context.dependOnInheritedWidgetOfExactType<_Family>()?.value ??
        'QPCHafs';
    final typography = style.copyWith(fontFamily: family, letterSpacing: 0);
    final span = TextSpan(
      children: highlights.isEmpty
          ? readingSpans(family, text)
          : highlightedReadingSpans(family, text, highlights),
    );
    if (selectable) {
      return SelectableText.rich(
        span,
        style: typography,
        textDirection: TextDirection.rtl,
      );
    }
    return Text.rich(
      span,
      style: typography,
      textDirection: TextDirection.rtl,
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
    );
  }
}

List<TextSpan> highlightedReadingSpans(
  String family,
  String text,
  Set<int> highlights,
) {
  var index = 0;
  return [
    for (final match in RegExp(r'\S+|\s+').allMatches(text))
      if (match[0]!.trim().isEmpty)
        TextSpan(text: match[0])
      else
        TextSpan(
          text: match[0],
          style:
              (highlights.contains(index++)
                      ? const TextStyle(color: pine, backgroundColor: gold)
                      : const TextStyle())
                  .copyWith(fontFamily: readingFont(family, match[0]!)),
        ),
  ];
}

const surahListFont = 'SurahNameV1';

// Direct glyphs match the fonts' surahNNN / juzNNN ligatures even when
// letter spacing or accessibility settings would disable Latin ligatures.
int headingCode(int n, String family) =>
    family == 'SurahNameV2' && n == 102 ? 0xe102 : 0xe000 + n;
Widget quranHeading(
  String family,
  int n,
  String label,
  double size,
  double width,
  Color color,
) => SizedBox(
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
        color: color,
        fontWeight: FontWeight.normal,
      ),
    ),
  ),
);
