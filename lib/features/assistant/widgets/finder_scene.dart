import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/motion.dart';

/// The hospital finder as a little story: somebody needs a hospital, the lens
/// from their phone looks along the street, a pin lands on the hospital, and they
/// walk there. It rests for a moment and starts again; without animations only the
/// happy end is shown.
class FinderScene extends StatefulWidget {
  const FinderScene({super.key});
  @override
  State<FinderScene> createState() => _FinderSceneState();
}

class _FinderSceneState extends State<FinderScene> with SingleTickerProviderStateMixin {
  static const _length = 9.0;
  late final _c = AnimationController(vsync: this, value: 1, duration: const Duration(seconds: 9));
  // A timer between the stories, so that the resting picture costs no frames.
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
      _c.forward(from: 0.4 / _length);
      _next = Timer.periodic(const Duration(seconds: 12), (_) => _c.forward(from: 0));
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 320 / 112,
        child: FittedBox(
          child: SizedBox(
            width: 320,
            height: 112,
            child: AnimatedBuilder(
              animation: _c,
              child: SvgPicture.asset('assets/icons/finder_street.svg', width: 320, height: 112),
              builder: (_, street) => Stack(clipBehavior: Clip.none, children: [street!, ..._actors(_c.value * _length)]),
            ),
          ),
        ),
      ),
    ),
  );

  /// How far [t] is between [from] and [to], from 0 to 1.
  static double _at(double t, double from, double to, [Curve curve = Curves.easeInOut]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  static List<Widget> _actors(double t) {
    // The person leaves the door of the last story and appears at the start.
    final again = t < 0.4, size = again ? 1 - _at(t, 0, 0.4) : _at(t, 0.4, 0.8, Curves.easeOutBack);
    final walk = _at(t, 5, 7.8, Curves.easeInOutSine), x = again ? 207.0 : 26 + 181 * walk;
    final step = _at(t, 5, 5.3) * (1 - _at(t, 7.5, 7.8)), swing = math.sin((t - 5) * 11) * step;
    final cheer = again ? 1.0 : _at(t, 7.8, 8.2, Curves.easeOutBack);
    final foot = Offset(x, 102 - 1.6 * (swing * swing) - 5 * math.sin(math.pi * _at(t, 7.9, 8.4, Curves.linear)));
    final phone = _at(t, 0.9, 1.3) * (1 - _at(t, 4.7, 5.1));

    // From the phone to the house, the office, and then the hospital.
    final lens = _at(t, 1.2, 1.6, Curves.easeOutBack) * (1 - _at(t, 4.1, 4.4));
    final look = Offset.lerp(
      Offset.lerp(Offset.lerp(const Offset(46, 72), const Offset(119, 74), _at(t, 1.3, 2.1)), const Offset(181, 76), _at(t, 2.5, 3.0)),
      const Offset(240, 62),
      _at(t, 3.3, 3.9),
    )!;
    final circle = Offset(3.5 * math.cos(t * 7), 3.5 * math.sin(t * 7)) * lens;

    final pin = again ? 1 - _at(t, 0, 0.3) : _at(t, 4, 4.15), drop = again ? 1.0 : _at(t, 4, 4.7, Curves.bounceOut);
    final thought = _at(t, 0.8, 1.1, Curves.easeOutBack) * (1 - _at(t, 4.3, 4.6));
    final found = again ? 1 - _at(t, 0, 0.3) : _at(t, 8, 8.4, Curves.easeOutBack);

    Widget limb(String name, Offset joint, double angle) => Positioned(
      left: joint.dx - 6,
      top: joint.dy - 3,
      child: Transform.rotate(angle: angle, alignment: const Alignment(0, -1 + 2 * 3 / 22), child: _svg(name, 12, 22)),
    );
    return [
      // The way there, which the walker uses up.
      for (var i = 0; i < 11; i++)
        if (56.0 + i * 15 case final at when !again && at > x + 12)
          Positioned(
            left: at - 2,
            top: 95,
            child: Transform.scale(
              scale: _at(t, 4.4 + i * 0.04, 4.6 + i * 0.04, Curves.easeOutBack),
              child: const DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF0503C)),
                child: SizedBox.square(dimension: 4),
              ),
            ),
          ),
      _pop('finder_pin', const Offset(253, 38 - 18), const Size(28, 36), pin, lift: 40 * (1 - drop)),
      Positioned(
        left: foot.dx - 15,
        top: foot.dy - 56,
        child: Transform.scale(
          scale: size,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 30,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Waves at the door.
                limb('finder_arm', const Offset(13, 23), 0.15 - swing * 0.7 + (2.5 + 0.25 * math.sin(t * 12) * _at(t, 8, 8.2) * (1 - _at(t, 8.7, 9))) * cheer),
                limb('finder_leg', const Offset(14, 38), swing * 0.6),
                limb('finder_leg', const Offset(16.5, 38), -swing * 0.6),
                _svg('finder_person', 30, 56),
                // Holds the phone up to search.
                limb('finder_phone', const Offset(15, 23), -0.15 + swing * 0.5 - 1.5 * phone),
              ],
            ),
          ),
        ),
      ),
      _pop('finder_thought', Offset(x + 24, 28), const Size(36, 36), thought),
      _pop('finder_found', Offset(x + 1, 32), const Size(22, 22), found),
      _pop('finder_lens', look + circle + const Offset(4, 4), const Size(44, 44), lens),
    ];
  }

  static Widget _svg(String name, double width, double height) => SvgPicture.asset('assets/icons/$name.svg', width: width, height: height);

  /// A picture around [center] that grows out of nothing with [scale].
  static Widget _pop(String name, Offset center, Size size, double scale, {double lift = 0}) => Positioned(
    left: center.dx - size.width / 2,
    top: center.dy - size.height / 2 - lift,
    child: Transform.scale(scale: math.max(0, scale), child: _svg(name, size.width, size.height)),
  );
}
