import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Eight-fold star repeated around a central medallion.
class Rosette extends CustomPainter {
  final Color color;
  const Rosette(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    canvas.translate(size.width / 2, size.height / 2);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.8, radius * .009);
    Offset point(double angle, double scale) =>
        Offset.fromDirection(angle, scale * radius);
    void polygon(List<Offset> vertices) {
      canvas.drawPath(Path()..addPolygon(vertices, true), pen);
    }

    for (int i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      const step = math.pi / 16;
      polygon([
        point(a, .23),
        point(a - step, .48),
        point(a, .88),
        point(a + step, .48),
      ]);
      polygon([
        point(a, .88),
        point(a + step, .61),
        point(a + step * 2, .88),
        point(a + step, .985),
      ]);
    }
    for (final scale in [.23, .61]) {
      polygon([
        for (int i = 0; i < 16; i++)
          point(i * math.pi / 8, i.isEven ? scale : scale * .72),
      ]);
    }
    canvas.drawCircle(Offset.zero, radius * .994, pen);
  }

  @override
  bool shouldRepaint(Rosette old) => old.color != color;
}

class PatternBanner extends StatelessWidget {
  final Widget child;
  const PatternBanner({super.key, required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [Color(0xff093534), Color(0xff0b5049), Color(0xff176c60)],
      ),
    ),
    child: Stack(
      children: [
        const PositionedDirectional(
          end: -58,
          top: -68,
          child: CustomPaint(
            size: Size.square(246),
            painter: Rosette(Color(0x39ffe6aa)),
          ),
        ),
        const PositionedDirectional(
          end: 110,
          bottom: -52,
          child: CustomPaint(
            size: Size.square(98),
            painter: Rosette(Color(0x16fff0b6)),
          ),
        ),
        child,
      ],
    ),
  );
}

class Seal extends StatelessWidget {
  final Widget child;
  const Seal({super.key, required this.child});
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SealPainter(context.colors.primaryContainer),
    child: SizedBox.square(dimension: 44, child: Center(child: child)),
  );
}

class _SealPainter extends CustomPainter {
  final Color fill;
  const _SealPainter(this.fill);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final path = Path()
      ..addPolygon([
        for (int i = 0; i < 16; i++)
          center + Offset.fromDirection(i * math.pi / 8, i.isEven ? 21 : 16.2),
      ], true);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xffa1c8b5),
    );
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.fill != fill;
}

/// Paired brass lanterns for the Ramadan panel.
class Lanterns extends CustomPainter {
  const Lanterns();
  @override
  void paint(Canvas canvas, Size size) {
    const brass = Color(0xfff2c779);
    void lamp(double x, double top, double scale) {
      canvas.save();
      canvas.translate(x, top);
      canvas.scale(scale);
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = brass
        ..strokeJoin = StrokeJoin.round;
      final glass = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xfffffde5), Color(0xffffcf69), Color(0xffab6115)],
        ).createShader(const Rect.fromLTWH(-16, 11, 32, 32));
      final halo = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x66ffc557), Color(0x00ffc557)],
        ).createShader(const Rect.fromLTWH(-34, -7, 68, 68));
      canvas.drawCircle(const Offset(0, 27), 34, halo);
      canvas.drawLine(Offset(0, -top / scale), Offset.zero, outline);
      canvas.drawCircle(const Offset(0, 2), 2, outline);
      final cap = Path()
        ..moveTo(0, 4)
        ..quadraticBezierTo(-2, 8, -10, 11)
        ..lineTo(-12, 14)
        ..lineTo(12, 14)
        ..lineTo(10, 11)
        ..quadraticBezierTo(2, 8, 0, 4)
        ..close();
      canvas.drawPath(cap, Paint()..color = const Color(0xff70482b));
      canvas.drawPath(cap, outline);
      final pane = Path()
        ..moveTo(-10, 16)
        ..lineTo(10, 16)
        ..lineTo(8, 39)
        ..lineTo(-8, 39)
        ..close();
      canvas.drawPath(pane, glass);
      canvas.drawPath(pane, outline);
      for (final side in [-1.0, 1.0]) {
        canvas.drawLine(
          Offset(side * 5, 16),
          Offset(side * 4, 39),
          Paint()
            ..strokeWidth = 1.4
            ..color = const Color(0xff956026),
        );
      }
      canvas.drawPath(
        Path()
          ..moveTo(-10, 41)
          ..lineTo(10, 41)
          ..lineTo(0, 47)
          ..close(),
        Paint()..color = brass,
      );
      canvas.drawLine(const Offset(0, 47), const Offset(0, 52), outline);
      canvas.drawCircle(const Offset(0, 53), 1.7, Paint()..color = brass);
      canvas.restore();
    }

    lamp(12, 15, .62);
    lamp(41, 27, 1.0);
  }

  @override
  bool shouldRepaint(Lanterns old) => false;
}
