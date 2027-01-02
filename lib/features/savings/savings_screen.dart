import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import 'savings_goal.dart';
import 'savings_provider.dart';

Future<bool> _editGoal(BuildContext context, [SavingsGoal? g]) {
  final p = context.read<SavingsProvider>();
  return showFormSheet(
    context,
    title: context.t(g == null ? 'New savings goal' : 'Edit goal'),
    fields: (context, f) => [
      AppTextField(f, 'name', label: context.t('What are you saving for?'), initial: g?.name ?? '', required: true, maxLength: 80),
      NumberField(f, 'target', label: context.t('Target amount'), initial: g == null ? null : g.target / 100, prefix: context.read<SettingsProvider>().currency.symbol),
      DateField(f, 'date', label: context.t('Target date (optional)'), initial: g?.targetDate, optional: true),
    ],
    onSave: (f) async {
      final target = toMinor(f.number('target')!);
      if (target < 1) return context.t('Enter a valid number');
      await p.save(SavingsGoal(id: g?.id, name: f.text('name'), target: target, targetDate: f.values['date'] as DateTime?, createdAt: g?.createdAt ?? DateTime.now()));
      return null;
    },
  );
}

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SavingsProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final text = Theme.of(context).textTheme;
    return AppPage(
      title: context.t('Savings Tracker'),
      onAdd: () => _editGoal(context),
      addLabel: context.t('New goal'),
      body: LoadGate(
        providers: [p],
        builder: (context) => p.items.isEmpty
            ? EmptyState(icon: Icons.savings_outlined, title: context.t('No savings goals yet'), message: context.t('Create a goal and watch it grow.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: staggered([
                  HeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('Total saved')),
                        CountUp(
                          p.totalSaved / 100,
                          format: cur.format,
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  for (final g in p.items)
                    Builder(
                      key: ValueKey(g.id),
                      builder: (context) {
                        final saved = p.saved(g.id!);
                        return AppCard(
                          onTap: () => Navigator.push(
                            context,
                            RevealRoute<void>(
                              world: World.money,
                              origin: RevealRoute.originOf(context),
                              builder: (_) => GoalScreen(goalId: g.id!),
                            ),
                          ),
                          child: Row(
                            children: [
                              ProgressRing(
                                value: saved / g.target,
                                size: 72,
                                stroke: 7,
                                color: AppColors.gold,
                                child: FittedBox(child: Text('${(saved * 100 / g.target).floor()}%', style: text.titleSmall)),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(g.name, style: text.titleMedium),
                                    Text(context.t('{saved} of {target}', {'saved': cur.minor(saved), 'target': cur.minor(g.target)}), style: text.bodyMedium),
                                    Text(saved >= g.target ? context.t('Goal reached!') : context.t('{amount} remaining', {'amount': cur.minor(g.target - saved)}), style: text.labelLarge),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                        );
                      },
                    ),
                ]),
              ),
      ),
    );
  }
}

class GoalScreen extends StatelessWidget {
  const GoalScreen({super.key, required this.goalId});
  final int goalId;

  Future<void> _move(BuildContext context, {required bool deposit}) {
    final p = context.read<SavingsProvider>();
    return showFormSheet(
      context,
      title: context.t(deposit ? 'Add savings' : 'Withdraw'),
      fields: (context, f) => [
        NumberField(f, 'amount', label: context.t('Amount'), prefix: context.read<SettingsProvider>().currency.symbol),
        DateField(f, 'date', label: context.t('Date'), initial: dateOnly(DateTime.now()), last: DateTime.now()),
        AppTextField(f, 'note', label: context.t('Note (optional)')),
      ],
      onSave: (f) async {
        final amount = toMinor(f.number('amount')!);
        if (amount < 1) return context.t('Enter a valid number');
        if (!deposit && amount > p.saved(goalId)) return context.t('You cannot withdraw more than you have saved.');
        await p.contribute(Contribution(goalId: goalId, amount: deposit ? amount : -amount, date: f.value('date'), note: f.text('note')));
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SavingsProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final g = p.items.where((g) => g.id == goalId).firstOrNull;
    if (g == null) return const Scaffold();
    final saved = p.saved(goalId), left = g.target - saved, entries = p.of(goalId);
    final text = Theme.of(context).textTheme;
    final months = g.targetDate == null ? 0 : (daysBetween(DateTime.now(), g.targetDate!) / 30.44).ceil();
    return AppPage(
      title: g.name,
      actions: [
        ItemMenu(
          onEdit: () => _editGoal(context, g),
          onDelete: () async {
            final navigator = Navigator.of(context);
            if (await confirmDelete(context, g.name, () => p.remove(goalId))) navigator.pop();
          },
        ),
      ],
      body: ListView(
        padding: pagePadding,
        children: staggered([
          Center(
            child: ProgressRing(
              value: saved / g.target,
              size: 210,
              color: AppColors.gold,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(child: Text(cur.minor(saved), style: text.headlineSmall)),
                  Text(context.t('{n}% saved', {'n': (saved * 100 / g.target).floor()}), style: text.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                InfoRow(context.t('Target amount'), cur.minor(g.target)),
                InfoRow(context.t('Saved amount'), cur.minor(saved)),
                InfoRow(context.t('Remaining amount'), cur.minor(left < 0 ? 0 : left), strong: true),
                if (g.targetDate != null) InfoRow(context.t('Target date'), context.l10n.date(g.targetDate!)),
                if (left > 0 && months > 0) InfoRow(context.t('Save each month'), cur.minor((left / months).ceil())),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(onPressed: () => _move(context, deposit: true), icon: const Icon(Icons.add_rounded), label: Text(context.t('Add savings'))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52)),
                  onPressed: saved > 0 ? () => _move(context, deposit: false) : null,
                  child: Text(context.t('Withdraw')),
                ),
              ),
            ],
          ),
          SectionTitle(context.t('History')),
          if (entries.isEmpty) NoticeCard(context.t('No entries yet.')),
          for (final c in entries)
            AppCard(
              padding: EdgeInsets.zero,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${c.amount > 0 ? '+' : '−'}${cur.minor(c.amount.abs())}'),
                subtitle: Text([context.l10n.date(c.date), if (c.note.isNotEmpty) c.note].join(' · ')),
                trailing: IconButton(
                  tooltip: context.t('Delete'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => confirmDelete(context, cur.minor(c.amount.abs()), () => p.removeContribution(c.id!)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
