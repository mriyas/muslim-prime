import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:muslim_prime/adhan_library.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Run on an Android test device with network access. Exercise the exact URI
  // used by the notification channel without changing any prayer times.
  testWidgets('Android serves the selected local recording and falls back', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final library = AdhanLibrary();
      await library.load();
      final original = library.selected;
      final item = library.catalog.firstWhere((r) => r.id == 3);
      final existed = library.available(item);
      const uri = 'content://app.muslimprime.study.adhan/current.mp3';
      final player = AudioPlayer();
      try {
        final bundled = library.catalog.singleWhere((r) => r.builtIn);
        await library.select(bundled);
        expect(
          (await player.setAsset(AdhanRecording.asset))!.inSeconds,
          closeTo(154, 2),
        );
        expect((await player.setUrl(uri))!.inSeconds, closeTo(154, 2));
        if (!existed) {
          expect(
            (await player.setUrl(item.url.toString()))!.inSeconds,
            closeTo(item.seconds, 4),
          );
          await library.download(item);
        }
        await library.select(item);
        final reopened = AdhanLibrary();
        await reopened.load();
        expect(reopened.selected.id, item.id);
        final file = File((await reopened.previewPath(reopened.selected))!);
        reopened.dispose();
        expect(
          (await player.setFilePath(file.path))!.inSeconds,
          closeTo(item.seconds, 4),
        );
        expect((await player.setUrl(uri))!.inSeconds, closeTo(item.seconds, 4));
        await player.seek(const Duration(seconds: 10));
        await player.play().timeout(
          const Duration(milliseconds: 700),
          onTimeout: player.pause,
        );
        expect(player.position, greaterThan(const Duration(seconds: 10)));
        await player.stop();

        // Only damage files created by this test.
        if (!existed) {
          final handle = await file.open(mode: FileMode.append);
          await handle.setPosition(4000);
          await handle.writeFrom(List.filled(256, 0));
          await handle.close();
          expect((await player.setUrl(uri))!.inSeconds, closeTo(154, 2));
          final fallback = AdhanLibrary();
          await fallback.load();
          expect(fallback.selected.builtIn, isTrue);
          fallback.dispose();
        }
      } finally {
        await player.dispose();
        await library.select(original);
        if (!existed) await library.removeUnused(item);
        library.dispose();
      }
    });
  });
}
