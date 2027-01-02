import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/motion.dart';
import 'weather.dart';

/// The sky as it is now: falling rain, drifting clouds, a glowing sun, stars.
/// A still picture without [moving], or when the phone removes animations. [small] is a moving icon.
class SkyScene extends StatefulWidget {
  const SkyScene({super.key, required this.sky, required this.night, this.small = false, this.moving = true});
  final Sky sky;
  final bool night, small, moving;
  @override
  State<SkyScene> createState() => _SkySceneState();
}

class _SkySceneState extends State<SkyScene> with SingleTickerProviderStateMixin {
  // Not zero, so that the still picture of a storm has no lightning in it.
  static const _still = 3.0;
  final _seconds = ValueNotifier<double>(_still);
  late final Ticker _ticker = createTicker((d) => _seconds.value = _still + d.inMicroseconds / 1e6);

  void _check() {
    final move = widget.moving && !Motion.off(context);
    if (move == _ticker.isActive) return;
    move ? _ticker.start() : _ticker.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  @override
  void didUpdateWidget(SkyScene old) {
    super.didUpdateWidget(old);
    _check();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: widget.small ? SkyIconPainter(_seconds, widget.sky, night: widget.night) : SkyPainter(_seconds, widget.sky, night: widget.night)),
  );
}

class SkyPainter extends CustomPainter {
  SkyPainter(this.seconds, this.sky, {required this.night}) : super(repaint: seconds);
  final ValueNotifier<double> seconds;
  final Sky sky;
  final bool night;

  /// Dark enough for white text.
  static List<Color> colors(Sky sky, {required bool night}) => switch ((sky, night)) {
    (Sky.clear, false) => const [Color(0xFF1A62B5), Color(0xFF3F8BD2)],
    (Sky.clear, true) => const [Color(0xFF070D24), Color(0xFF253366)],
    (Sky.cloudy, false) => const [Color(0xFF4A6781), Color(0xFF6D8AA3)],
    (Sky.fog, false) => const [Color(0xFF5D6A75), Color(0xFF7C8891)],
    (Sky.snow, false) => const [Color(0xFF4F6C8C), Color(0xFF7C95AE)],
    (Sky.rain, false) => const [Color(0xFF2F4256), Color(0xFF526A80)],
    (Sky.storm, _) => const [Color(0xFF171C2E), Color(0xFF39425C)],
    (_, true) => const [Color(0xFF10172A), Color(0xFF333E55)],
  };

