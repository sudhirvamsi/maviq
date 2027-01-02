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
import '../calculators/calculator_engine.dart';
import '../payments/due_payment.dart';
import '../payments/payments_screen.dart';
import 'loan.dart';
import 'loan_provider.dart';

Future<bool> _editLoan(BuildContext context, [Loan? l]) {
  final p = context.read<LoanProvider>();
  final symbol = context.read<SettingsProvider>().currency.symbol;
  return showFormSheet(
    context,
    title: context.t(l == null ? 'Add loan' : 'Edit loan'),
    fields: (context, f) {
      double? suggested() {
        final amount = f.number('principal'), rate = f.number('rate'), months = f.number('months');
        return amount == null || rate == null || months == null || amount <= 0 || months < 1 ? null : calculateEmi(amount, rate, months.round()).emi;
      }

      return [
        AppTextField(f, 'name', label: context.t('Loan name'), initial: l?.name ?? '', required: true, maxLength: 80),
        AppTextField(f, 'lender', label: context.t('Bank or lender'), initial: l?.lender ?? '', required: true, maxLength: 80),
        NumberField(f, 'principal', label: context.t('Principal amount'), initial: l == null ? null : l.principal / 100, prefix: symbol),
        NumberField(f, 'rate', label: context.t('Interest rate per year'), initial: l?.rate, max: 100, allowMin: true, suffix: '%'),
        NumberField(f, 'months', label: context.t('Loan duration in months'), initial: l?.months, max: 600, decimals: false),
        NumberField(f, 'emi', label: context.t('EMI amount'), initial: l == null ? null : l.emi / 100, prefix: symbol),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.calculate_outlined),
            label: Text(context.t('Calculate EMI for me')),
            onPressed: () {
              final emi = suggested();
              emi == null ? showSnack(context, context.t('Enter the amount, rate and duration first.')) : f.setText('emi', trimNum(emi));
            },
          ),
        ),
        DateField(f, 'start', label: context.t('Loan start date'), initial: l?.start ?? dateOnly(DateTime.now())),
        AppTextField(f, 'notes', label: context.t('Notes (optional)'), initial: l?.notes ?? '', maxLength: 500),
      ];
    },
    onSave: (f) async {
      final principal = toMinor(f.number('principal')!), emi = toMinor(f.number('emi')!);
      if (principal < 1 || emi < 1) return context.t('Enter a valid number');
      if (emi <= principal * f.number('rate')! / 1200) return context.t('This EMI does not cover the monthly interest, so the loan would never end.');
      await p.save(
        Loan(
          id: l?.id,
          name: f.text('name'),
          lender: f.text('lender'),
          principal: principal,
          rate: f.number('rate')!,
          months: f.number('months')!.round(),
          emi: emi,
          start: f.value('start'),
          notes: f.text('notes'),
        ),
      );
      return null;
    },
  );
}

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<LoanProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final text = Theme.of(context).textTheme;
    return AppPage(
      title: context.t('Loan Details'),
      onAdd: () => _editLoan(context),
      addLabel: context.t('Add loan'),
      body: LoadGate(
        providers: [p],
        builder: (context) => p.items.isEmpty
            ? EmptyState(icon: Icons.account_balance_outlined, title: context.t('No loans added'), message: context.t('Track EMIs and see exactly how much is left to pay.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: staggered([
                  HeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('Total remaining balance')),
                        CountUp(
                          p.totalRemaining / 100,
                          format: cur.format,
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  for (final l in p.items)
                    Builder(
                      key: ValueKey(l.id),
                      builder: (context) {
                        final ledger = p.ledger(l);
                        return AppCard(
                          onTap: () => Navigator.push(
                            context,
                            RevealRoute<void>(
                              world: World.money,
                              origin: RevealRoute.originOf(context),
                              builder: (_) => LoanScreen(loanId: l.id!),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.name, style: text.titleMedium),
                              Text(l.lender, style: text.bodySmall),
                              const SizedBox(height: 12),
                              ProgressBar(1 - ledger.remaining / l.principal, color: AppColors.slate),
                              const SizedBox(height: 8),
                              InfoRow(context.t('Remaining balance'), cur.minor(ledger.remaining), strong: true),
                              InfoRow(context.t('EMI amount'), cur.minor(l.emi)),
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

class LoanScreen extends StatelessWidget {
  const LoanScreen({super.key, required this.loanId});
  final int loanId;

  Future<void> _pay(BuildContext context, Loan l, int remaining) {
    final p = context.read<LoanProvider>();
    return showFormSheet(
      context,
      title: context.t('Record payment'),
      fields: (context, f) => [
        NumberField(f, 'amount', label: context.t('Amount'), initial: l.emi / 100, prefix: context.read<SettingsProvider>().currency.symbol),
        DateField(f, 'date', label: context.t('Date'), initial: dateOnly(DateTime.now()), first: l.start.isAfter(DateTime.now()) ? null : l.start, last: DateTime.now()),
        AppTextField(f, 'note', label: context.t('Note (optional)')),
      ],
      onSave: (f) async {
        final amount = toMinor(f.number('amount')!);
        if (amount < 1) return context.t('Enter a valid number');
        await p.pay(LoanPayment(loanId: loanId, amount: amount, date: f.value('date'), note: f.text('note')));
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<LoanProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final l = p.items.where((l) => l.id == loanId).firstOrNull;
    if (l == null) return const Scaffold();
    final ledger = p.ledger(l), payments = p.of(loanId);
    final text = Theme.of(context).textTheme;
    final done = 1 - ledger.remaining / l.principal;
    return AppPage(
      title: l.name,
      actions: [
        ItemMenu(
          onEdit: () => _editLoan(context, l),
          onDelete: () async {
            final navigator = Navigator.of(context);
            if (await confirmDelete(context, l.name, () => p.remove(loanId))) navigator.pop();
          },
        ),
      ],
      body: ListView(
        padding: pagePadding,
        children: staggered([
          Center(
            child: ProgressRing(
              value: done,
              size: 200,
              color: AppColors.slate,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(child: Text(cur.minor(ledger.remaining), style: text.headlineSmall)),
                  Text(context.t(ledger.remaining == 0 ? 'Loan closed' : 'remaining'), style: text.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                InfoRow(context.t('Lender'), l.lender),
                InfoRow(context.t('Principal amount'), cur.minor(l.principal)),
                InfoRow(context.t('Interest rate per year'), '${trimNum(l.rate)}%'),
                InfoRow(context.t('Duration'), context.t('{n} months', {'n': l.months})),
                InfoRow(context.t('EMI amount'), cur.minor(l.emi)),
                InfoRow(context.t('Start – end'), '${context.l10n.date(l.start)} – ${context.l10n.date(addMonths(l.start, l.months))}'),
                const Divider(height: 20),
                InfoRow(context.t('Total paid'), cur.minor(ledger.paid)),
                InfoRow(context.t('Towards principal'), cur.minor(ledger.principalPaid)),
                InfoRow(context.t('Towards interest'), cur.minor(ledger.interestPaid.round())),
                InfoRow(context.t('Remaining balance'), cur.minor(ledger.remaining), strong: true),
                if (l.notes.isNotEmpty) InfoRow(context.t('Notes'), l.notes),
              ],
            ),
          ),
          NoticeCard(context.t("Worked out on a monthly reducing balance. Your lender's statement may differ slightly.")),
          FilledButton.icon(onPressed: ledger.remaining == 0 ? null : () => _pay(context, l, ledger.remaining), icon: const Icon(Icons.payments_rounded), label: Text(context.t('Record payment'))),
          if (ledger.remaining > 0)
            TextButton.icon(
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(context.t('Set EMI due-date reminders')),
              onPressed: () {
                final today = dateOnly(DateTime.now());
                final draft = DuePayment(title: l.name, description: l.lender, category: 'Loan / EMI', amount: l.emi, dueDate: l.start, repeat: PaymentRepeat.monthly, createdAt: today);
                // The next EMI date from today, never the loan's own start date.
                final from = l.start.isAfter(today) ? l.start : addDays(today, -1);
                showPaymentForm(
                  context,
                  draft: DuePayment(title: l.name, description: l.lender, category: 'Loan / EMI', amount: l.emi, dueDate: draft.nextAfter(from)!, repeat: PaymentRepeat.monthly, createdAt: today),
                );
              },
            ),
          SectionTitle(context.t('Payment history')),
          if (payments.isEmpty) NoticeCard(context.t('No payments recorded yet.')),
          for (final x in payments)
            AppCard(
              padding: EdgeInsets.zero,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(cur.minor(x.amount)),
                subtitle: Text([context.l10n.date(x.date), if (x.note.isNotEmpty) x.note].join(' · ')),
                trailing: IconButton(
                  tooltip: context.t('Delete'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => confirmDelete(context, cur.minor(x.amount), () => p.removePayment(x.id!)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
