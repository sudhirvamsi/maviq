import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/motion.dart';
import '../../../core/theme/worlds.dart';
import '../models/assistant_state.dart';

/// The assistant's face: a ball of moving light, with a turning ring while it thinks.
class AssistantOrb extends StatefulWidget {
  const AssistantOrb({super.key, required this.state, this.size = 190});
  final AssistantState state;
  final double size;

  @override
  State<AssistantOrb> createState() => _AssistantOrbState();
}

class _AssistantOrbState extends State<AssistantOrb> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.off(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.medium),
        curve: Motion.curve,
        width: widget.size,
        height: widget.size,
        child: CustomPaint(painter: _OrbPainter(_c, widget.state, WorldStyle.of(context))),
      ),
    ),
  );
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.time, this.state, this.style) : super(repaint: time);
  final Animation<double> time;
  final AssistantState state;
  final WorldStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value * 2 * math.pi, c = size.center(Offset.zero), full = size.shortestSide / 2;
    final push = 0.06 + 0.06 * math.sin(t * 3);
    final r = full * (0.62 + 0.14 * push);
    final ball = Rect.fromCircle(center: c, radius: r);

    // Soft rings around it.
    for (var i = 3; i >= 1; i--) {
      canvas.drawCircle(c, math.min(full, r + full * (0.04 + 0.22 * push) * i / 1.6), Paint()..color = style.lights[0].withValues(alpha: 0.16 / i + 0.08 * push));
    }
    canvas.drawCircle(c, r, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: style.hero.reversed.toList()).createShader(ball));
    canvas.save();
    canvas.clipPath(Path()..addOval(ball));
    for (final (i, color) in style.lights.indexed) {
      // Whole turns in each round, so that the loop has no seam.
      final a = t * (i.isEven ? i + 2 : -(i + 1)) + i * 1.7;
      final at = c + Offset(math.cos(a), math.sin(a * (i == 1 ? 2 : 1))) * r * 0.5;
      final blob = Rect.fromCircle(center: at, radius: r * (0.72 + 0.2 * push));
      canvas.drawCircle(at, blob.width / 2, Paint()..shader = RadialGradient(colors: [color.withValues(alpha: 0.75), color.withValues(alpha: 0)]).createShader(blob));
    }
    final shine = Rect.fromCircle(center: c - Offset(r * 0.32, r * 0.42), radius: r * 0.6);
    canvas.drawOval(shine, Paint()..shader = const RadialGradient(colors: [Color(0xB3FFFFFF), Color(0x00FFFFFF)]).createShader(shine));
    canvas.restore();
    canvas.drawCircle(
      c,
      r - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x99FFFFFF),
    );
    if (state == AssistantState.thinking) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r + full * 0.12),
        t * 12,
        math.pi * 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(3, full * 0.04)
          ..color = style.primary,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.state != state || old.style != style;
}
