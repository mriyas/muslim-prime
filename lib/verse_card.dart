import 'package:flutter/material.dart';

import 'app_language.dart';
import 'app_theme.dart';
import 'arabic_font.dart';
import 'corpus.dart';
import 'quran_data.dart';
import 'recitation.dart';

class VerseCard extends StatefulWidget {
  const VerseCard({
    super.key,
    this.meaning,
    this.showArabicExplanation = false,
    this.active = false,
    required this.link,
    required this.language,
    required this.read,
    required this.playback,
  });
  final VerseLink link;
  final ({String text, String footnotes})? meaning;
  final bool showArabicExplanation, active;
  final AppLanguage language;
  final Future<Passage> Function(int) read;
  final Widget playback;

  @override
  State<VerseCard> createState() => _CardState();
}

class _CardState extends State<VerseCard> {
  late Future<Passage> verse = widget.read(widget.link.id);

  @override
  Widget build(BuildContext context) {
    final id = widget.link.id;
    final lang = widget.language.contentIndex;
    final strings = widget.language.strings;
    final chapter = surah(id) - 1;
    final title = lang == 2
        ? arabicNames.split(' ')[chapter]
        : surahTitles[chapter];
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: widget.active
            ? BorderSide(color: context.colors.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$title · ${reference(id)}',
                    style: TextStyle(
                      color: context.colors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                widget.playback,
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder(
              future: verse,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton.icon(
                    onPressed: () => setState(() => verse = widget.read(id)),
                    icon: const Icon(Icons.refresh),
                    label: Text(strings.shelvesLibraryUnavailableTryAgain),
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final passage = snapshot.requireData;
                final translation = widget.meaning?.text ?? passage.text(lang);
                final direction =
                    widget.language == AppLanguage.urdu &&
                        widget.meaning != null
                    ? TextDirection.rtl
                    : TextDirection.ltr;
                final note = widget.meaning?.footnotes ?? passage.note(lang);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ArabicPassage(
                      passage.text(2),
                      highlights: widget.link.words,
                      style: TextStyle(
                        fontSize: 25,
                        height: 2,
                        color: context.colors.onSurface,
                      ),
                    ),
                    if (lang != 2 && translation.isNotEmpty) ...[
                      const Divider(height: 24),
                      SelectableText(
                        translation,
                        textDirection: direction,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: context.colors.onSurface,
                        ),
                      ),
                    ],
                    if (lang == 2 &&
                        widget.showArabicExplanation &&
                        note.isNotEmpty) ...[
                      const Divider(height: 24),
                      Text(
                        strings.mainExplanation,
                        style: TextStyle(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      SelectableText(
                        note,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: 'NotoNaskh',
                          fontSize: 19,
                          height: 1.8,
                          color: context.colors.onSurface,
                        ),
                      ),
                    ] else if (note.isNotEmpty)
                      ExpansionTile(
                        title: Text(
                          widget.meaning == null
                              ? strings.mainExplanation
                              : strings.topicsFootnotes,
                        ),
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (lang == 2)
                            ArabicPassage(note)
                          else
                            SelectableText(
                              note,
                              textDirection: direction,
                              style: const TextStyle(fontSize: 16, height: 1.6),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
