import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

class ChartBar {
  const ChartBar(this.label, this.values, {this.name});
  final String label;

  /// Said aloud and shown on touch where [label] is too short or left out.
  final String? name;
  final List<double> values;
}

/// Grouped bars that grow in on first build.
class BarsChart extends StatefulWidget {
  const BarsChart({super.key, required this.bars, required this.colors, required this.format, this.target, this.height = 190});
  final List<ChartBar> bars;
  final List<Color> colors;
  final String Function(double) format;
  final double? target;
  final double height;

  @override
  State<BarsChart> createState() => _BarsChartState();
}

class _BarsChartState extends State<BarsChart> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: scheme.onSurfaceVariant);
    var peak = widget.target ?? 0;
    for (final b in widget.bars) {
      for (final v in b.values) {
        if (v > peak) peak = v;
      }
    }
    if (peak <= 0) peak = 1;
    final width = widget.colors.length > 1 ? 9.0 : (widget.bars.length > 20 ? 5.0 : (widget.bars.length > 8 ? 8.0 : 16.0));
    return Semantics(
      label: widget.bars.map((b) => '${b.name ?? b.label}: ${b.values.map(widget.format).join(', ')}').join('; '),
      child: SizedBox(
        height: widget.height,
        child: BarChart(
          duration: Motion.of(context, Motion.slow),
          curve: Motion.curve,
          BarChartData(
            maxY: peak * 1.15,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: peak * 1.15 / 4,
              getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
            ),
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                if (widget.target != null) HorizontalLine(y: widget.target!, color: AppColors.gold, strokeWidth: 1.5, dashArray: [6, 5]),
              ],
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (v, _) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(widget.bars[v.toInt()].label, style: style),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => scheme.inverseSurface,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (g, _, rod, i) => BarTooltipItem(
                  '${widget.bars[g.x].name == null ? '' : '${widget.bars[g.x].name}\n'}${widget.format(widget.bars[g.x].values[i])}',
                  style.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            barGroups: [
              for (final (i, b) in widget.bars.indexed)
                BarChartGroupData(
                  x: i,
                  barsSpace: 3,
                  barRods: [
                    for (final (j, v) in b.values.indexed)
                      BarChartRodData(
                        toY: _shown || Motion.off(context) ? v : 0,
                        color: widget.colors[j],
                        width: width,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Line of dated values, spaced by real time between readings.
class TrendChart extends StatefulWidget {
  const TrendChart({super.key, required this.points, required this.format, required this.dateLabel, this.target, this.color});
  final List<(DateTime, double)> points;
  final String Function(double) format;
  final String Function(DateTime) dateLabel;
  final double? target;
  final Color? color;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.off(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ?? scheme.primary;
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: scheme.onSurfaceVariant);
    final first = widget.points.first.$1;
    double x(DateTime d) => d.difference(first).inHours / 24;
    final span = x(widget.points.last.$1);
    final all = [...widget.points.map((p) => p.$2), ?widget.target];
    final lo = all.reduce((a, b) => a < b ? a : b), hi = all.reduce((a, b) => a > b ? a : b);
    final pad = hi == lo ? 1.0 : (hi - lo) * 0.2;
    return Column(
      children: [
        Semantics(
          label: widget.points.map((p) => '${widget.dateLabel(p.$1)}: ${widget.format(p.$2)}').join('; '),
          child: SizedBox(
            height: 190,
            // Wipes in from the left so the line appears to be drawn.
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, child) => ClipRect(clipper: _WipeClipper(Motion.curve.transform(_c.value)), child: child),
              child: LineChart(
                LineChartData(
                  minX: span == 0 ? -1 : 0,
                  maxX: span == 0 ? 1 : span,
                  minY: lo - pad,
                  maxY: hi + pad,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1)),
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      if (widget.target != null) HorizontalLine(y: widget.target!, color: AppColors.gold, strokeWidth: 1.5, dashArray: [6, 5]),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    bottomTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40, minIncluded: false, maxIncluded: false, getTitlesWidget: (v, _) => Text(v.toStringAsFixed(1), style: style)),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => scheme.inverseSurface,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => [
                        for (final s in spots)
                          LineTooltipItem('${widget.format(s.y)}\n${widget.dateLabel(widget.points[s.spotIndex].$1)}', style.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [for (final p in widget.points) FlSpot(x(p.$1), p.$2)],
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: widget.points.length <= 31),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.dateLabel(first), style: style),
              if (span > 0) Text(widget.dateLabel(widget.points.last.$1), style: style),
            ],
          ),
        ),
      ],
    );
  }
}

class _WipeClipper extends CustomClipper<Rect> {
  _WipeClipper(this.t);
  final double t;
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -20, size.width * t + (t == 1 ? 20 : 0), size.height + 20);
  @override
  bool shouldReclip(_WipeClipper old) => old.t != t;
}

/// Donut that sweeps open.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.values, required this.colors, required this.center, this.size = 180});
  final List<double> values;
  final List<Color> colors;
  final Widget center;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, const Duration(milliseconds: 900)),
      curve: Motion.curve,
      builder: (_, t, child) => CustomPaint(painter: _DonutPainter(values, colors, t), child: child),
      child: Center(
        child: Padding(padding: EdgeInsets.all(size * 0.2), child: center),
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.t);
  final List<double> values;
  final List<Color> colors;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    final stroke = size.width * 0.13;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    const full = 3.141592653589793 * 2;
    final gap = values.length > 1 ? 0.03 : 0.0;
    var start = -full / 4;
    for (final (i, v) in values.indexed) {
      final sweep = v / total * full * t;
      canvas.drawArc(
        rect,
        start,
        (sweep - gap).clamp(0.005, full),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = colors[i % colors.length],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.values != values;
}
