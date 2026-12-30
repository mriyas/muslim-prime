import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_prime/launch_splash.dart';

void main() {
  for (final size in [
    const Size(412, 915),
    const Size(320, 568),
    const Size(915, 412),
  ]) {
    testWidgets('Welcome group fits the safe area at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const padding = EdgeInsets.only(top: 36, bottom: 24);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, padding: padding),
            child: const LaunchSplash(child: SizedBox.expand()),
          ),
        ),
      );
      final bounds = tester.getRect(find.text('السَّلَامُ عَلَيْكُمْ'));
      final artwork = tester.getRect(find.byType(Image));
      expect(artwork.top, greaterThanOrEqualTo(padding.top));
      expect(artwork.bottom, lessThan(bounds.top));
      expect(
        bounds.center.dy,
        greaterThan(padding.top + (size.height - padding.vertical) * 0.75),
      );
      expect(bounds.center.dx, closeTo(size.width / 2, 1));
      expect(bounds.top, greaterThanOrEqualTo(padding.top - 1));
      expect(
        bounds.bottom,
        lessThanOrEqualTo(size.height - padding.bottom + 1),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
