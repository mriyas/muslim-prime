import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads.dart';
import 'localized_content.dart';

class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, required this.child});

  final Widget child;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash> {
  static const _duration = Duration(milliseconds: 3500);
  Timer? _hold;
  bool _visible = true;
  bool _finished = false;

  void _startHold() {
    if (_hold != null) return;
    _hold = Timer(_duration, () {
      ads.closeLaunchWindow();
      setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    ads.closeLaunchWindow();
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: !_finished, child: widget.child),
        if (!_finished)
          AbsorbPointer(
            child: AnimatedOpacity(
              opacity: _visible ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              onEnd: () => setState(() => _finished = true),
              child: _buildWelcome(),
            ),
          ),
      ],
    );
  }

  Widget _buildWelcome() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.22),
          radius: 0.84,
          colors: [Color(0xff064526), Color(0xff002a13), Color(0xff001b13)],
        ),
      ),
      child: CustomPaint(
        painter: const _StarLattice(),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 450;
              return Column(
                children: [
                  Spacer(flex: compact ? 1 : 14),
                  Expanded(
                    flex: compact ? 62 : 50,
                    child: Center(child: _buildArtwork()),
                  ),
                  Spacer(flex: compact ? 1 : 12),
                  Expanded(
                    flex: compact ? 33 : 18,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _GoldDivider(),
                          const SizedBox(height: 12),
                          const Text(
                            'السَّلَامُ عَلَيْكُمْ',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              color: Color(0xffffdf94),
                              fontFamily: 'KFGQPCNastaleeq',
                              fontSize: 46,
                              height: 1.9,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            interfaceStrings(context, 0).studyPeaceBeUponYou,
                            style: const TextStyle(
                              color: Color(0xfff3ebd4),
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.6,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Spacer(flex: compact ? 3 : 6),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildArtwork() => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const RadialGradient(
      colors: [Colors.white, Colors.transparent],
      stops: [0.84, 1],
    ).createShader(bounds),
    child: Image.asset(
      'assets/prime_splash.png',
      width: 340,
      height: 340,
      semanticLabel: 'Muslim Prime',
      frameBuilder: (_, child, frame, _) {
        // Start timing only once the artwork has decoded.
        if (frame == null) return child;
        _startHold();
        final still = MediaQuery.disableAnimationsOf(context);
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: still ? Duration.zero : _duration,
          child: child,
          builder: (_, progress, image) => CustomPaint(
            foregroundPainter: _CrescentGlow(
              still ? 0.5 : (1 - math.cos(progress * 4 * math.pi)) / 2,
            ),
            child: image,
          ),
        );
      },
      errorBuilder: (_, _, _) {
        _startHold();
        return const SizedBox.square(
          dimension: 340,
          child: Center(
            child: Text(
              'Muslim Prime',
              style: TextStyle(color: Colors.white, fontSize: 26),
            ),
          ),
        );
      },
    ),
  );
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) {
    const line = SizedBox(
      width: 80,
      height: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.transparent, Color(0xbff4cd78)],
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: const ColoredBox(
              color: Color(0xffffda86),
              child: SizedBox.square(dimension: 6),
            ),
          ),
        ),
        const RotatedBox(quarterTurns: 2, child: line),
      ],
    );
  }
}

class _StarLattice extends CustomPainter {
  const _StarLattice();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 72.0;
    final tile = Path();
    for (var i = 0; i < 16; i++) {
      final angle = math.pi * i / 8;
      final point = Offset.fromDirection(
        angle,
        i.isEven ? step / 2 : step * 0.29,
      );
      if (i == 0) {
        tile.moveTo(point.dx, point.dy);
      } else {
        tile.lineTo(point.dx, point.dy);
      }
    }
    tile.close();
    final lattice = Path();
    final columns = (size.width / (2 * step)).ceil();
    for (var i = -columns; i <= columns; i++) {
      for (double y = 0; y <= size.height + step / 2; y += step) {
        lattice.addPath(tile, Offset(size.width / 2 + i * step, y));
      }
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..shader = RadialGradient(
        center: const Alignment(0, 0.28),
        radius: size.height > size.width ? 1.2 : 0.8,
        colors: const [Colors.transparent, Color(0x1bf3d392)],
        stops: const [0.38, 1],
      ).createShader(Offset.zero & size);
    canvas.drawPath(lattice, stroke);
  }

  @override
  bool shouldRepaint(_StarLattice oldDelegate) => false;
}

// Coordinates are relative to the square artwork inside Image's contain fit.
class _CrescentGlow extends CustomPainter {
  const _CrescentGlow(this.intensity);
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = size.center(Offset.zero);
    final moon = center + Offset(0.008, -0.335) * side;
    final star = center + Offset(0.036, -0.35) * side;
    final radius = side * (0.078 + intensity * 0.028);
    canvas.drawCircle(
      moon,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [
            const Color(0xffffb33a).withValues(alpha: 0.12 + intensity * 0.32),
            const Color(0x00ffb33a),
          ],
        ).createShader(Rect.fromCircle(center: moon, radius: radius)),
    );

    final path = Path();
    for (var i = 0; i < 10; i++) {
      final point =
          star +
          Offset.fromDirection(
            -math.pi / 2 + i * math.pi / 5,
            side * (i.isEven ? 0.022 : 0.01),
          );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffffcc55)
            .withValues(alpha: 0.3 + intensity * 0.7)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.012),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(
          const Color(0xffffcb51),
          const Color(0xfffffadc),
          intensity,
        )!,
    );
  }

  @override
  bool shouldRepaint(_CrescentGlow oldDelegate) =>
      intensity != oldDelegate.intensity;
}
