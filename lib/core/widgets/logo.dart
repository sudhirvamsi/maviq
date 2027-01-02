import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// The mark: a gold sun rising through an M. [t] draws it from 0 to 1.
/// With [sun], the M stands still and only the sun moves: 0 is hidden behind the M,
/// 1 is up.
class LogoPainter extends CustomPainter {
  const LogoPainter({this.t = 1, this.background = true, this.sun});
  final double t;
  final double? sun;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (background) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & Size.square(s), Radius.circular(s * 0.26)),
        Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C7BE0), Color(0xFF12306B)]).createShader(Offset.zero & size),
      );
    }
    final rise = Curves.easeOutBack.transform(((t - 0.35) / 0.65).clamp(0, 1));
    final draw = Curves.easeInOutCubic.transform((t / 0.6).clamp(0, 1));
    const gold = Color(0xFFE9BF62);
    final up = sun;
    final center = Offset(s * 0.5, s * (up == null ? 0.52 - 0.16 * rise : 0.90 - 0.54 * up));
    final alpha = ((t - 0.3) / 0.3).clamp(0.0, 1.0);
    if (alpha > 0) {
      canvas.save();
      // Seen only above the valley of the M, so that it comes up out of the letter.
      if (up != null) canvas.clipPath(Path()..addPolygon([Offset(s * 0.24, 0), Offset(s * 0.24, s * 0.42), Offset(s * 0.5, s * 0.67), Offset(s * 0.76, s * 0.42), Offset(s * 0.76, 0)], true));
      canvas.drawCircle(center, s * 0.105, Paint()..color = gold.withValues(alpha: alpha));
      final ray = Paint()
        ..color = gold.withValues(alpha: alpha)
        ..strokeWidth = s * 0.026
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        final a = math.pi + math.pi * (i + 0.5) / 5;
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(center + dir * s * 0.15, center + dir * s * (0.15 + 0.045 * rise), ray);
      }
      canvas.restore();
    }
    final m = Path()
      ..moveTo(s * 0.24, s * 0.75)
      ..lineTo(s * 0.24, s * 0.42)
      ..lineTo(s * 0.5, s * 0.67)
      ..lineTo(s * 0.76, s * 0.42)
      ..lineTo(s * 0.76, s * 0.75);
    final metric = m.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * draw),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.t != t || old.sun != sun;
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 44});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const LogoPainter()),
  );
}

/// The logo with its sun rising out of the M. Every few seconds while it is on
/// screen, the sun sets behind the letter and comes up again.
class LiveLogo extends StatefulWidget {
  const LiveLogo({super.key, this.size = 44});
  final double size;
  @override
  State<LiveLogo> createState() => _LiveLogoState();
}

class _LiveLogoState extends State<LiveLogo> with SingleTickerProviderStateMixin {
  static const _down = 0.35;
  late final _day = AnimationController(vsync: this, value: 1, duration: const Duration(milliseconds: 2600));
  late final _sun = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeInCubic)), weight: _down),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOutCubic)), weight: 1 - _down),
  ]).animate(_day);
  // A timer between the sunrises, so that the resting logo costs no frames.
  Timer? _next;
  bool _on = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final on = !Motion.off(context) && TickerMode.valuesOf(context).enabled;
    if (on == _on) return;
    _on = on;
    _next?.cancel();
    if (on) {
      _day.forward(from: _down);
      _next = Timer.periodic(const Duration(seconds: 6), (_) => _day.forward(from: 0));
    } else {
      _day.value = 1;
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    _day.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _sun,
        builder: (_, _) => CustomPaint(size: Size.square(widget.size), painter: LogoPainter(sun: _sun.value)),
      ),
    ),
  );
}
