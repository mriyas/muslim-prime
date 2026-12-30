import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'ads.dart';
import 'app_theme.dart';
import 'l10n/generated/app_localizations.dart';
import 'ornament.dart';
import 'quran.dart' show ocean, arabicTitles, count;
import 'quran_data.dart' show surahTitles;

part 'live_player.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen(this.strings, {super.key});
  final AppLocalizations strings;
  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen>
    with SingleTickerProviderStateMixin {
  late int tab;
  @override
  void initState() {
    super.initState();
    final session = LiveHost.maybeOf(context);
    tab = session == null || !session.visible
        ? 0
        : session.radio
        ? 1
        : 2;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xffe4ede8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: TabBar(
            indicator: BoxDecoration(
              color: ocean,
              borderRadius: BorderRadius.circular(16),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: Colors.white,
            unselectedLabelColor: ocean,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            controller: controller,
            tabs: [
              Tab(
                height: 60,
                child: Text(
                  '${s.liveMakkah} / ${s.liveMadinah}',
                  textAlign: TextAlign.center,
                ),
              ),
              Tab(
                height: 60,
                child: Text(s.liveRadio, textAlign: TextAlign.center),
              ),
              Tab(
                height: 60,
                child: Text(s.liveQuran, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
        Expanded(
          child: tab == 0
              ? _Broadcast(s)
              : _Audio(s, radio: tab == 1, key: ValueKey(tab)),
        ),
        if (tab != 2) const AdSlot.banner(),
      ],
    );
  }

  late final controller = TabController(
    length: 3,
    initialIndex: tab,
    vsync: this,
  )..addListener(change);
  void change() {
    if (tab != controller.index) setState(() => tab = controller.index);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class _Broadcast extends StatefulWidget {
  const _Broadcast(this.s);
  final AppLocalizations s;
  @override
  State<_Broadcast> createState() => _BroadcastState();
}

class _BroadcastState extends State<_Broadcast> {
  LiveSession? session;
  void pauseVideo() {
    web
        ?.runJavaScript(
          """document.querySelector('iframe')?.contentWindow.postMessage('{"event":"command","func":"pauseVideo","args":[]}', '*');""",
        )
        .catchError((Object _) {});
  }

  bool makkah = true;
  WebViewController? web;
  bool failed = false;
  Uri get channel => Uri.https(
    'www.youtube.com',
    makkah ? '/@SaudiQuranTv/live' : '/@SaudiSunnahTv/live',
  );
  @override
  void initState() {
    super.initState();
    session = LiveHost.maybeOf(context);
    session?.register(pauseVideo);
    load();
  }

  void unload() {
    final old = web;
    web = null;
    old?.loadHtmlString('<html></html>').catchError((Object _) {});
  }

  @override
  void dispose() {
    session?.unregister(pauseVideo);
    unload();
    super.dispose();
  }

  Future<void> load() async {
    unload();
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final id = makkah ? 'IsJTAdC3-Jw' : 'lsOqkXH9reI';
    final view = WebViewController();
    web = view;
    try {
      await view.setJavaScriptMode(JavaScriptMode.unrestricted);
      await view.setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (error) {
            if (mounted && web == view && error.isForMainFrame == true) {
              setState(() => failed = true);
            }
          },
          onNavigationRequest: (request) =>
              request.isMainFrame &&
                  request.url.startsWith('https://www.youtube.com/')
              ? NavigationDecision.prevent
              : NavigationDecision.navigate,
        ),
      );
      if (!mounted || web != view) return;
      await view.loadHtmlString(
        '''<meta name="viewport" content="width=device-width, initial-scale=1">
<body style="margin:0;background:black"><iframe width="100%" height="100%" style="border:0"
src="https://www.youtube.com/embed/$id?playsinline=1&enablejsapi=1" allowfullscreen></iframe></body>''',
        baseUrl: 'https://app.muslimprime.study/',
      );
    } catch (_) {
      if (mounted && web == view) setState(() => failed = true);
    }
  }

  Future<void> open() async {
    try {
      await session?.pause();
      if (await launchUrl(channel, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LiveBanner(
          makkah ? s.liveMakkah : s.liveMadinah,
          makkah ? 'Saudi Quran TV' : 'Saudi Sunnah TV',
          Icons.mosque_outlined,
        ),
        const AdSlot.native(),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(s.liveMakkah)),
            ButtonSegment(value: false, label: Text(s.liveMadinah)),
          ],
          selected: {makkah},
          onSelectionChanged: (v) {
            if (makkah == v.first) return;
            setState(() {
              makkah = v.first;
              failed = false;
            });
            load();
          },
        ),
        const SizedBox(height: 20),
        if (web != null && !failed)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Listener(
                onPointerDown: (_) => session?.pause(),
                child: WebViewWidget(key: ValueKey(makkah), controller: web!),
              ),
            ),
          ),
        if (failed) Text(s.liveError),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: open,
          icon: const Icon(Icons.open_in_new),
          label: const Text('YouTube'),
        ),
      ],
    );
  }
}

