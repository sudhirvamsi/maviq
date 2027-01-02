import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/motion.dart';
import '../../core/widgets/logo.dart';
import '../assistant/assistant_provider.dart';
import '../weather/weather_provider.dart';
import '../weather/weather_texts.dart';

/// Opening screen: the logo draws itself, one icon from each category swings out
/// around it, then the app opens through a growing circle. A tap skips it. On the first visit it
/// waits in between, says what the location is for, and asks for it.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});
  final Widget child;
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  static const _build = 0.66, _exit = 0.80;
  static const _icons = ['expenses', 'todo', 'water', 'emi'];

  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  bool _started = false;

  /// The question about the location may come, or is on the screen.
  bool _waiting = true, _asking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run(context.read<WeatherProvider>(), still: Motion.off(context));
  }

  Future<void> _run(WeatherProvider weather, {required bool still}) async {
    if (await weather.shouldAsk()) {
      if (!mounted) return;
      still ? _c.value = _build : await _c.animateTo(_build);
      if (!mounted) return;
      setState(() => _asking = true);
      // Time to see the reason before Android's question covers part of it.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await weather.askOnce();
    }
    if (!mounted) return;
    setState(() => _waiting = _asking = false);
    still ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.linear]) => curve.transform(((_c.value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final open = _part(_exit, 1, Curves.easeInCubic);
      return Stack(
        fit: StackFit.expand,
        children: [
          // Built early, so that nothing stutters as the splash leaves, but its
          // own animations wait until it can be seen.
          if (_c.value > _build) TickerMode(enabled: _c.value > _exit, child: child!) else const SizedBox(),
          if (_c.value < 1)
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!_waiting && _c.value < _exit) _c.forward(from: _exit);
                },
                child: ClipPath(clipper: _HoleClipper(open), child: _scene(context)),
              ),
            ),
        ],
      );
    },
  );

  Widget _scene(BuildContext context) {
    final glow = _part(0, 0.30, Curves.easeOut);
    final out = _part(0.26, 0.62, Curves.easeOutBack);
    final name = _part(0.40, 0.62, Curves.easeOutCubic);
    final angle = -math.pi / 4 - (1 - _part(0.26, _exit, Curves.easeOutCubic)) * 1.6;
    const navy = Color(0xFF12306B);
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        // Starts as the plain navy of Android's own launch screen.
        gradient: RadialGradient(center: const Alignment(0, -0.15), radius: 1.1, colors: [Color.lerp(navy, const Color(0xFF1C7BE0), glow)!, navy]),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 280,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 200 * out,
                        height: 200 * out,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.5),
                        ),
                      ),
                      for (final (i, icon) in _icons.indexed)
                        Transform.translate(
                          offset: Offset.fromDirection(angle + i * math.pi / 2, 100 * out),
                          child: Transform.scale(
                            scale: math.max(0, out),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                              child: SvgPicture.asset('assets/icons/$icon.svg', width: 48, height: 48),
                            ),
                          ),
                        ),
                      CustomPaint(
                        size: const Size.square(112),
                        painter: LogoPainter(t: _part(0, 0.46), background: false),
                      ),
                    ],
                  ),
                ),
              ),
              Opacity(
                opacity: name,
                child: Transform.translate(
                  offset: Offset(0, 16 * (1 - name)),
                  child: Column(
                    children: [
                      Text(context.t('MAVIQ'), style: text.displaySmall?.copyWith(color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        context.t('Make Life Smarter'),
                        textAlign: TextAlign.center,
                        style: text.titleLarge?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.t('Your day, money and health in one place'),
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                      ),
                      if (_asking) _why(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _why(BuildContext context) {
  final language = context.read<AssistantProvider>().language;
  return Directionality(
    textDirection: language.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
      child: Column(
        children: [
          const Icon(Icons.location_on_rounded, color: Colors.white, size: 30),
          const SizedBox(height: 6),
          Text(WeatherTexts(language).why, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white)),
        ],
      ),
    ),
  );
}

/// Everything except a circle that grows from the middle.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.t);
  final double t;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(Rect.fromCircle(center: size.center(Offset.zero), radius: size.bottomRight(Offset.zero).distance / 2 * t));

  @override
  bool shouldReclip(_HoleClipper old) => old.t != t;
}
