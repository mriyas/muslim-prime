import 'package:flutter/material.dart';

import 'story_text.dart';

class StoryReader<T extends StoryText> extends StatefulWidget {
  final List<T> book;
  final T initial;
  final int page;
  final String heading;
  final void Function(T, int) onPosition;
  final Widget Function(T) sources;
  const StoryReader({
    super.key,
    required this.book,
    required this.initial,
    required this.page,
    required this.heading,
    required this.onPosition,
    required this.sources,
  });
  @override
  State<StoryReader<T>> createState() => _ReaderState<T>();
}

class _ReaderState<T extends StoryText> extends State<StoryReader<T>> {
  List<T> get book => widget.book;
  late int index = book.indexOf(widget.initial);
  late int page = widget.page;
  late final controller = PageController(initialPage: page);
  void save() => widget.onPosition(book[index], page);
  @override
  void initState() {
    super.initState();
    save();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void advance() {
    if (page < 2) {
      controller.jumpToPage(page + 1);
      return;
    }
    if (index + 1 == book.length) {
      Navigator.pop(context);
      return;
    }
    controller.jumpToPage(0);
    setState(() {
      index++;
      page = 0;
    });
    save();
  }

  @override
  Widget build(BuildContext context) {
    final s = book[index];
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.heading),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: controller,
                      itemCount: 3,
                      onPageChanged: (n) {
                        setState(() => page = n);
                        save();
                      },
                      itemBuilder: (context, n) => ListView(
                        key: ValueKey((index, n)),
                        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                        children: [
                          Text(
                            'Story ${index + 1} of ${book.length}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (n == 2)
                            _Lesson(story: s)
                          else
                            SelectableText(
                              n == 0 ? s.first : s.second,
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 20,
                                height: 1.55,
                              ),
                            ),
                          if (n == 1) ...[
                            const SizedBox(height: 18),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: const Text('Source notes'),
                              children: [widget.sources(s)],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous page',
                          onPressed: page == 0
                              ? null
                              : () => controller.jumpToPage(page - 1),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Expanded(
                          child: Text(
                            page == 2 ? 'Reflection' : 'Page ${page + 1} of 2',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Flexible(
                          child: FilledButton(
                            onPressed: advance,
                            child: Text(
                              page == 0
                                  ? 'Next'
                                  : page == 1
                                  ? 'Lesson'
                                  : index + 1 == book.length
                                  ? 'Finish'
                                  : 'Next story',
                              textAlign: TextAlign.center,
                            ),
                          ),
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
  }
}

class _Lesson extends StatelessWidget {
  final StoryText story;
  const _Lesson({required this.story});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.primary,
    );
    const body = TextStyle(fontSize: 18, height: 1.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Lesson for the Ummah', style: heading),
        ),
        const SizedBox(height: 8),
        SelectableText(story.lesson, style: body),
        const SizedBox(height: 22),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.spa_outlined, color: colors.primary, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('One step today', style: heading),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(story.action, style: body),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