  /// The same for every frame.
  static final _dots = () {
    final r = math.Random(7);
    return [for (var i = 0; i < 110; i++) (x: r.nextDouble(), y: r.nextDouble(), z: r.nextDouble())];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value, w = size.width, h = size.height;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors(sky, night: night)).createShader(Offset.zero & size));
    switch (sky) {
      case Sky.clear:
        night ? _night(canvas, size, t) : _sun(canvas, size, t);
      case Sky.cloudy:
        if (night) _night(canvas, size, t);
        _clouds(canvas, size, t, night ? const Color(0xFF8792AB) : Colors.white, 0.34);
      case Sky.fog:
        for (var i = 0; i < 7; i++) {
          final x = w * (0.5 + 0.35 * math.sin(t * 0.12 + i * 1.7));
          canvas.drawOval(
            Rect.fromCenter(center: Offset(x, h * (0.08 + i * 0.15)), width: w * 1.5, height: h * 0.10),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.20)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(1, h * 0.035)),
          );
        }
      case Sky.rain:
        _clouds(canvas, size, t, const Color(0xFFB4C2D0), 0.30);
        _rain(canvas, size, t);
      case Sky.storm:
        _clouds(canvas, size, t, const Color(0xFF8C97B0), 0.30);
        _lightning(canvas, size, t);
        _rain(canvas, size, t);
      case Sky.snow:
        _clouds(canvas, size, t, Colors.white, 0.28);
        for (final d in _dots) {
          final y = (d.y + t * (0.04 + 0.05 * d.z)) % 1.05;
          canvas.drawCircle(Offset(d.x * w + 12 * math.sin(t * 0.8 + d.z * 20), y * h), 1.5 + 2.5 * d.z, Paint()..color = Colors.white.withValues(alpha: 0.45 + 0.45 * d.z));
        }
    }
    canvas.restore();
  }

  /// Breathes, and does not turn.
  void _sun(Canvas canvas, Size size, double t) {
    final c = Offset(size.width * 0.82, math.min(size.height * 0.30, 130)), breath = math.sin(t * 0.9);
    for (final (r, a) in const [(210.0, 0.10), (140.0, 0.16), (85.0, 0.28)]) {
      final radius = r * (1 + 0.07 * breath);
      canvas.drawCircle(
        c,
        radius,
        Paint()..shader = RadialGradient(colors: [const Color(0xFFFFE9A8).withValues(alpha: a * 2), const Color(0x00FFE9A8)]).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }
    canvas.drawCircle(c, 34, Paint()..color = const Color(0xFFFFD968));
  }

  void _night(Canvas canvas, Size size, double t) {
    for (final d in _dots.take(70)) {
      final twinkle = 0.55 + 0.45 * math.sin(t * (0.8 + d.z) + d.x * 30);
      canvas.drawCircle(Offset(d.x * size.width, d.y * size.height * 0.75), 0.7 + d.z, Paint()..color = Colors.white.withValues(alpha: 0.75 * twinkle));
    }
    final c = Offset(size.width * 0.82, math.min(size.height * 0.30, 130)), glow = 90 * (1 + 0.05 * math.sin(t * 0.7));
    canvas.drawCircle(c, glow, Paint()..shader = const RadialGradient(colors: [Color(0x55DCE6FF), Color(0x00DCE6FF)]).createShader(Rect.fromCircle(center: c, radius: glow)));
    final full = Path()..addOval(Rect.fromCircle(center: c, radius: 28));
    final shade = Path()..addOval(Rect.fromCircle(center: c + const Offset(-14, -7), radius: 25));
    canvas.drawPath(Path.combine(PathOperation.difference, full, shade), Paint()..color = const Color(0xFFF3F1DE));
  }

  void _clouds(Canvas canvas, Size size, double t, Color color, double alpha) {
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    for (var i = 0; i < 6; i++) {
      final s = 62.0 + 26 * (i % 3), span = size.width + s * 5;
      final x = (i * 0.37 * span + t * (7 + 4.0 * (i % 3))) % span - s * 2.5;
      final y = math.min(size.height * 0.85, 380) * (0.06 + 0.15 * i);
      canvas.drawPath(
        Path()
          ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - s * 1.3, y, s * 2.7, s * 0.62), Radius.circular(s * 0.31)))
          ..addOval(Rect.fromCircle(center: Offset(x - s * 0.45, y + s * 0.05), radius: s * 0.48))
          ..addOval(Rect.fromCircle(center: Offset(x + s * 0.35, y - s * 0.08), radius: s * 0.62)),
        paint,
      );
    }
  }

  void _rain(Canvas canvas, Size size, double t) {
    for (final d in _dots) {
      // Near drops are longer, brighter and faster.
      final y = (d.y + t * (0.75 + 0.75 * d.z)) % 1.1 - 0.05, length = 10 + 16 * d.z;
      final at = Offset((d.x * 1.15 - 0.10 * y) * size.width, y * size.height);
      canvas.drawLine(
        at,
        at + Offset(-length * 0.14, length),
        Paint()
          ..color = const Color(0xFFD7E8F8).withValues(alpha: 0.22 + 0.40 * d.z)
          ..strokeWidth = 0.9 + 0.9 * d.z
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// One soft flash every eight seconds: quick flicker can harm some people.
  void _lightning(Canvas canvas, Size size, double t) {
    final since = t % 8;
    if (since > 0.9) return;
    final light = math.sin(math.pi * since / 0.9), x = size.width * (0.25 + 0.5 * _dots[(t ~/ 8) % _dots.length].x), h = math.min(size.height, 420.0);
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFFDDE6FF).withValues(alpha: 0.16 * light))
      ..drawPath(
        Path()
          ..moveTo(x, h * 0.10)
          ..lineTo(x - 22, h * 0.34)
          ..lineTo(x + 6, h * 0.34)
          ..lineTo(x - 20, h * 0.62),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.9 * light),
      );
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.sky != sky || old.night != night || old.seconds != seconds;
}