// MP3Quran radio directory, https://www.mp3quran.net/api/v3/radios?language=eng
const stations = [
  ('Mishary Alafasy', 'mishary_alafasi'),
  ('Yasser Al-Dosari', 'yasser_aldosari'),
  ('English · Abdul Basit', 'translation_quran_english_basit'),
  ('Tafsir al-Tabari · العربية', 'tabri'),
];

class LiveBanner extends StatelessWidget {
  const LiveBanner(this.title, this.subtitle, this.icon, {super.key});
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: PatternBanner(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .09),
                border: Border.all(color: gold.withValues(alpha: .5)),
              ),
              child: Icon(icon, color: gold, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 21,
                      letterSpacing: -.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xffc6e7db),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Audio extends StatefulWidget {
  const _Audio(this.s, {required this.radio, super.key});
  final AppLocalizations s;
  final bool radio;
  @override
  State<_Audio> createState() => _AudioState();
}

class _AudioState extends State<_Audio> {
  String query = '';
  static const icons = [
    Icons.graphic_eq,
    Icons.mic_none_rounded,
    Icons.translate_rounded,
    Icons.auto_stories_outlined,
  ];
  static const tones = [
    ocean,
    Color(0xff365073),
    Color(0xff765022),
    Color(0xff594573),
  ];
  @override
  Widget build(BuildContext context) {
    final m = LiveHost.maybeOf(context)!;
    final s = widget.s;
    final radio = widget.radio;
    final items = [
      for (int i = 0; i < (radio ? stations.length : surahTitles.length); i++)
        if (radio ||
            query.isEmpty ||
            '${i + 1}' == query ||
            arabicTitles[i].contains(query) ||
            surahTitles[i].toLowerCase().replaceAll('-', '').contains(query))
          i,
    ];
    return CustomScrollView(
      key: PageStorageKey(radio ? 'radio' : 'surahs'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                LiveBanner(
                  radio ? s.liveRadio : 'Mishary Alafasy',
                  radio
                      ? 'MP3Quran  •  24/7'
                      : '${surahTitles.length} ${s.quranSurahs}  •  MP3Quran',
                  radio ? Icons.radio_rounded : Icons.menu_book_rounded,
                ),
                if (radio) const AdSlot.native(),
                if (!radio) ...[
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(
                      () => query = v.trim().toLowerCase().replaceAll('-', ''),
                    ),
                    decoration: InputDecoration(
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.search),
                      hintText: MaterialLocalizations.of(context)
                          .searchFieldLabel,
                    ),
                  ),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(s.growthNoMatches),
                    ),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          sliver: ListenableBuilder(
            listenable: m,
            builder: (context, _) => SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, row) {
                final i = items[row];
                final selected = m.visible && m.radio == radio && m.index == i;
                final active = selected && m.playing;
                final tone = radio ? tones[i] : ocean;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Material(
                    color: selected
                        ? context.colors.primaryContainer
                        : context.colors.surfaceContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: selected
                            ? context.colors.primary
                            : context.colors.outlineVariant,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        if (selected) {
                          m.toggle();
                        } else {
                          m.start(radio, i);
                        }
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: radio ? 18 : 12,
                        ),
                        child: Row(
                          children: [
                            if (radio)
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color.lerp(tone, Colors.white, .22)!,
                                      tone,
                                    ],
                                  ),
                                ),
                                child: Icon(icons[i], color: Colors.white),
                              )
                            else
                              Seal(
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: ocean,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: radio ? 1 : 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    radio ? stations[i].$1 : surahTitles[i],
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (radio)
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.sensors,
                                          color: tone,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            s.liveTitle,
                                            style: TextStyle(
                                              color: context
                                                  .colors
                                                  .onSurfaceVariant,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Text(
                                      '${count(i + 1)} ${s.quranAyahs}',
                                      style: TextStyle(
                                        color: context.colors.onSurfaceVariant,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!radio)
                              Flexible(
                                fit: FlexFit.loose,
                                child: Text(
                                  arabicTitles[i],
                                  style: const TextStyle(
                                    fontFamily: 'AmiriQuran',
                                    fontSize: 20,
                                    color: ocean,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: selected
                                  ? ocean
                                  : tone.withValues(alpha: .08),
                              child: Icon(
                                selected && m.failed
                                    ? Icons.refresh
                                    : active
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: selected ? gold : tone,
                                semanticLabel: active
                                    ? s.quranPause
                                    : s.quranPlay,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
