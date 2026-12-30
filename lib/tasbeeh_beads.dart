part of 'daily.dart';

class _BeadCounter extends StatelessWidget {
  const _BeadCounter(
    this.counter,
    this.size,
    this.tap, {
    required this.listening,
  });

  final Tasbeeh counter;
  final double size;
  final VoidCallback tap;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final done = counter.finished;
    final guided = counter.sequence != null;
    final goal = done ? counter.sequence!.total : counter.goal;
    final current = done ? goal : counter.progress;
    final reached = goal > 0 && current == goal;
    final number = guided ? current : counter.count;
    final target = goal == 0
        ? s.tasUnlimited
        : !guided && counter.round > 1
        ? '$current / $goal'
        : '/ $goal';
    // Draw each individual bead even on long counts, one lap at a time.
    final lapSize = goal == 0 ? 33 : math.min(100, goal);
    final offset = current == 0 ? 0 : (current - 1) ~/ lapSize * lapSize;
    final beads = goal == 0 ? lapSize : math.min(lapSize, goal - offset);
    final prompt = done
        ? s.tasAgain
        : listening
        ? s.stop
        : s.devotionsTapToCount;
    return Semantics(
      button: true,
      label: prompt,
      value: '$number $target',
      onTap: tap,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Material(
          color: context.colors.surfaceContainer,
          elevation: 5,
          shadowColor: const Color(0x33104e43),
          shape: const CircleBorder(),
          child: InkWell(
            key: const Key('tasbeeh.tap'),
            onTap: done ? null : tap,
            enableFeedback: false,
            customBorder: const CircleBorder(),
            splashColor: context.colors.primary.withValues(alpha: .09),
            highlightColor: context.colors.primary.withValues(alpha: .04),
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  key: ValueKey(counter.count),
                  duration: Duration(
                    milliseconds: MediaQuery.disableAnimationsOf(context)
                        ? 0
                        : 230,
                  ),
                  tween: Tween(begin: 0, end: 1),
                  builder: (context, t, _) => CustomPaint(
                    painter: _BeadPainter(beads, current - offset, t),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: size * .62,
                    height: size * .68,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (reached)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: context.colors.primary,
                                  size: 17,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  done ? s.tasComplete : s.tasReached,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.primary,
                                  ),
                                ),
                              ],
                            )
                          else
                            const CustomPaint(
                              size: Size.square(24),
                              painter: Rosette(Color(0xffb88b45)),
                            ),
                          Text(
                            '$number',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: context.colors.primary,
                              fontSize: number > 9999
                                  ? 46
                                  : number > 999
                                  ? 60
                                  : 78,
                              height: 1.08,
                              letterSpacing: -2,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            target,
                            textDirection: goal == 0 ? null : TextDirection.ltr,
                            style: TextStyle(
                              color: context.colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 13),
                          if (done)
                            FilledButton.icon(
                              onPressed: tap,
                              style: FilledButton.styleFrom(
                                backgroundColor: gold,
                                foregroundColor: pine,
                              ),
                              icon: const Icon(Icons.replay_rounded, size: 18),
                              label: Text(prompt),
                            )
                          else
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: pine,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 10,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      listening
                                          ? Icons.stop_circle_outlined
                                          : Icons.touch_app_outlined,
                                      size: 18,
                                      color: gold,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      prompt,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  const _BeadPainter(this.beads, this.filled, this.animation);
  final int beads, filled;
  final double animation;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    final radius = d * .45;
    final r = math.min(d * .035, math.pi * radius / beads * .85);
    canvas.translate(d / 2, d / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(
      Offset.zero,
      radius,
      line..color = const Color(0xffcfb785),
    );
    canvas.drawCircle(
      Offset.zero,
      d * .386,
      line..color = const Color(0x55bd924b),
    );
    canvas.drawCircle(
      Offset.zero,
      d * .398,
      line..color = const Color(0x33bd924b),
    );

    const pearl = RadialGradient(
      center: Alignment(-.38, -.48),
      radius: .84,
      colors: [Color(0xfff7faf5), Color(0xffd5e2d9), Color(0xffa3bcae)],
    );
    const jade = RadialGradient(
      center: Alignment(-.38, -.48),
      radius: .84,
      colors: [Color(0xff67b8a0), Color(0xff197460), Color(0xff063b35)],
    );
    const brass = RadialGradient(
      center: Alignment(-.38, -.48),
      radius: .84,
      colors: [Color(0xffffefbe), Color(0xffefbd66), Color(0xffaf7224)],
    );
    final bounds = Rect.fromCircle(center: Offset.zero, radius: r);
    final empty = Paint()..shader = pearl.createShader(bounds);
    final full = Paint()..shader = jade.createShader(bounds);
    final active = Paint()..shader = brass.createShader(bounds);
    final shadow = Paint()..color = const Color(0x1709332a);
    final shine = Paint()..color = const Color(0x99ffffff);
    for (var i = 0; i < beads; i++) {
      final position = Offset.fromDirection(
        -math.pi / 2 + i * 2 * math.pi / beads,
        radius,
      );
      canvas.save();
      canvas.translate(position.dx, position.dy);
      if (i == filled - 1) {
        canvas.scale(1 + .14 * math.sin(animation * math.pi));
      }
      if (i == filled) {
        canvas.drawCircle(
          Offset.zero,
          r * 1.25,
          line..color = const Color(0xffc08630),
        );
      }
      canvas.drawCircle(Offset(0, r * .14), r, shadow);
      canvas.drawCircle(
        Offset.zero,
        r,
        i < filled
            ? full
            : i == filled
            ? active
            : empty,
      );
      if (r > 4) canvas.drawCircle(Offset(-r * .32, -r * .42), r * .15, shine);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BeadPainter old) =>
      old.beads != beads || old.filled != filled || old.animation != animation;
}
