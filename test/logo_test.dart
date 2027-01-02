import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:maviq/core/widgets/logo.dart';

void main() {
  final logo = find.descendant(of: find.byType(LiveLogo), matching: find.byType(CustomPaint));

  /// 1 when it is up, 0 when it is hidden behind the M.
  double sun(WidgetTester tester) => (tester.widget<CustomPaint>(logo).painter! as LogoPainter).sun!;

  Future<void> show(WidgetTester tester, {bool still = false, bool visible = true}) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Directionality(textDirection: TextDirection.ltr, child: TickerMode(enabled: visible, child: const LiveLogo())),
    ),
  );

  testWidgets('the sun keeps rising out of the M, and rests while it is hidden', (tester) async {
    await show(tester);
    for (var round = 0; round < 3; round++) {
      var lowest = 1.0;
      for (var i = 0; i < 60; i++) {
        // The first sunrise begins at once, so look before time passes.
        if (sun(tester) < lowest) lowest = sun(tester);
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.descendant(of: find.byType(LiveLogo), matching: find.byType(Transform)), findsNothing, reason: 'the M stands still');
      }
      expect(lowest, lessThan(0.1));
    }
    await tester.pump(const Duration(seconds: 3));
    await show(tester, visible: false);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
      expect(sun(tester), closeTo(1, 0.001));
    }
  });

  testWidgets('it stays still when the phone removes animations', (tester) async {
    await show(tester, still: true);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 700));
      expect(sun(tester), closeTo(1, 0.001));
    }
  });
}
