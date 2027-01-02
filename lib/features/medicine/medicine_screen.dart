import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/services/permission_prompts.dart';
import 'medicine.dart';
import 'medicine_provider.dart';

class MedicineScreen extends StatelessWidget {
  const MedicineScreen({super.key});

  Future<void> _edit(BuildContext context, [Medicine? m]) async {
    final p = context.read<MedicineProvider>();
    final saved = await showFormSheet(
      context,
      title: context.t(m == null ? 'Add medicine' : 'Edit medicine'),
      fields: (context, f) {
        final times = f.init<List<int>>('times', m?.times ?? const [9 * 60]);
        final days = f.init<List<int>>('days', m?.weekdays ?? const [1, 2, 3, 4, 5, 6, 7]);
        void setTimes(Iterable<int> v) => f.set('times', v.toSet().toList()..sort());
        final label = Theme.of(context).textTheme.labelLarge;
        return [
          AppTextField(f, 'name', label: context.t('Medicine name'), initial: m?.name ?? '', required: true, maxLength: 80),
          AppTextField(f, 'dosage', label: context.t('Dosage, e.g. 1 tablet after food'), initial: m?.dosage ?? '', required: true, maxLength: 120),
          Text(context.t('Times each day'), style: label),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final t in times)
                InputChip(
                  label: Text(context.l10n.minute(t)),
                  onPressed: () async {
                    final v = await pickMinute(context, t);
                    if (v != null) setTimes([...times.where((e) => e != t), v]);
                  },
                  onDeleted: times.length == 1 ? null : () => setTimes(times.where((e) => e != t)),
                ),
              if (times.length < 8)
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: Text(context.t('Add time')),
                  onPressed: () async {
                    final v = await pickMinute(context, 21 * 60);
                    if (v != null) setTimes([...times, v]);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(context.t('Days'), style: label),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(context.l10n.weekday(DateTime(2024, 1, d))), // 1 Jan 2024 was a Monday.
                  selected: days.contains(d),
                  onSelected: (on) => f.set('days', on ? ([...days, d]..sort()) : days.where((e) => e != d).toList()),
                ),
            ],
          ),
          const SizedBox(height: 14),
          DateField(f, 'start', label: context.t('Start date'), initial: m?.start ?? dateOnly(DateTime.now())),
          DateField(f, 'end', label: context.t('End date (optional)'), initial: m?.end, optional: true),
          AppTextField(f, 'notes', label: context.t('Notes (optional)'), initial: m?.notes ?? '', maxLength: 500),
        ];
      },
      onSave: (f) async {
        final start = f.value<DateTime>('start');
        final end = f.values['end'] as DateTime?;
        if (f.value<List<int>>('days').isEmpty) return context.t('Choose at least one day.');
        if (end != null && end.isBefore(start)) return context.t('End date must be after the start date.');
        await p.save(
          Medicine(
            id: m?.id,
            name: f.text('name'),
            dosage: f.text('dosage'),
            times: f.value('times'),
            weekdays: f.value('days'),
            start: start,
            end: end,
            notes: f.text('notes'),
            active: m?.active ?? true,
          ),
        );
        return null;
      },
    );
    if (saved && context.mounted) await askForReminderPermissions(context);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: AppPage(
      title: context.t('Medicine Reminders'),
      onAdd: () => _edit(context),
      addLabel: context.t('Add medicine'),
      bottom: TabBar(
        tabs: [
          for (final t in ['Today', 'Medicines', 'History']) Tab(text: context.t(t)),
        ],
      ),
      body: LoadGate(
        providers: [context.watch<MedicineProvider>()],
        builder: (context) => TabBarView(children: [const _Today(), _medicines(context), const _History()]),
      ),
    ),
  );

  Widget _medicines(BuildContext context) {
    final p = context.watch<MedicineProvider>();
    final l = context.l10n;
    if (p.items.isEmpty) {
      return EmptyState(icon: Icons.medication_outlined, title: context.t('No medicines added'), message: context.t('Add a medicine to get reminders at the right time.'));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: staggered([
        for (final m in p.items)
          AppCard(
            key: ValueKey(m.id),
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            onTap: () => _edit(context, m),
            child: Row(
              children: [
                IconBadge(Icons.medication_rounded, color: m.active ? null : AppColors.slate),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: Theme.of(context).textTheme.titleMedium),
                      Text(m.dosage, style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        '${m.times.map(l.minute).join(', ')} · ${m.weekdays.length == 7 ? context.t('Every day') : m.weekdays.map((d) => l.weekday(DateTime(2024, 1, d))).join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text('${l.date(m.start)} – ${m.end == null ? context.t('No end date') : l.date(m.end!)}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Semantics(
                  label: context.t('Reminders on'),
                  child: Switch(value: m.active, onChanged: (v) => p.setActive(m, v)),
                ),
                ItemMenu(onEdit: () => _edit(context, m), onDelete: () => confirmDelete(context, m.name, () => p.remove(m.id!))),
              ],
            ),
          ),
      ]),
    );
  }
}

