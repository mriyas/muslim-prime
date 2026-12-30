import 'dart:math';

import 'package:flutter/material.dart';

import 'ornament.dart';

enum PrayerScene {
  emerald(
    Color(0xff073a36),
    Color(0xff147263),
    Color(0xff65ab8c),
    Color(0xffffda98),
    Color(0xffffdf9b),
  ),
  fajr(
    Color(0xff272f55),
    Color(0xff5969a2),
    Color(0xffce9db9),
    Color(0xffffd49c),
    Color(0xffffdfc5),
  ),
  dhuhr(
    Color(0xff063e58),
    Color(0xff1388ba),
    Color(0xff62d4ef),
    Color(0xfffff6cc),
    Color(0xffbdf6ff),
  ),
  asr(
    Color(0xff561e27),
    Color(0xffb43f37),
    Color(0xfff47745),
    Color(0xffffca6c),
    Color(0xffffdd9f),
  ),
  maghrib(
    Color(0xff321940),
    Color(0xff65418b),
    Color(0xffc55a86),
    Color(0xffff995f),
    Color(0xffffc9dc),
  ),
  isha(
    Color(0xff0c1639),
    Color(0xff202e66),
    Color(0xff354989),
    Color(0xff7185be),
    Color(0xffcedfff),
  );

  const PrayerScene(
    this.base,
    this.highlight,
    this.horizon,
    this.center,
    this.accent,
  );
  final Color base, highlight, horizon, center, accent;

  static PrayerScene forPrayer(int? index) => switch (index) {
    0 => fajr,
    2 => dhuhr,
    3 => asr,
    4 => maghrib,
    5 => isha,
    _ => emerald,
  };
}

/// Leave the leading half of the sky clear for type.
class Skyline extends CustomPainter {
  final bool flip;
  final PrayerScene scene;
  const Skyline(this.flip, this.scene);
  @override
  void paint(Canvas canvas, Size size) {
    final base = scene.base;
    final highlight = scene.highlight;
    if (flip) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(size.width / 360, size.height / 204);
    final p = Paint();
    const rect = Rect.fromLTWH(0, 0, 360, 204);
    canvas.drawRect(
      rect,
      p
        ..shader = RadialGradient(
          center: switch (scene) {
            PrayerScene.dhuhr => const Alignment(.62, -.65),
            PrayerScene.asr => const Alignment(.26, .04),
            PrayerScene.isha => const Alignment(.28, -.58),
            _ => const Alignment(.72, .36),
          },
          radius: .91,
          colors: [scene.center, scene.horizon, highlight, base],
          stops: [0, .26, .59, 1],
        ).createShader(rect),
    );
    p.shader = null;
    canvas.save();
    canvas.translate(180, -68);
    const Rosette(Color(0x42ffe0a1)).paint(canvas, const Size.square(212));
    canvas.restore();
    final rng = Random(31);
    final stars = switch (scene) {
      PrayerScene.dhuhr || PrayerScene.asr => 0,
      PrayerScene.fajr || PrayerScene.maghrib => 20,
      _ => 65,
    };
    for (int i = 0; i < stars; i++) {
      final x = rng.nextDouble() * 360, y = rng.nextDouble() * 130;
      canvas.drawCircle(
        Offset(x, y),
        rng.nextDouble() * .9,
        p..color = Colors.white54,
      );
    }
    const gold = Color(0xffffdfa2);
    Path orb(double x, double y, double r) =>
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
    if (scene == PrayerScene.dhuhr || scene == PrayerScene.asr) {
      final noon = scene == PrayerScene.dhuhr;
      final sun = noon ? const Offset(292, 36) : const Offset(227, 106);
      canvas.drawCircle(sun, 23, p..color = const Color(0x38fff4bf));
      canvas.drawCircle(
        sun,
        15,
        p..color = noon ? const Color(0xfffffbe4) : gold,
      );
    } else {
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          orb(230, 43, 14),
          orb(236, 38, 14),
        ),
        p..color = gold,
      );
    }
    void box(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), p..color = c);
    void tower(double x, double y, double w, Color c) {
      box(x - w / 2, y, w, 204 - y, c);
      canvas.drawPath(
        Path()
          ..moveTo(x - w * .7, y)
          ..lineTo(x, y - w * 2.9)
          ..lineTo(x + w * .7, y)
          ..close(),
        p..color = c,
      );
      box(x - .4, y - w * 3.3, .8, w, gold);
      for (final h in [y + w * 1.4, y + w * 4]) {
        box(x - w * .86, h, w * 1.72, 2, c);
        box(x - w * .72, h + 2, w * 1.44, 2, c);
        for (int i = -1; i <= 1; i++) {
          box(x + i * w * .3 - .45, h - 5, .9, 4, gold);
        }
      }
    }

    void dome(double x, double y, double w, Color c) {
      canvas.drawPath(
        Path()
          ..moveTo(x - w, y)
          ..cubicTo(
            x - w * 1.14,
            y - w * .61,
            x - w * .26,
            y - w * .7,
            x,
            y - w * 1.18,
          )
          ..cubicTo(
            x + w * .26,
            y - w * .7,
            x + w * 1.14,
            y - w * .61,
            x + w,
            y,
          )
          ..close(),
        p..color = c,
      );
      box(x - .6, y - w * 1.18 - 9, 1.2, 10, c);
      canvas.drawCircle(Offset(x, y - w * 1.18 - 6), 1.6, p);
      box(x - w - 2, y, w * 2 + 4, 204 - y, c);
      for (int i = 0; i < 7; i++) {
        final dx = x - w + (i + .5) * 2 * w / 7;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(dx - w * .045, y + 5, w * .09, w * .28),
            const Radius.circular(4),
          ),
          p..color = gold,
        );
      }
    }

    final emerald = scene == PrayerScene.emerald;
    final ridge = Color.lerp(base, highlight, .56)!;
    for (final (height, c) in [
      (126, emerald ? const Color(0x55508679) : ridge.withValues(alpha: .33)),
      (145, emerald ? const Color(0x99508377) : ridge.withValues(alpha: .6)),
      (163, emerald ? const Color(0xff266761) : ridge),
    ]) {
      final path = Path()..moveTo(0, 204);
      for (int x = 0; x <= 360; x += 6) {
        path.lineTo(
          x.toDouble(),
          height + 9 * sin(x / 38 + height) + rng.nextDouble() * 3,
        );
      }
      canvas.drawPath(
        path
          ..lineTo(360, 204)
          ..close(),
        p..color = c,
      );
    }
    final back = emerald
        ? const Color(0xff22635f)
        : Color.lerp(base, highlight, .45)!;
    final front = base;
    tower(201, 112, 5, back);
    dome(225, 146, 20, back);
    tower(323, 86, 7, back);
    tower(257, 72, 7, front);
    tower(344, 52, 9, front);
    dome(299, 129, 36, front);
    dome(261, 149, 18, front);
    dome(340, 149, 21, front);
    canvas.drawRect(
      rect,
      p
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            base,
            base.withValues(alpha: .84),
            base.withValues(alpha: 0),
          ],
          stops: [0, .35, .7],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      p
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, front],
          stops: [.73, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(Skyline old) => flip != old.flip || scene != old.scene;
}
