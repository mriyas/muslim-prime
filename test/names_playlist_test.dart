import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:muslim_prime/app_language.dart';
import 'package:muslim_prime/corpus.dart';
import 'package:muslim_prime/divine_names.dart';
import 'package:muslim_prime/l10n/generated/app_localizations.dart';

class _Player extends Fake implements AudioPlayer {
  final positions = StreamController<int?>();
  final states = StreamController<PlayerState>();
  final errors = StreamController<PlayerException>();
  final sources = <Uri>[];
  Completer<void>? loading;
  Completer<void>? playFinished;
  int plays = 0;
  int pauses = 0;
  bool disposed = false;

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    sources.addAll(audioSources.cast<UriAudioSource>().map((s) => s.uri));
    await loading?.future;
    return const Duration(seconds: 3);
  }

  @override
  Stream<int?> get currentIndexStream => positions.stream;

  @override
  Stream<PlayerState> get playerStateStream => states.stream;

  @override
  Stream<PlayerException> get errorStream => errors.stream;

  @override
  Future<void> play() {
    plays++;
    states.add(PlayerState(true, ProcessingState.ready));
    playFinished = Completer<void>();
    return playFinished!.future;
  }

  @override
  Future<void> pause() async {
    pauses++;
    states.add(PlayerState(false, ProcessingState.ready));
    playFinished?.complete();
    playFinished = null;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    playFinished?.complete();
    await positions.close();
    await states.close();
    await errors.close();
  }
}

Future<void> _open(
  WidgetTester tester,
  _Player player, [
  AppLanguage language = AppLanguage.english,
]) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 720);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      locale: language.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: NamesLibrary(
          language: language,
          readVerse: (id) async =>
              Passage({'id': id, 's': 1, 'a': 1, 'ar': 'الله', 'en': 'Allah'}),
          createPlayer: () => player,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final playing = find.byIcon(Icons.graphic_eq_rounded);
  final highlighted = find.ancestor(of: playing, matching: find.byType(Card));

  testWidgets(
    'Play All follows the offline playlist, pauses in place and completes',
    (tester) async {
      final player = _Player();
      await _open(tester, player);
      await tester.tap(find.text('Play All'));
      await tester.pumpAndSettle();
      expect(player.sources, [
        for (var i = 1; i <= 99; i++) Uri.parse('asset:///assets/names/$i.mp3'),
      ]);
      expect(
        find.descendant(of: highlighted, matching: find.text('Allah')),
        findsOneWidget,
      );
      expect(find.text('1 / 99'), findsOneWidget);

      player.positions.add(1);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: highlighted, matching: find.text('Ar-Rahman')),
        findsOneWidget,
      );
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(player.pauses, 1);
      expect(find.text('2 / 99'), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(playing, findsNothing);

      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(player.plays, 2);
      expect(player.sources, hasLength(99));
      expect(find.text('2 / 99'), findsOneWidget);
      for (var index = 2; index < 99; index++) {
        player.positions.add(index);
        await tester.pumpAndSettle();
        expect(find.text('${index + 1} / 99'), findsOneWidget);
        expect(
          find.descendant(of: highlighted, matching: find.text('${index + 1}')),
          findsOneWidget,
        );
        expect(
          playing.hitTestable(),
          findsOneWidget,
          reason: 'name ${index + 1}',
        );
      }
      expect(find.text('99 / 99'), findsOneWidget);
      expect(
        find.descendant(of: highlighted, matching: find.text('As-Sabur')),
        findsOneWidget,
      );
      expect(playing.hitTestable(), findsOneWidget);
      player.states.add(PlayerState(true, ProcessingState.completed));
      await tester.pumpAndSettle();
      expect(player.disposed, isTrue);
      expect(playing, findsNothing);
      expect(find.text('Pause'), findsNothing);
    },
  );

  testWidgets(
    'Search pauses, resume restores the full list and stop releases the player',
    (tester) async {
      final player = _Player();
      const lang = AppLanguage.arabic;
      final strings = lang.strings;
      await _open(tester, player, lang);
      await tester.enterText(find.byType(TextField), '99');
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.namesPlayAll));
      await tester.pumpAndSettle();
      expect(player.sources, hasLength(99));
      await tester.enterText(find.byType(TextField), '99');
      await tester.pumpAndSettle();
      expect(player.pauses, 1);
      expect(find.text('As-Sabur'), findsOneWidget);
      await tester.tap(find.text(strings.namesResume));
      await tester.pumpAndSettle();
      expect(playing.hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip(strings.stopAudio));
      await tester.pumpAndSettle();
      expect(player.disposed, isTrue);
      expect(find.text(strings.namesPlayAll), findsOneWidget);
    },
  );

  testWidgets('Leaving during loading cancels playback', (tester) async {
    final player = _Player()..loading = Completer<void>();
    await _open(tester, player);
    await tester.tap(find.text('Play All'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    player.loading!.complete();
    await tester.pumpAndSettle();
    expect(player.disposed, isTrue);
    expect(player.plays, 0);
  });

  testWidgets('Pause during loading defers play until resume', (tester) async {
    final player = _Player()..loading = Completer<void>();
    await _open(tester, player);
    await tester.tap(find.text('Play All'));
    await tester.pump();
    await tester.tap(find.text('Pause'));
    player.loading!.complete();
    await tester.pumpAndSettle();
    expect(player.plays, 0);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(player.plays, 1);
    expect(playing.hitTestable(), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(player.pauses, 1);
    expect(find.text('Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(player.disposed, isTrue);
  });

  testWidgets(
    'Opening a name pauses the playlist and an audio error clears it',
    (tester) async {
      final player = _Player();
      await _open(tester, player);
      await tester.tap(find.text('Play All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ar-Rahman'));
      await tester.pumpAndSettle();
      expect(player.pauses, 1);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      player.errors.add(PlayerException(0, 'Failed', 0));
      await tester.pumpAndSettle();
      expect(player.disposed, isTrue);
      expect(find.text('Play All'), findsOneWidget);
      expect(
        find.text(AppLanguage.english.strings.mainVoiceUnavailable),
        findsOneWidget,
      );
    },
  );
}
