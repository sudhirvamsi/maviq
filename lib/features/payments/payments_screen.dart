import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/month_picker.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import '../../shared/services/permission_prompts.dart';
import '../accounts/account_field.dart';
import '../expenses/money_transaction.dart';
import 'due_payment.dart';
import 'payment_provider.dart';

const _stateColors = {DueState.overdue: AppColors.expense, DueState.today: AppColors.gold, DueState.soon: Color(0xFFD98A2B), DueState.later: AppColors.slate, DueState.paid: AppColors.income};

/// "5 days overdue", "Due today", "Due tomorrow" or "12 days left".
String dueText(BuildContext context, DateTime due, DateTime today) => switch (daysBetween(today, due)) {
  -1 => context.t('1 day overdue'),
  < 0 && final n => context.t('{n} days overdue', {'n': -n}),
  0 => context.t('Due today'),
  1 => context.t('Due tomorrow'),
  final n => context.t('{n} days left', {'n': n}),
};

/// [draft] pre-fills a new payment, e.g. from a loan's EMI.
Future<bool> showPaymentForm(BuildContext context, {DuePayment? payment, DuePayment? draft}) async {
  final p = context.read<PaymentProvider>();
  final from = payment ?? draft;
  var remind = false;
  final saved = await showFormSheet(
    context,
    title: context.t(payment == null ? 'Add due date' : 'Edit due date'),
    fields: (context, f) {
      final days = f.init<List<int>>('days', from?.remindDays ?? DuePayment.defaultRemindDays);
      return [
        AppTextField(f, 'title', label: context.t('What is the payment for?'), initial: from?.title ?? '', required: true, maxLength: 80),
        NumberField(f, 'amount', label: context.t('Amount'), initial: from == null || from.amount == 0 ? null : from.amount / 100, prefix: context.read<SettingsProvider>().currency.symbol),
        DateField(f, 'due', label: context.t('Due date'), initial: from?.dueDate),
        ChoiceField<PaymentRepeat>(f, 'repeat', label: context.t('Repeats'), options: {for (final r in PaymentRepeat.values) r: context.t(r.label)}, initial: from?.repeat ?? PaymentRepeat.once),
        ChoiceField<String>(
          f,
          'category',
          label: context.t('Category'),
          options: {for (final c in DuePayment.categories.keys) c: context.t(c)},
          icons: DuePayment.categories,
          initial: from?.category ?? DuePayment.categories.keys.first,
        ),
        AppTextField(f, 'description', label: context.t('Description (optional)'), initial: from?.description ?? '', lines: 2, maxLength: 500),
        SwitchField(f, 'remind', label: context.t('Remind me'), initial: from?.remind ?? true),
        if (f.values['remind'] == true) ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final d in DuePayment.defaultRemindDays)
                FilterChip(
                  label: Text(context.t(d == 1 ? '1 day before' : '{n} days before', {'n': d})),
                  selected: days.contains(d),
                  onSelected: (on) => f.set('days', on ? ([...days, d]..sort((a, b) => b - a)) : days.where((e) => e != d).toList()),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 14),
            child: Text(context.t('You also get a reminder on the due date, and once more if it becomes overdue.'), style: Theme.of(context).textTheme.bodySmall),
          ),
          TimeField(f, 'time', label: context.t('Reminder time'), initial: from?.remindMinute ?? 540),
        ],
      ];
    },
    onSave: (f) async {
      final amount = toMinor(f.number('amount')!);
      if (amount < 1) return context.t('Enter a valid number');
      final due = f.value<DateTime>('due');
      remind = f.value('remind');
      await p.save(
        DuePayment(
          id: payment?.id,
          title: f.text('title'),
          description: f.text('description'),
          category: f.value('category'),
          amount: amount,
          dueDate: due,
          // Keep the original day of month unless the user picks a new date.
          anchor: payment != null && sameDay(due, payment.dueDate) ? payment.anchor : due,
          repeat: f.value('repeat'),
          remind: remind,
          remindDays: f.value('days'),
          remindMinute: f.values['time'] as int? ?? from?.remindMinute ?? 540,
          isPaid: payment?.isPaid ?? false,
          createdAt: payment?.createdAt ?? DateTime.now(),
        ),
      );
      return null;
    },
  );
  if (saved && remind && context.mounted) await askForReminderPermissions(context);
  return saved;
}

