import 'dart:ui' show ImageFilter;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/worlds.dart';
import 'liquid_touch.dart';
import 'live_blur.dart';
import 'system_glass.dart';

/// How far the surrounding card is pressed, for icons that react to the touch.
class PressScope extends InheritedWidget {
  const PressScope({super.key, required this.press, required super.child});
  final Animation<double> press;

  static Animation<double>? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PressScope>()?.press;

  @override
  bool updateShouldNotify(PressScope old) => old.press != press;
}

/// Glass surface that answers a touch: it swells and stretches like liquid,
/// wobbles back, and glows under the finger.
class Glass extends StatefulWidget {
  const Glass({super.key, required this.child, required this.shape, this.onTap, this.onLongPress, this.color, this.gradient, this.blur = true});
  final Widget child;
  final OutlinedBorder shape;
  final VoidCallback? onTap, onLongPress;
  final Color? color;
  final Gradient? gradient;

  /// Off for controls that already sit on a pane of glass.
  final bool blur;

  @override
  State<Glass> createState() => _GlassState();
}

class _GlassState extends State<Glass> with SingleTickerProviderStateMixin {
  /// 0 at rest, 1 fully pressed. Unbounded so that the spring can overshoot.
  late final _press = AnimationController.unbounded(vsync: this);
  Offset _touch = Offset.zero;
  final _liquid = GlobalKey<LiquidTouchState>();

  void _to(double target) {
    if (Motion.off(context)) return;
    _press.animateWith(SpringSimulation(SpringDescription(mass: 1, stiffness: target == 1 ? 700 : 320, damping: target == 1 ? 40 : 15), _press.value, target, _press.velocity));
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tappable = widget.onTap != null || widget.onLongPress != null;
    final surface = Material(
      type: MaterialType.transparency,
      shape: widget.shape,
      // The glow keeps inside the shape by itself; only ripples of tappable rows
      // inside a still card, and the edge stripe of coloured cards, need cutting off.
      // Cutting is slow, so other cards go without.
      clipBehavior: tappable && widget.color == null ? Clip.none : Clip.antiAlias,
      child: Ink(
        decoration: ShapeDecoration(shape: widget.shape, color: widget.color, gradient: widget.color == null ? (widget.gradient ?? WorldStyle.glass) : null),
        child: tappable
            ? InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onTapDown: (d) {
                  _touch = d.localPosition;
                  _to(1);
                  _liquid.currentState?.press(d.globalPosition);
                },
                onTapUp: (_) {
                  _to(0);
                  _liquid.currentState?.release();
                },
                // The stretch goes on while the finger is down; LiquidTouch ends it.
                onTapCancel: () => _to(0),
                onTap: widget.onTap,
                onLongPress: widget.onLongPress,
                child: CustomPaint(
                  painter: _GlowPainter(_press, () => _touch, Theme.of(context).colorScheme.primary, widget.shape),
                  child: PressScope(press: _press, child: widget.child),
                ),
              )
            : widget.child,
      ),
    );
    final glass = widget.blur && widget.color == null && widget.gradient == null
        ? Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: ClipPath(
                  clipper: ShapeBorderClipper(shape: widget.shape),
                  child: const FrostedBackdrop(),
                ),
              ),
              surface,
            ],
          )
        : surface;
    final pane = CustomPaint(foregroundPainter: RimPainter(widget.shape, WorldStyle.rim), child: glass);
    // Pressed by the InkWell, so a button inside the card does not move the card.
    return tappable ? LiquidTouch(key: _liquid, auto: false, child: pane) : pane;
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.press, this.touch, this.color, this.shape) : super(repaint: press);
  final Animation<double> press;
  final Offset Function() touch;
  final Color color;
  final OutlinedBorder shape;

  @override
  void paint(Canvas canvas, Size size) {
    final v = press.value.clamp(0.0, 1.0);
    if (v == 0) return;
    final r = size.longestSide * (0.35 + 0.35 * v);
    canvas.drawPath(
      shape.getOuterPath(Offset.zero & size),
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.22 * v),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: touch(), radius: r)),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.color != color;
}

/// Glass that floats over the content and blurs that too: the bar and sheets.
class Frost extends StatelessWidget {
  const Frost({super.key, required this.shape, required this.child, this.opacity = 0.42, this.system = false});
  final OutlinedBorder shape;
  final Widget child;
  final double opacity;

  /// Use the phone's own glass where it has one. Only for a capsule that stays put.
  final bool system;

  @override
  Widget build(BuildContext context) {
    // Flutter cannot blur the phone's glass, so it makes way when a sheet, a
    // dialog or another screen comes on top.
    final onTop = system && TickerMode.valuesOf(context).enabled && (ModalRoute.isCurrentOf(context) ?? true);
    return ListenableBuilder(
      listenable: Listenable.merge([LiveBlur.instance, SystemGlass.instance]),
      child: Material(type: MaterialType.transparency, child: child),
      builder: (_, pane) {
        final live = LiveBlur.instance.value;
        final native = onTop && live && SystemGlass.instance.value;
        final clipper = ShapeBorderClipper(shape: shape);
        return Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: native
                  ? const SystemGlassView()
                  : ClipPath(
                      clipper: clipper,
                      child: BackdropFilter(
                        enabled: live,
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: ColoredBox(color: Colors.white.withValues(alpha: live ? opacity : 0.97)),
                      ),
                    ),
            ),
            ClipPath(
              clipper: clipper,
              // The phone's glass has an edge of its own.
              child: CustomPaint(foregroundPainter: native ? null : RimPainter(shape, WorldStyle.rim), child: pane),
            ),
          ],
        );
      },
    );
  }
}

/// Matte glass behind the top of a page. It is not there at rest and comes in as
/// the content scrolls beneath it: [scrolled] goes from 0 to 1.
class TopGlass extends StatelessWidget {
  const TopGlass({super.key, required this.scrolled, required this.child});
  final ValueNotifier<double> scrolled;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([LiveBlur.instance, scrolled]),
    child: child,
    builder: (_, content) {
      final live = LiveBlur.instance.value, v = scrolled.value;
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
              child: BackdropFilter(
                enabled: live && v > 0,
                filter: ImageFilter.blur(sigmaX: 22 * v, sigmaY: 22 * v),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [for (final a in live ? const [0.88, 0.74] : const [0.97, 0.97]) const Color(0xFFF1F6FE).withValues(alpha: a * v)],
                    ),
                    border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.8 * v))),
                  ),
                ),
              ),
            ),
          ),
          content!,
        ],
      );
    },
  );
}

/// Bottom sheet of frosted glass.
Future<T?> showGlassSheet<T>({required BuildContext context, required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  elevation: 0,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x4D12306B),
  builder: (context) => Frost(
    opacity: 0.66,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 5,
          margin: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: const Color(0x4012306B), borderRadius: BorderRadius.circular(3)),
        ),
        Flexible(child: builder(context)),
      ],
    ),
  ),
);
