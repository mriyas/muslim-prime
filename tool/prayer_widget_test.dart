// Regenerate Android launcher artwork after editing sky.dart with
// flutter test tool/prayer_widget_test.dart (requires cwebp).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/sky.dart';

void main() {
  testWidgets('Export prayer widget backgrounds and colors', (tester) async {
    const res = 'android/app/src/main/res';
    final colors = StringBuffer('<resources>\n');
    for (final scene in PrayerScene.values) {
      final name = 'widget_prayer_${scene.name}';
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)..scale(3);
      // Leave room below the skyline for the launcher timetable.
      canvas.drawColor(scene.base, ui.BlendMode.src);
      Skyline(false, scene).paint(canvas, const ui.Size(360, 146));
      final picture = recorder.endRecording();
      await tester.runAsync(() async {
        final image = await picture.toImage(1080, 558);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final temp = Directory.systemTemp.createTempSync('skyline');
        try {
          final source = File('${temp.path}/sky.png')
            ..writeAsBytesSync(png!.buffer.asUint8List());
          final encoder = Process.runSync('cwebp', [
            '-quiet',
            '-lossless',
            source.path,
            '-o',
            '$res/drawable-nodpi/$name.webp',
          ]);
          expect(encoder.exitCode, 0, reason: encoder.stderr.toString());
        } finally {
          temp.deleteSync(recursive: true);
          image.dispose();
        }
      });
      picture.dispose();
      for (final (key, color) in [
        ('base', scene.base),
        ('accent', scene.accent),
      ]) {
        colors.writeln(
          '    <color name="${name}_$key">#${color.toARGB32().toRadixString(16)}</color>',
        );
      }
      File('$res/drawable/${name}_highlight.xml').writeAsStringSync(
        '''<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <solid android:color="@color/${name}_accent" />
    <corners android:radius="10dp" />
</shape>
''',
      );
    }
    File('$res/values/prayer_scenes.xml')
        .writeAsStringSync('$colors</resources>\n');
  });
}