Future<void> showMarkPaidForm(BuildContext context, DuePayment payment) {
  final p = context.read<PaymentProvider>();
  return showFormSheet(
    context,
    title: context.t('Mark as paid'),
    saveLabel: context.t('Mark as paid'),
    fields: (context, f) => [
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text('${payment.title} · ${context.l10n.date(payment.dueDate)}', style: Theme.of(context).textTheme.titleSmall),
      ),
      NumberField(f, 'amount', label: context.t('Amount paid'), initial: payment.amount / 100, prefix: context.read<SettingsProvider>().currency.symbol),
      DateField(f, 'on', label: context.t('Paid on'), initial: dateOnly(DateTime.now()), last: DateTime.now()),
      SwitchField(f, 'expense', label: context.t('Also add to expenses'), initial: true),
      if (f.values['expense'] == true) ChoiceField<String>(f, 'method', label: context.t('Payment method'), options: {for (final m in MoneyTransaction.methods) m: context.t(m)}, initial: 'UPI'),
      if (f.values['expense'] == true) AccountField(f, isNew: true),
    ],
    onSave: (f) async {
      final amount = toMinor(f.number('amount')!);
      if (amount < 1) return context.t('Enter a valid number');
      if (f.value<bool>('expense') && AccountField.missing(f)) return context.t('Choose a bank account, or None.');
      final on = f.value<DateTime>('on');
      await p.markPaid(
        payment,
        amount: amount,
        paidOn: on,
        expense: f.value<bool>('expense')
            ? MoneyTransaction(
                isIncome: false,
                amount: amount,
                category: DuePayment.expenseCategory(payment.category),
                method: f.value('method'),
                date: on,
                note: payment.title,
                accountId: AccountField.chosen(f),
                createdAt: DateTime.now(),
              )
            : null,
      );
      return null;
    },
  );
}

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: AppPage(
      title: context.t('Due Dates & Payments'),
      onAdd: () => showPaymentForm(context),
      addLabel: context.t('Add due date'),
      bottom: TabBar(
        tabs: [
          Tab(text: context.t('List')),
          Tab(text: context.t('Calendar')),
          Tab(text: context.t('History')),
        ],
      ),
      body: LoadGate(
        providers: [context.watch<PaymentProvider>()],
        builder: (context) => const TabBarView(children: [_ListTab(), _CalendarTab(), _HistoryTab()]),
      ),
    ),
  );
}

class _ListTab extends StatelessWidget {
  const _ListTab();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PaymentProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final today = dateOnly(DateTime.now());
    if (p.pending.isEmpty) {
      return EmptyState(icon: Icons.event_available_rounded, title: context.t('No payments due'), message: context.t('Add bills, rent, EMIs or fees and get reminders 7, 3 and 1 day before.'));
    }
    final overdue = p.inState(today, {DueState.overdue});
    final dueToday = p.inState(today, {DueState.today});
    final upcoming = p.inState(today, {DueState.soon, DueState.later});
    final month = upcoming.where((e) => e.daysLeft(today) <= 30);
    var index = 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Entrance(
          child: HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('Total upcoming payments')),
                CountUp(
                  PaymentProvider.total(upcoming) / 100,
                  format: cur.format,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                _HeroLine(context.t('Next 30 days'), cur.minor(PaymentProvider.total(month))),
                _HeroLine(context.t('Due today'), cur.minor(PaymentProvider.total(dueToday))),
                _HeroLine(context.t('Overdue'), cur.minor(PaymentProvider.total(overdue))),
              ],
            ),
          ),
        ),
        for (final (title, list) in [('Overdue', overdue), ('Due today', dueToday), ('Upcoming', upcoming)])
          if (list.isNotEmpty) ...[
            SectionTitle('${context.t(title)} (${list.length})'),
            for (final e in list)
              Entrance(
                key: ValueKey(e.id),
                index: ++index,
                child: PaymentCard(payment: e),
              ),
          ],
      ],
    );
  }
}

