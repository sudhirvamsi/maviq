import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import '../health/health_profile_provider.dart';
import 'weight_log.dart';
import 'weight_provider.dart';

class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});
  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  int _days = 30;

  Future<void> _edit([WeightLog? w]) {
    final p = context.read<WeightProvider>();
    return showFormSheet(
      context,
      title: context.t(w == null ? 'Record weight' : 'Edit weight'),
      fields: (context, f) => [
        NumberField(f, 'kg', label: context.t('Weight'), initial: w?.kg, min: 2, max: 500, allowMin: true, suffix: 'kg'),
        DateField(f, 'date', label: context.t('Date'), initial: w?.date ?? dateOnly(DateTime.now()), last: DateTime.now()),
        AppTextField(f, 'note', label: context.t('Note (optional)'), initial: w?.note ?? ''),
      ],
      onSave: (f) async {
        final date = f.value<DateTime>('date');
        final existing = p.on(date);
        if (existing != null && existing.id != w?.id) return context.t('A weight is already saved for this date. Edit that entry instead.');
        await p.save(WeightLog(id: w?.id, date: date, kg: f.number('kg')!, note: f.text('note')));
        return null;
      },
    );
  }

  Future<void> _target() {
    final p = context.read<HealthProfileProvider>();
    return showFormSheet(
      context,
      title: context.t('Target weight'),
      fields: (context, f) => [NumberField(f, 'kg', label: context.t('Target weight'), initial: p.profile.targetWeight, min: 2, max: 500, allowMin: true, required: false, suffix: 'kg')],
      onSave: (f) async {
        await p.update({'target_weight': f.number('kg')});
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WeightProvider>();
    final h = context.watch<HealthProfileProvider>();
    final text = Theme.of(context).textTheme;
    final target = h.profile.targetWeight;
    String kg(num v) => '${trimNum(v, 1)} kg';
    String signed(double v) => '${v > 0 ? '+' : (v < 0 ? '−' : '')}${kg(v.abs())}';
    return AppPage(
      title: context.t('Weight Tracker'),
      onAdd: _edit,
      addLabel: context.t('Record weight'),
      actions: [IconButton(tooltip: context.t('Target weight'), icon: const Icon(Icons.flag_outlined), onPressed: _target)],
      body: LoadGate(
        providers: [p, h],
        builder: (context) {
          if (p.items.isEmpty) return EmptyState(icon: Icons.monitor_weight_outlined, title: context.t('No weight recorded yet'), message: context.t('Record your weight to see how it changes.'));
          final points = p.since(addDays(DateTime.now(), -_days + 1));
          final latest = p.latest!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: staggered([
              HeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${context.t('Latest')} · ${context.l10n.relative(latest.date)}'),
                    CountUp(
                      latest.kg,
                      format: (v) => '${v.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(context.t('Since you started: {change}', {'change': signed(latest.kg - p.items.last.kg)})),
                    if (target != null) Text(context.t('Target {target} · {left} to go', {'target': kg(target), 'left': kg((latest.kg - target).abs())})),
                  ],
                ),
              ),
              FilterChips<int>(options: {7: context.t('Week'), 30: context.t('Month'), 90: context.t('3 months'), 365: context.t('Year')}, value: _days, onChanged: (v) => setState(() => _days = v)),
              AppCard(
                child: points.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(context.t('No entries in this period.'), textAlign: TextAlign.center),
                      )
                    : TrendChart(key: ValueKey(_days), points: [for (final w in points) (w.date, w.kg)], format: kg, dateLabel: context.l10n.dayMonth, target: target),
              ),
              SectionTitle(context.t('History')),
              for (final (i, w) in p.items.indexed)
                AppCard(
                  key: ValueKey(w.id),
                  padding: EdgeInsets.zero,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.only(left: 16, right: 4),
                    leading: const IconBadge(Icons.monitor_weight_rounded, size: 40),
                    title: Text(kg(w.kg), style: text.titleSmall),
                    subtitle: Text([context.l10n.date(w.date), if (i + 1 < p.items.length) signed(w.kg - p.items[i + 1].kg), if (w.note.isNotEmpty) w.note].join(' · ')),
                    trailing: ItemMenu(onEdit: () => _edit(w), onDelete: () => confirmDelete(context, '${kg(w.kg)}, ${context.l10n.date(w.date)}', () => p.remove(w.id!))),
                  ),
                ),
              const HealthDisclaimer(),
            ]),
          );
        },
      ),
    );
  }
}
