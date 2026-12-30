import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import 'app_language.dart';
import 'arabic_font.dart';
import 'daily.dart' show gap, gold, muted, titleStyle;
import 'hadith_catalog.dart';
import 'main.dart' show ink, pine;
import 'ornament.dart';

part 'hadith_report.dart';

final hadithTitleStyle = titleStyle.copyWith(
  fontFamilyFallback: const ['NotoNaskh'],
);

class HadithLibrary extends StatefulWidget {
  const HadithLibrary({
    super.key,
    required this.language,
    required this.external,
    this.study,
  });

  final AppLanguage language;
  final ValueChanged<Uri> external;
  final VoidCallback? study;

  @override
  State<HadithLibrary> createState() => _HadithLibraryState();
}

class _HadithLibraryState extends State<HadithLibrary> {
  late final catalog = HadithCatalog.load(widget.language);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: catalog,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text(widget.language.strings.libraryUnavailable));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return HadithBrowser(
        catalog: snapshot.requireData,
        external: widget.external,
        study: widget.study,
      );
    },
  );
}

class HadithBrowser extends StatefulWidget {
  const HadithBrowser({
    super.key,
    required this.catalog,
    required this.external,
    this.study,
    this.topic,
  });

  final HadithCatalog catalog;
  final ValueChanged<Uri> external;
  final VoidCallback? study;
  final HadithTopic? topic;

  @override
  State<HadithBrowser> createState() => _HadithBrowserState();
}

class _HadithBrowserState extends State<HadithBrowser> {
  final search = TextEditingController();
  final scroll = ScrollController();
  final expandedReports = <int, bool>{};
  HadithCatalog get catalog => widget.catalog;
  AppLanguage get language => catalog.language;
  late List<HadithReport> results = _reports('');
  List<HadithTopic> matches = [];
  String query = '';
  bool reportsOnly = false;

  List<HadithReport> _reports(String value) =>
      widget.topic == null && value.isEmpty
      ? []
      : catalog.search(value, widget.topic);

  void filter(String value) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      query = value.trim();
      matches = widget.topic == null && query.isNotEmpty
          ? catalog.searchTopics(query)
          : [];
      results = _reports(query);
      reportsOnly = false;
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  void open(String title, Widget child) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title, style: hadithTitleStyle)),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void openTopic(HadithTopic topic) => open(
    language.strings.hadithProphet,
    HadithBrowser(catalog: catalog, external: widget.external, topic: topic),
  );

  Widget topicTile(HadithTopic topic) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    elevation: 0,
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: () => openTopic(topic),
      title: Text(
        topic.title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${topic.ids.length}', style: const TextStyle(color: muted)),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );

  Widget daily() {
    final report = catalog.forDay(clock.now());
    final title = language.strings.hadithDaily;
    return Semantics(
      button: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: PatternBanner(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => open(
                title,
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [card(report, expanded: true)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_outlined,
                          size: 19,
                          color: gold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              color: gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: gold),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      report.reading.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontFamilyFallback: ['NotoNaskh'],
                        height: 1.55,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget heading(String title, int count) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 10),
    child: Row(
      children: [
        Expanded(child: Text(title, style: titleStyle)),
        const SizedBox(width: 10),
        Text(
          '$count',
          style: const TextStyle(color: muted, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  Widget popularTopics() {
    const icons = {
      134: Icons.mosque_outlined,
      133: Icons.water_drop_outlined,
      138: Icons.location_on_outlined,
      406: Icons.auto_stories_outlined,
      137: Icons.dark_mode_outlined,
      139: Icons.shield_outlined,
      473: Icons.nightlight_round,
      282: Icons.favorite_outline,
      136: Icons.volunteer_activism_outlined,
      464: Icons.menu_book_outlined,
      74: Icons.star_outline,
      135: Icons.nature_outlined,
      646: Icons.spa_outlined,
      191: Icons.people_outline,
      101: Icons.groups_outlined,
      283: Icons.do_not_disturb_alt_outlined,
    };
    Widget tile(HadithTopic t) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openTopic(t),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icons[t.id] ?? Icons.book_outlined,
                    color: pine,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${t.ids.length}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                t.title,
                style: const TextStyle(
                  color: ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final topics = catalog.popular;
    final single = MediaQuery.textScalerOf(context).scale(15) > 21;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < topics.length; i += single ? 1 : 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: single
                ? tile(topics[i])
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: tile(topics[i])),
                        const SizedBox(width: 10),
                        Expanded(child: tile(topics[i + 1])),
                      ],
                    ),
                  ),
          ),
      ],
    );
  }

  Widget card(HadithReport report, {bool expanded = false}) => _ReportCard(
    key: ValueKey((query, report.id)),
    report: report,
    language: language,
    external: widget.external,
    expanded: expandedReports[report.id] ?? expanded,
    onExpansionChanged: (value) => expandedReports[report.id] = value,
  );

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final strings = language.strings;
    final browsing = query.isEmpty && topic == null;
    final mixed = matches.isNotEmpty && results.isNotEmpty;
    final header = <Widget>[
      if (browsing) ...[
        daily(),
        heading(strings.hadithPopular, catalog.popular.length),
        popularTopics(),
        heading(strings.hadithTopics, catalog.topics.length),
        for (final root in catalog.roots) topicTile(root),
        if (widget.study != null)
          OutlinedButton.icon(
            onPressed: widget.study,
            icon: const Icon(Icons.library_books_outlined),
            label: Text(strings.mainHadith3213),
          ),
      ],
      if (topic != null) ...[
        Text(topic.title, style: titleStyle.copyWith(fontSize: 22)),
        if (topic.children.isNotEmpty && query.isEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_tree_outlined),
            title: Text(
              '${strings.hadithSubtopics} · ${topic.children.length}',
            ),
            children: [for (final child in topic.children) topicTile(child)],
          ),
      ],
      if (browsing || topic?.slug != null || query.isNotEmpty)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () =>
                widget.external(catalog.assabile(topic: topic, query: query)),
            icon: const Icon(Icons.open_in_new, size: 17),
            label: Text(
              query.isEmpty ? strings.hadithMore : strings.hadithSearchOnline,
            ),
          ),
        ),
      if (mixed)
        Wrap(
          spacing: 8,
          children: [
            for (final showReports in [false, true])
              ChoiceChip(
                label: Text(
                  showReports
                      ? '${strings.hadith} · ${results.length}'
                      : '${strings.hadithTopics} · ${matches.length}',
                ),
                selected: showReports == reportsOnly,
                onSelected: (_) => setState(() => reportsOnly = showReports),
              ),
          ],
        )
      else if (matches.isNotEmpty)
        heading(strings.hadithTopics, matches.length)
      else if (results.isNotEmpty)
        heading(strings.hadith, results.length),
      if (matches.isEmpty && results.isEmpty && !browsing)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text(strings.growthNoMatches)),
        ),
    ];
    final showReports = results.isNotEmpty && (!mixed || reportsOnly);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        children: [
          TextField(
            controller: search,
            onChanged: filter,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              fillColor: Colors.white,
              hintText: topic == null ? strings.hadithSearch : strings.search,
              hintMaxLines: 2,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .deleteButtonTooltip,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        search.clear();
                        filter('');
                      },
                    ),
            ),
          ),
          gap,
          Expanded(
            child: ListView.builder(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 24),
              itemCount:
                  header.length +
                  (showReports ? results.length : matches.length),
              itemBuilder: (context, i) {
                if (i < header.length) return header[i];
                final index = i - header.length;
                if (!showReports) return topicTile(matches[index]);
                return card(
                  results[index],
                  expanded: index == 0 && topic != null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