class _Today extends StatelessWidget {
  const _Today();

  /// A second tap on the same mark asks first: without its mark, the dose would
  /// be asked about again.
  Future<void> _mark(BuildContext context, Dose d, DoseStatus status) async {
    final p = context.read<MedicineProvider>();
    if (d.log?.status != status) return p.mark(d, status);
    final undo = await confirm(
      context,
      title: context.t(status == DoseStatus.taken ? 'Already marked as taken' : 'Already marked as skipped'),
      message: context.t('Remove the mark? You will then be reminded of this dose again.'),
      action: context.t('Remove mark'),
    );
    if (undo) await p.mark(d, null);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MedicineProvider>();
    final doses = p.dosesOn(DateTime.now());
    if (doses.isEmpty) return EmptyState(icon: Icons.event_available_rounded, title: context.t('No doses today'));
    final taken = doses.where((d) => d.log?.status == DoseStatus.taken).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: staggered([
        const RingCheck(),
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('{done} of {total} doses taken', {'done': taken, 'total': doses.length}), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              ProgressBar(taken / doses.length, color: const Color(0xFFE3BE6C), background: Colors.white24),
            ],
          ),
        ),
        for (final d in doses)
          AppCard(
            key: ValueKey((d.medicine.id, d.at)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(d.medicine.name, style: Theme.of(context).textTheme.titleMedium)),
                    Text(context.l10n.time(d.at), style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
                Text(d.medicine.dosage, style: Theme.of(context).textTheme.bodyMedium),
                if (d.log == null && d.at.isBefore(DateTime.now()))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(context.t('Did you take it? Please mark it below.'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.check_rounded, size: 18),
                      label: Text(context.t('Taken')),
                      selected: d.log?.status == DoseStatus.taken,
                      onSelected: (_) => _mark(context, d, DoseStatus.taken),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.close_rounded, size: 18),
                      label: Text(context.t('Skipped')),
                      selected: d.log?.status == DoseStatus.skipped,
                      onSelected: (_) => _mark(context, d, DoseStatus.skipped),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ]),
    );
  }
}

class _History extends StatelessWidget {
  const _History();
  @override
  Widget build(BuildContext context) {
    final p = context.watch<MedicineProvider>();
    if (p.logs.isEmpty) return EmptyState(icon: Icons.history_rounded, title: context.t('No history yet'), message: context.t('Doses you mark as taken or skipped appear here.'));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: p.logs.length,
      itemBuilder: (_, i) {
        final log = p.logs[i];
        final taken = log.status == DoseStatus.taken;
        final m = p.byId(log.medicineId);
        return AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(taken ? Icons.check_circle_rounded : Icons.cancel_rounded, color: taken ? AppColors.income : AppColors.expense),
            title: Text(m?.name ?? ''),
            subtitle: Text(context.l10n.dateTime(log.scheduledAt)),
            trailing: Text(context.t(taken ? 'Taken' : 'Skipped')),
          ),
        );
      },
    );
  }
}
