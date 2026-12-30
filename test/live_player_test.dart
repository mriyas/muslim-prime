import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';
import 'package:muslim_prime/live.dart';

class _Audio extends Fake implements AudioPlayer {
  final states = StreamController<PlayerState>.broadcast();
  bool disposed = false;
  @override
  bool playing = false;
  @override
  ProcessingState processingState = ProcessingState.ready;
  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<PlayerException> get errorStream => const Stream.empty();
  @override
  Stream<Duration> get positionStream => Stream.value(Duration.zero);
  @override
  Duration get duration => const Duration(minutes: 2);
  @override
  Future<Duration?> setUrl(
    String url, {
    Map<String, String>? headers,
    Duration? initialPosition,
    bool preload = true,
    dynamic tag,
  }) async => duration;
  @override
  Future<void> play() async {
    playing = true;
    states.add(PlayerState(true, processingState));
  }

  @override
  Future<void> pause() async {
    playing = false;
    states.add(PlayerState(false, processingState));
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await states.close();
  }
}

void main() {
  testWidgets(
    'Radio and surah dock persists across tabs and routes, closes and releases audio',
    (tester) async {
      tester.view.physicalSize = const Size(340, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final players = <_Audio>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (_, child) => LiveHost(
            create: () {
              final a = _Audio();
              players.add(a);
              return a;
            },
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                      appBar: AppBar(),
                      body: LiveScreen(AppLocalizations.of(context)!),
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      final dock = find.byKey(const ValueKey('live-dock'));
      await tap(find.text('Open'));
      await tap(find.text('Live radio'));
      await tap(find.text('Yasser Al-Dosari'));
      expect(dock, findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(players.single.playing, isTrue);
      await tap(find.byTooltip('Pause'));
      expect(players.single.playing, isFalse);
      await tap(find.byTooltip('Play'));
      expect(players.first.disposed, isTrue);
      expect(players.last.playing, isTrue);
      await tap(find.text('Open'));
      await tap(find.text('Quran player'));
      expect(players.last.playing, isTrue);
      await tap(find.text('Al-Baqara'));
      expect(players[1].disposed, isTrue);
      expect(find.byType(Slider), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(dock, findsOneWidget);
      await tap(find.byTooltip('Pause'));
      expect(players.last.playing, isFalse);
      await tap(find.byTooltip('Play'));
      expect(players.last.playing, isTrue);
      await tap(find.byTooltip('Next'));
      expect(find.text('3. Aal-i-Imraan'), findsOneWidget);
      players.last.states.add(PlayerState(true, ProcessingState.completed));
      await tester.pumpAndSettle();
      expect(find.text('4. An-Nisaa'), findsOneWidget);
      await tap(find.text('Open'));
      expect(find.text('Al-Baqara'), findsOneWidget);
      await tap(find.byTooltip('Close'));
      expect(players.last.disposed, isTrue);
      expect(dock, findsNothing);
    },
  );
}
