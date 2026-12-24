import 'dart:math';

import 'package:flutter/material.dart';

/// Layered dusk skyline. Leave the leading half of the sky clear for type.
class Skyline extends CustomPainter {
  final bool flip;
  const Skyline(this.flip);
  @override
  void paint(Canvas canvas, Size size) {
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
        ..shader = const RadialGradient(
          center: Alignment(.72, .36),
          radius: .91,
          colors: [
            Color(0xffffda98),
            Color(0xff72b5a6),
            Color(0xff176c68),
            Color(0xff083f42),
          ],
          stops: [0, .26, .59, 1],
        ).createShader(rect),
    );
    p.shader = null;
    final rng = Random(31);
    for (int i = 0; i < 65; i++) {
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
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        orb(230, 43, 14),
        orb(236, 38, 14),
      ),
      p..color = gold,
    );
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

    for (final (height, c) in [
      (126, const Color(0x55508679)),
      (145, const Color(0x99508377)),
      (163, const Color(0xff266761)),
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
    const back = Color(0xff22635f), front = Color(0xff073e41);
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
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xff083f42), Color(0xd6084142), Color(0x00084142)],
          stops: [0, .35, .7],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, front],
          stops: [.73, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(Skyline old) => flip != old.flip;
}
