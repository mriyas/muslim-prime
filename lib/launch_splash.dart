import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'localized_content.dart';

class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, required this.child});

  final Widget child;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash> {
  Timer? _hold;
  bool _visible = true;
  bool _finished = false;

  void _startHold() {
    if (_hold != null) return;
    _hold = Timer(const Duration(milliseconds: 3500), () {
      setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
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
    value: systemBars(context.colors.brightness),
    child: ColoredBox(
      color: context.colors.surface,
      child: SafeArea(
        child: FractionallySizedBox(
          alignment: Alignment.topCenter,
          heightFactor:
              MediaQuery.orientationOf(context) == Orientation.portrait
              ? 0.5
              : 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildArtwork(),
                Text(
                  'السَّلَامُ عَلَيْكُمْ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: context.colors.brass,
                    fontFamily: 'NotoNaskh',
                    fontSize: 36,
                    height: 1.6,
                    decoration: TextDecoration.none,
                  ),
                ),
                Text(
                  interfaceStrings(context, 0).studyPeaceBeUponYou,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.6,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildArtwork() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(58),
      child: Image.asset(
        'assets/prime_splash.png',
        width: 340,
        height: 340,
        semanticLabel: 'Muslim Prime',
        frameBuilder: (_, child, frame, _) {
          // Start timing only once the artwork has decoded.
          if (frame != null) _startHold();
          return child;
        },
        errorBuilder: (_, _, _) {
          _startHold();
          return SizedBox.square(
            dimension: 340,
            child: Center(
              child: Text(
                'Muslim Prime',
                style: TextStyle(color: context.colors.primary, fontSize: 26),
              ),
            ),
          );
        },
      ),
    ),
  );
}