class _HeroLine extends StatelessWidget {
  const _HeroLine(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

/// Coloured by urgency, and always labelled in words as well.
class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.payment});
  final DuePayment payment;

  @override
  Widget build(BuildContext context) {
    final cur = context.watch<SettingsProvider>().currency;
    final today = dateOnly(DateTime.now());
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final state = payment.state(today);
    final color = _stateColors[state]!;
    final urgent = state != DueState.later;
    return AppCard(
      padding: EdgeInsets.zero,
      color: urgent ? Color.alphaBlend(color.withValues(alpha: 0.09), scheme.surfaceContainerLowest) : null,
      onTap: () => showPaymentForm(context, payment: payment),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 5)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 2, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(DuePayment.categories[payment.category] ?? Icons.receipt_long_rounded, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(payment.title, style: text.titleMedium),
                        Text([context.l10n.date(payment.dueDate), if (payment.repeat != PaymentRepeat.once) context.t(payment.repeat.label)].join(' · '), style: text.bodySmall),
                      ],
                    ),
                  ),
                  ItemMenu(
                    onEdit: () => showPaymentForm(context, payment: payment),
                    onDelete: () => confirmDelete(context, payment.title, () => context.read<PaymentProvider>().remove(payment.id!)),
                  ),
                ],
              ),
              if (payment.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 12),
                  child: Text(payment.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(cur.minor(payment.amount), style: text.titleLarge),
                    StatePill(state: state, label: dueText(context, payment.dueDate, today)),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
                      onPressed: () => showMarkPaidForm(context, payment),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(context.t('Mark as paid')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatePill extends StatelessWidget {
  const StatePill({super.key, required this.state, required this.label});
  final DueState state;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = _stateColors[state]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (state) {
              DueState.overdue => Icons.error_rounded,
              DueState.today => Icons.today_rounded,
              DueState.soon => Icons.schedule_rounded,
              DueState.later => Icons.event_rounded,
              DueState.paid => Icons.check_circle_rounded,
            },
            size: 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _CalendarTab extends StatefulWidget {
  const _CalendarTab();
  @override
  State<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<_CalendarTab> with AutomaticKeepAliveClientMixin {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = dateOnly(DateTime.now());

  @override
  bool get wantKeepAlive => true;

  void _show(DateTime month) => setState(() {
    _month = month;
    final now = DateTime.now();
    _selected = now.year == month.year && now.month == month.month ? dateOnly(now) : month;
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.watch<PaymentProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final text = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());
    final byDay = p.calendar(_month, today);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = _month.weekday % 7; // Weeks start on Sunday.
    final selected = byDay[dateKey(_selected)] ?? const <CalendarDue>[];
    final unpaid = byDay.values.expand((e) => e).where((e) => e.state != DueState.paid).fold(0, (a, e) => a + e.amount);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        MonthPicker(month: _month, onChanged: _show),
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
          child: Column(
            children: [
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      // 7 Jan 2024 was a Sunday.
                      child: Text(context.l10n.weekday(DateTime(2024, 1, 7 + i)), textAlign: TextAlign.center, maxLines: 1, style: text.labelSmall),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: Motion.of(context, Motion.medium),
                child: Column(
                  key: ValueKey(_month),
                  children: [
                    for (var row = 0; row * 7 < offset + days; row++)
                      Row(
                        children: [
                          for (var col = 0; col < 7; col++)
                            Expanded(
                              child: () {
                                final n = row * 7 + col - offset + 1;
                                if (n < 1 || n > days) return const SizedBox(height: 52);
                                final d = DateTime(_month.year, _month.month, n);
                                return _DayCell(day: d, dues: byDay[dateKey(d)] ?? const [], selected: sameDay(d, _selected), isToday: sameDay(d, today), onTap: () => setState(() => _selected = d));
                              }(),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const Divider(height: 20),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final (s, label) in const [(DueState.overdue, 'Overdue'), (DueState.today, 'Due today'), (DueState.soon, 'Within 7 days'), (DueState.later, 'Later'), (DueState.paid, 'Paid')])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 9, color: _stateColors[s]),
                        const SizedBox(width: 5),
                        Text(context.t(label), style: text.labelSmall),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        AppCard(child: InfoRow(context.t('To pay this month'), cur.minor(unpaid), strong: true)),
        SectionTitle(context.l10n.relative(_selected)),
        if (selected.isEmpty) NoticeCard(context.t('Nothing due on this day.'), icon: Icons.event_available_rounded),
        for (final e in selected)
          AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            onTap: () => showPaymentForm(context, payment: e.payment),
            child: ListTile(
              leading: IconBadge(DuePayment.categories[e.payment.category] ?? Icons.receipt_long_rounded, color: _stateColors[e.state], size: 40),
              title: Text(e.payment.title),
              subtitle: Text(e.state == DueState.paid ? context.t('Paid') : '${context.t('Pending')} · ${dueText(context, e.date, today)}'),
              trailing: Text(cur.minor(e.amount), style: text.titleSmall),
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.dues, required this.selected, required this.isToday, required this.onTap});
  final DateTime day;
  final List<CalendarDue> dues;
  final bool selected, isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: [context.l10n.date(day), for (final d in dues) d.payment.title].join(', '),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.fast),
          height: 48,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : (dues.isEmpty ? null : _stateColors[dues.first.state]!.withValues(alpha: 0.14)),
            borderRadius: BorderRadius.circular(14),
            border: isToday ? Border.all(color: scheme.primary, width: 1.5) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                style: TextStyle(fontWeight: dues.isEmpty && !isToday ? FontWeight.w500 : FontWeight.w600, color: selected ? scheme.onPrimary : scheme.onSurface),
              ),
              SizedBox(
                height: 7,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final d in dues.take(3))
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(color: selected ? scheme.onPrimary : _stateColors[d.state], shape: BoxShape.circle),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PaymentProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final text = Theme.of(context).textTheme;
    if (p.records.isEmpty) {
      return EmptyState(icon: Icons.history_rounded, title: context.t('No payments made yet'), message: context.t('Payments you mark as paid appear here.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: p.records.length,
      itemBuilder: (_, i) {
        final r = p.records[i];
        final payment = p.byId(r.paymentId);
        if (payment == null) return const SizedBox();
        final late = daysBetween(r.dueDate, r.paidOn);
        return Entrance(
          key: ValueKey(r.id),
          index: i,
          child: AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              children: [
                IconBadge(DuePayment.categories[payment.category] ?? Icons.receipt_long_rounded, color: AppColors.income, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(payment.title, style: text.titleSmall),
                      Text(context.t('Due {date}', {'date': context.l10n.date(r.dueDate)}), style: text.bodySmall),
                      Text('${context.t('Paid on {date}', {'date': context.l10n.date(r.paidOn)})}${late > 0 ? ' · ${context.t('{n} days late', {'n': late})}' : ''}', style: text.bodySmall),
                    ],
                  ),
                ),
                Text(cur.minor(r.amount), style: text.titleSmall),
                PopupMenuButton<VoidCallback>(
                  onSelected: (f) => f(),
                  itemBuilder: (_) => [
                    if (p.isLatest(r))
                      PopupMenuItem(
                        value: () async {
                          final ok = await confirm(
                            context,
                            title: context.t('Mark as pending?'),
                            message: context.t('This payment becomes unpaid again. If it was added to your expenses, that entry is removed too.'),
                            action: context.t('Mark as pending'),
                          );
                          if (ok) await p.markPending(r);
                        },
                        child: Text(context.t('Mark as pending')),
                      ),
                    PopupMenuItem(
                      value: () => confirmDelete(context, context.t('{name} and its full history', {'name': payment.title}), () => p.remove(payment.id!)),
                      child: Text(context.t('Delete')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Home dashboard block: overdue and today's payments first, then the next ones.
class PaymentsOverview extends StatelessWidget {
  const PaymentsOverview({super.key, required this.onOpen});
  final void Function(BuildContext) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PaymentProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final today = dateOnly(DateTime.now());
    final text = Theme.of(context).textTheme;
    final overdue = p.inState(today, {DueState.overdue}), dueToday = p.inState(today, {DueState.today});
    final month = p.inState(today, {DueState.soon, DueState.later}).where((e) => e.daysLeft(today) <= 30);
    final next = p.pending.where((e) => e.daysLeft(today) <= 30).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.t('Upcoming payments'), action: context.t('See all'), onAction: () => onOpen(context)),
        Builder(
          builder: (context) => AppCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            onTap: () => onOpen(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overdue.isNotEmpty) InfoRow('${context.t('Overdue')} (${overdue.length})', cur.minor(PaymentProvider.total(overdue)), color: Theme.of(context).colorScheme.error),
                if (dueToday.isNotEmpty) InfoRow('${context.t('Due today')} (${dueToday.length})', cur.minor(PaymentProvider.total(dueToday))),
                InfoRow(context.t('Next 30 days'), cur.minor(PaymentProvider.total(month)), strong: true),
                if (next.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(context.t('Nothing due in the next 30 days.'), style: text.bodySmall),
                  )
                else
                  const Divider(height: 16),
                for (final e in next)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: StatePill(state: e.state(today), label: dueText(context, e.dueDate, today)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
