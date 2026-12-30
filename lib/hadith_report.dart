part of 'hadith.dart';

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    super.key,
    required this.report,
    required this.language,
    required this.expanded,
    required this.onExpansionChanged,
  });

  final HadithReport report;
  final AppLanguage language;
  final bool expanded;
  final ValueChanged<bool> onExpansionChanged;

  Widget section(
    BuildContext context,
    String label,
    HadithText edition,
    Widget child,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 30),
      Text(
        '$label · ${edition.language.label}',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: context.colors.primary,
        ),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );

  Widget text(String value, HadithText edition) => SelectableText(
    value,
    textDirection: edition.rtl ? TextDirection.rtl : TextDirection.ltr,
    style: const TextStyle(
      height: 1.7,
      fontSize: 16,
      fontFamilyFallback: ['NotoNaskh'],
    ),
  );

  Widget extra(String title, Widget child) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 12),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    title: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    children: [child],
  );

  @override
  Widget build(BuildContext context) {
    final strings = language.strings;
    final original = report.original;
    final reading = report.reading;
    final commentary = report.commentary;
    final direction = reading.rtl ? TextDirection.rtl : TextDirection.ltr;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ExpansionTile(
        initiallyExpanded: expanded,
        onExpansionChanged: onExpansionChanged,
        shape: const Border(),
        collapsedShape: const Border(),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        tilePadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
        title: Text(
          'HadeethEnc #${report.id}',
          textDirection: TextDirection.ltr,
          textAlign:
              language == AppLanguage.arabic || language == AppLanguage.urdu
              ? TextAlign.right
              : TextAlign.left,
          style: TextStyle(
            color: context.colors.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 7),
            Text(
              reading.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textDirection: direction,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontFamilyFallback: ['NotoNaskh'],
                height: 1.5,
                fontSize: 16,
                color: context.colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  strings.hadithGrade,
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      reading.grade,
                      textDirection: direction,
                      style: TextStyle(
                        fontSize: 13,
                        fontFamilyFallback: ['NotoNaskh'],
                        color: context.colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (reading.language != language) Text(reading.language.label),
              ],
            ),
          ],
        ),
        children: [
          Text(
            reading.attribution,
            textDirection: direction,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              height: 1.6,
              fontFamilyFallback: ['NotoNaskh'],
            ),
          ),
          const Divider(height: 26),
          ArabicPassage(
            report.arabic,
            style: const TextStyle(
              fontFamilyFallback: ['NotoNaskh'],
              fontSize: 22,
              height: 2,
            ),
          ),
          if (reading != original)
            section(
              context,
              strings.quranTranslation,
              reading,
              text(reading.text, reading),
            )
          else if (language != AppLanguage.arabic)
            Text(
              strings.readerTranslationUnavailableArabicOriginal,
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
          section(
            context,
            strings.mainExplanation,
            commentary,
            text(commentary.explanation, commentary),
          ),
          const SizedBox(height: 12),
          if (reading.lessons.isNotEmpty)
            extra(
              strings.hadithLessons,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final lesson in reading.lessons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: text(lesson, reading),
                    ),
                ],
              ),
            ),
          if (original.words.isNotEmpty && reading.arabic == null)
            extra(
              '${strings.hadithWords} · العربية',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (word, meaning) in original.words)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: text('$word — $meaning', original),
                    ),
                ],
              ),
            ),
          if (original.reference.isNotEmpty)
            extra(
              '${strings.hadithReferences} · العربية',
              text(original.reference, original),
            ),
          const Divider(height: 24),
          Text(
            'HadeethEnc.com',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final edition in {original, reading, commentary})
            Text(
              '${edition.language.label} · ${edition.date} · AR v${edition.version}',
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.colors.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