/// The same sky as a funny little character that never sits still: a sun that
/// winks, a hopping cloud, a grumpy one with lightning, one that shivers in the
/// snow, a dozing moon. Every few seconds it sinks out of sight and its partner for
/// the same weather comes up. Drawn on a square of 32.
class SkyIconPainter extends CustomPainter {
  SkyIconPainter(this.seconds, this.sky, {required this.night}) : super(repaint: seconds);
  final ValueNotifier<double> seconds;
  final Sky sky;
  final bool night;

  static const _ink = Color(0xFF22304A);

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value, second = partner(t);
    canvas
      ..save()
      ..scale(size.shortestSide / 32)
      ..clipRect(const Rect.fromLTRB(-3, -3, 35, 33))
      ..translate(0, 36 * _below(t));
    switch (sky) {
      case Sky.clear when night:
        second ? _halfMoon(canvas, const Offset(16, 16), 11, t) : _moon(canvas, t);
      case Sky.clear:
        _sun(canvas, const Offset(16, 16), 9, t, face: true, cool: second);
      case Sky.snow when second:
        _falling(canvas, t);
        _snowman(canvas, t);
      default:
        if (sky == Sky.cloudy) {
          // The partner plays peekaboo behind the cloud.
          final peek = second ? 5 * math.sin(t * 1.8) : math.sin(t * 1.5);
          night ? _halfMoon(canvas, Offset(22, 8 + peek), 7, t) : _sun(canvas, Offset(23, 9 + peek), 4.5, t, face: false);
        }
        _falling(canvas, t);
        _cloud(canvas, t, second);
    }
    canvas.restore();
  }

  /// How long one character stays, in seconds.
  static const _turn = 6.0;

  /// Whether the second character of this weather is on.
  static bool partner(double t) => (t / _turn).floor().isOdd;

  /// 0 is in place, 1 is out of sight below. It comes up a little too far and
  /// settles.
  static double _below(double t) {
    final u = t % _turn;
    if (u < 1.3) return 1 - const Cubic(0.3, 1.2, 0.5, 1).transform(u / 1.3);
    return u > _turn - 1 ? Curves.easeInOutSine.transform(u - _turn + 1) : 0;
  }

  /// From 0 to 1 and back without a sudden turn at either end.
  static double _wave(double x) => math.pow(math.sin(x), 2).toDouble();

  /// 0 outside [from]..[to], 1 inside, with soft edges.
  static double _during(double x, double from, double to) =>
      Curves.easeInOut.transform(((x - from) / 0.2).clamp(0.0, 1.0)) * Curves.easeInOut.transform(((to - x) / 0.2).clamp(0.0, 1.0));

  /// Hops, flat as it lands and tall in the air, around its foot at [foot].
  void _hop(Canvas canvas, double t, Offset foot, double height) {
    final up = _wave(t * 3.2), squash = 0.10 * (1 - up) - 0.03;
    canvas
      ..translate(foot.dx, foot.dy - height * up)
      ..rotate(0.07 * math.sin(t * 1.6))
      ..scale(1 + squash, 1 - squash)
      ..translate(-foot.dx, -foot.dy);
  }

  void _sun(Canvas canvas, Offset c, double r, double t, {required bool face, bool cool = false}) {
    const gold = Color(0xFFF9B52B);
    canvas.save();
    if (face) _hop(canvas, t, c + Offset(0, r), 1.5);
    for (var i = 0; i < 8; i++) {
      final d = Offset.fromDirection(i * math.pi / 4), reach = 1.3 * math.sin(t * 5 + i * math.pi);
      canvas.drawLine(c + d * (r + 2), c + d * (r + 4 + reach), _pen(gold, 2));
    }
    canvas.drawCircle(c, r, Paint()..color = gold);
    if (face) {
      // One long wink now and then, blinks in between.
      final wink = _during(t % 4, 2.9, 3.9);
      if (cool) {
        _shades(canvas, c + Offset(0, -1.6 + 0.7 * _wave(t * 3.2)));
      } else {
        _eye(canvas, c + const Offset(-3.3, -1.5), _blink(t));
        _eye(canvas, c + const Offset(3.3, -1.5), math.min(1 - wink, _blink(t)));
      }
      _smile(canvas, c + const Offset(0, 1.6), 3 + 0.8 * wink, 2.4 + wink);
      _cheeks(canvas, c + const Offset(0, 1.6), 5.8);
    }
    canvas.restore();
  }

  void _moon(Canvas canvas, double t) {
    const c = Offset(15, 17);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(0.14 * math.sin(t * 1.3))
      ..scale(1 + 0.03 * math.sin(t * 2.6))
      ..translate(-c.dx, -c.dy)
      ..drawCircle(c, 10, Paint()..color = const Color(0xFFF2D680))
      ..drawCircle(c + const Offset(5.5, -5.5), 1.5, Paint()..color = const Color(0xFFDDB955))
      ..drawCircle(c + const Offset(-6, 5), 1.2, Paint()..color = const Color(0xFFDDB955));
    _eye(canvas, c + const Offset(-3.4, -0.8), 0);
    _eye(canvas, c + const Offset(3.4, -0.8), 0);
    // The mouth opens with each breath.
    canvas.drawOval(Rect.fromCenter(center: c + const Offset(0, 3.8), width: 2.6, height: 2 + 1.2 * math.sin(t * 2.6)), Paint()..color = _ink);
    _cheeks(canvas, c + const Offset(0, 2), 6);
    canvas.restore();
    for (var i = 0; i < 2; i++) {
      final p = (t * 0.4 + i * 0.5) % 1, w = 1.6 + 1.6 * p, at = Offset(23 + 4 * p, 10 - 8 * p);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..relativeLineTo(w, 0)
          ..relativeLineTo(-w, w * 1.1)
          ..relativeLineTo(w, 0),
        _pen(const Color(0xFF4A5FA8).withValues(alpha: math.sin(math.pi * p)), 1.2)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  /// A wide awake half moon that swings, winks and plays with a star.
  void _halfMoon(Canvas canvas, Offset c, double r, double t) {
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(0.28 * math.sin(t * 2.2))
      ..scale(r / 11);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 11)),
      Path()..addOval(Rect.fromCircle(center: const Offset(8, -2.5), radius: 9.5)),
    );
    canvas.drawPath(moon, Paint()..color = const Color(0xFFF6C945));
    _eye(canvas, const Offset(-5.2, -1.8), 1 - _during(t % 2.5, 1.7, 2.5));
    _smile(canvas, const Offset(-3.4, 4), 2.3, 2);
    canvas.drawCircle(const Offset(-7.2, 2.2), 1.3, Paint()..color = const Color(0xFFFF7F8E).withValues(alpha: 0.6));
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final p = Offset.fromDirection(i * math.pi / 5 + t, i.isEven ? 3.2 : 1.4) + Offset(5.5, -2 - 3 * _wave(t * 4));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas
      ..drawPath(star..close(), Paint()..color = const Color(0xFF6C7FD0))
      ..restore();
  }

  void _shades(Canvas canvas, Offset c) {
    for (final x in const [-3.5, 3.5]) {
      canvas
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(x, 0), width: 5.8, height: 4.2), const Radius.circular(1.8)), Paint()..color = _ink)
        ..drawLine(c + Offset(x - 1.4, 0.4), c + Offset(x - 0.2, -1), _pen(Colors.white.withValues(alpha: 0.8), 0.8));
    }
    canvas.drawLine(c + const Offset(-7.5, -1.2), c + const Offset(7.5, -1.2), _pen(_ink, 1.2));
  }

  /// Dances in the snow.
  void _snowman(Canvas canvas, double t) {
    final white = Paint()..color = Colors.white, edge = _pen(const Color(0xFF8DB9DD), 1)..style = PaintingStyle.stroke;
    canvas.save();
    _hop(canvas, t, const Offset(16, 30), 1.5);
    final wave = 3 * math.sin(t * 6);
    canvas
      ..drawLine(const Offset(10.5, 21), Offset(4.5, 17 + wave), _pen(const Color(0xFF8A5A3B), 1.4))
      ..drawLine(const Offset(21.5, 21), Offset(27.5, 17 - wave), _pen(const Color(0xFF8A5A3B), 1.4));
    for (final (at, r) in const [(Offset(16, 23), 7.0), (Offset(16, 12.5), 5.8)]) {
      canvas
        ..drawCircle(at, r, white)
        ..drawCircle(at, r, edge);
    }
    canvas
      ..drawLine(const Offset(11.5, 17.6), const Offset(20.5, 17.6), _pen(const Color(0xFFE5484D), 2.4))
      ..drawLine(const Offset(10.5, 7.4), const Offset(21.5, 7.4), _pen(_ink, 1.8))
      ..drawRect(const Rect.fromLTWH(12.3, 1.5, 7.4, 6), Paint()..color = _ink)
      ..drawPath(Path()..addPolygon(const [Offset(16, 12.4), Offset(21.5, 13.6), Offset(16, 14.4)], true), Paint()..color = const Color(0xFFF08A24));
    _eye(canvas, const Offset(13.6, 11.3), _blink(t));
    _eye(canvas, const Offset(18.4, 11.3), _blink(t));
    canvas
      ..drawCircle(const Offset(16, 21.8), 0.8, Paint()..color = _ink)
      ..drawCircle(const Offset(16, 25.2), 0.8, Paint()..color = _ink)
      ..restore();
  }

  /// Held over the rain cloud, which has had enough of its own rain.
  void _umbrella(Canvas canvas, double t) {
    canvas
      ..save()
      ..translate(16, 17)
      ..rotate(0.1 * math.sin(t * 2.4))
      ..drawLine(const Offset(0, -12), const Offset(0, -17), _pen(_ink, 1.2));
    const red = Color(0xFFE5484D);
    final top = Path()..moveTo(-13, -8);
    top.arcToPoint(const Offset(13, -8), radius: const Radius.elliptical(13, 8.5));
    for (var i = 1; i <= 4; i++) {
      top.quadraticBezierTo(13 - i * 6.5 + 3.25, -10.5, 13 - i * 6.5, -8);
    }
    canvas
      ..drawPath(top..close(), Paint()..color = red)
      ..drawPath(
        Path()
          ..moveTo(-3.5, -9)
          ..quadraticBezierTo(-3, -14, 0, -16.4)
          ..quadraticBezierTo(3, -14, 3.5, -9)
          ..close(),
        Paint()..color = const Color(0xFFFFD0D2),
      )
      ..restore();
  }

  void _falling(Canvas canvas, double t) {
    switch (sky) {
      case Sky.rain || Sky.storm:
        for (var i = 0; i < 4; i++) {
          final p = (t * 1.3 + i * 0.37) % 1, x = 8.0 + i * 5.4;
          canvas.drawLine(Offset(x - p * 1.5, 20 + p * 8), Offset(x - p * 1.5 - 0.7, 23 + p * 8), _pen(const Color(0xFF1C7BE0).withValues(alpha: math.sin(math.pi * p)), 2));
        }
      case Sky.snow:
        for (var i = 0; i < 4; i++) {
          final p = (t * 0.45 + i * 0.29) % 1;
          canvas.drawCircle(Offset(8 + i * 5.4 + math.sin(t * 2 + i), 21 + p * 9), 1.5, Paint()..color = const Color(0xFF5AA9E6).withValues(alpha: math.sin(math.pi * p)));
        }
      case Sky.fog:
        for (var i = 0; i < 2; i++) {
          final x = 2.5 * math.sin(t * 1.4 + i * 2);
          canvas.drawLine(Offset(7 + x, 26.0 + i * 3.6), Offset(25 + x, 26.0 + i * 3.6), _pen(const Color(0xFF8A99A8), 2));
        }
      default:
    }
    if (sky == Sky.storm) {
      // Swells slowly and never goes out: no flicker.
      final bolt = Path()..addPolygon(const [Offset(17, 18), Offset(12.5, 25), Offset(16, 25), Offset(14.5, 31), Offset(21, 23), Offset(17.5, 23), Offset(19.5, 18)], true);
      canvas.drawPath(bolt, Paint()..color = const Color(0xFFF2A81D).withValues(alpha: 0.75 + 0.25 * math.sin(t * 1.6)));
    }
  }

  void _cloud(Canvas canvas, double t, bool second) {
    final wet = sky == Sky.rain && second, drop = sky == Sky.cloudy || wet ? 4.0 : 0.0;
    canvas.save();
    if (sky == Sky.snow) {
      // Shivers for a second, then catches its breath.
      canvas.translate(0.6 * _during(t % 2, 0, 1.3) * math.sin(t * 30), 0);
    } else {
      _hop(canvas, t, Offset(15.5, 22 + drop), 1.6);
    }
    canvas.translate(0, drop);
    final shape = Path()
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(3, 12, 25.5, 10.5), const Radius.circular(5.2)))
      ..addOval(Rect.fromCircle(center: const Offset(11, 11.5), radius: 6))
      ..addOval(Rect.fromCircle(center: const Offset(19, 10), radius: 7.5));
    canvas.drawPath(
      shape,
      Paint()
        ..color = switch (sky) {
          Sky.storm => const Color(0xFF8291AB),
          Sky.fog => const Color(0xFFB4BFCA),
          Sky.snow => const Color(0xFFB5D6F0),
          _ => const Color(0xFF9DBBDA),
        },
    );
    const left = Offset(11.8, 13.5), right = Offset(19.2, 13.5), mouth = Offset(15.5, 16.6);
    switch (sky) {
      case Sky.storm when second:
        // Frightened by its own thunder.
        final jump = Offset(0.4 * math.sin(t * 20), 0);
        for (final eye in const [left, right]) {
          canvas
            ..drawCircle(eye, 2.9, Paint()..color = Colors.white)
            ..drawCircle(eye + jump, 1.1, Paint()..color = _ink);
        }
        canvas.drawOval(Rect.fromCenter(center: mouth + const Offset(0, 2.4), width: 3.2, height: 3.4), Paint()..color = _ink);
      case Sky.storm:
        _eye(canvas, left, _blink(t));
        _eye(canvas, right, _blink(t));
        final frown = 0.5 * math.sin(t * 3.2);
        canvas
          ..drawLine(Offset(9.6, 9.8 + frown), Offset(13.2, 11.4 + frown), _pen(_ink, 1.3))
          ..drawLine(Offset(21.4, 9.8 + frown), Offset(17.8, 11.4 + frown), _pen(_ink, 1.3));
        _smile(canvas, mouth + const Offset(0, 2), 2.6, -2);
      case Sky.snow:
        _eye(canvas, left, _blink(t));
        _eye(canvas, right, _blink(t));
        // Chattering teeth.
        final teeth = Path()..moveTo(12.3, 18);
        for (var i = 1; i <= 4; i++) {
          teeth.lineTo(12.3 + i * 1.6, 18 + (i.isOdd ? -1.1 : 0.4));
        }
        canvas.drawPath(teeth, _pen(_ink, 1.1)..style = PaintingStyle.stroke);
        _cheeks(canvas, mouth, 6.2);
      case Sky.fog when second:
        // Feels its way in thick glasses.
        for (final eye in const [left, right]) {
          _eye(canvas, eye, _blink(t));
          canvas.drawCircle(eye, 3.1, _pen(_ink, 1)..style = PaintingStyle.stroke);
        }
        canvas.drawLine(left + const Offset(3.1, 0), right - const Offset(3.1, 0), _pen(_ink, 1));
        _smile(canvas, mouth + const Offset(0, 1.6), 2, 1.2 * math.sin(t * 3));
      case Sky.fog:
        // Looks around for the way.
        final look = Offset(1.3 * math.sin(t * 1.1), 0);
        for (final eye in const [left, right]) {
          canvas
            ..drawCircle(eye, 2.5, Paint()..color = Colors.white)
            ..drawCircle(eye + look, 1.3, Paint()..color = _ink);
        }
        canvas.drawLine(mouth + const Offset(-1.5, 2), mouth + const Offset(1.5, 2), _pen(_ink, 1.2));
      case Sky.rain:
        _eye(canvas, left, _blink(t));
        _eye(canvas, right, _blink(t));
        // Sings in the rain.
        canvas.drawOval(Rect.fromCenter(center: mouth + const Offset(0, 1.6), width: 3.4, height: 2.6 + 1.3 * math.sin(t * 6.4)), Paint()..color = _ink);
        _cheeks(canvas, mouth, 6.2);
      default:
        final shut = night && !second;
        _eye(canvas, left, shut ? 0 : _blink(t));
        _eye(canvas, right, shut ? 0 : _blink(t));
        _smile(canvas, mouth, 2.8, 2.4);
        _cheeks(canvas, mouth, 6.2);
    }
    if (wet) _umbrella(canvas, t);
    canvas.restore();
  }

  /// 1 is open, 0 is shut.
  static double _blink(double t) {
    final since = t % 2.6;
    return since > 0.3 ? 1 : (1 + math.cos(since / 0.3 * 2 * math.pi)) / 2;
  }

  void _eye(Canvas canvas, Offset at, double open) {
    if (open < 0.25) {
      canvas.drawArc(Rect.fromCenter(center: at, width: 3, height: 2), 0, math.pi, false, _pen(_ink, 1.2)..style = PaintingStyle.stroke);
      return;
    }
    canvas
      ..drawOval(Rect.fromCenter(center: at, width: 2.5, height: 3.3 * open), Paint()..color = _ink)
      ..drawCircle(at + Offset(0.45, -0.7 * open), 0.5, Paint()..color = Colors.white);
  }

  /// Turned down when [depth] is negative.
  void _smile(Canvas canvas, Offset at, double half, double depth) => canvas.drawPath(
    Path()
      ..moveTo(at.dx - half, at.dy)
      ..quadraticBezierTo(at.dx, at.dy + depth * 1.6, at.dx + half, at.dy),
    _pen(_ink, 1.3)..style = PaintingStyle.stroke,
  );

  void _cheeks(Canvas canvas, Offset at, double apart) {
    final pink = Paint()..color = const Color(0xFFFF7F8E).withValues(alpha: 0.55);
    canvas
      ..drawCircle(at + Offset(-apart, 0), 1.3, pink)
      ..drawCircle(at + Offset(apart, 0), 1.3, pink);
  }

  static Paint _pen(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  @override
  bool shouldRepaint(SkyIconPainter old) => old.sky != sky || old.night != night || old.seconds != seconds;
}
