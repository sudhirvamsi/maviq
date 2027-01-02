import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/month_picker.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import '../accounts/account_field.dart';
import '../accounts/bank_account_provider.dart';
import 'money_transaction.dart';
import 'transaction_provider.dart';

/// A [tx] without an id pre-fills a new entry, e.g. from a bank message.
/// [onSaved] gets its number.
Future<bool> showTransactionForm(BuildContext context, {MoneyTransaction? tx, bool income = false, ValueChanged<int>? onSaved}) {
  final p = context.read<TransactionProvider>();
  final symbol = context.read<SettingsProvider>().currency.symbol;
  return showFormSheet(
    context,
    title: context.t(tx?.id == null ? 'Add transaction' : 'Edit transaction'),
    fields: (context, f) {
      final isIncome = f.init<bool>('income', tx?.isIncome ?? income);
      f.init<String>('method', tx?.method ?? 'Cash');
      final categories = isIncome ? MoneyTransaction.incomeCategories : MoneyTransaction.expenseCategories;
      return [
        ChoiceField<bool>(f, 'income', label: context.t('Type'), options: {false: context.t('Expense'), true: context.t('Income')}, initial: isIncome),
        NumberField(f, 'amount', label: context.t('Amount'), initial: tx == null ? null : tx.amount / 100, prefix: symbol),
        ChoiceField<String>(
          f,
          // Separate keys keep each type's choice when switching back and forth.
          isIncome ? 'incomeCategory' : 'expenseCategory',
          label: context.t('Category'),
          options: {for (final c in categories.keys) c: context.t(c)},
          icons: categories,
          initial: tx != null && tx.isIncome == isIncome && categories.containsKey(tx.category) ? tx.category : categories.keys.first,
        ),
        DateField(f, 'date', label: context.t('Date'), initial: tx?.date ?? dateOnly(DateTime.now())),
        ChoiceField<String>(f, 'method', label: context.t('Payment method'), options: {for (final m in MoneyTransaction.methods) m: context.t(m)}, initial: tx?.method ?? 'Cash'),
        AccountField(f, isNew: tx?.id == null, accountId: tx?.accountId),
        AppTextField(f, 'note', label: context.t('Note (optional)'), initial: tx?.note ?? ''),
      ];
    },
    onSave: (f) async {
      final amount = toMinor(f.number('amount')!);
      if (amount < 1) return context.t('Enter a valid number');
      if (AccountField.missing(f)) return context.t('Choose a bank account, or None.');
      final isIncome = f.value<bool>('income');
      final id = await p.save(
        MoneyTransaction(
          id: tx?.id,
          isIncome: isIncome,
          amount: amount,
          category: f.value(isIncome ? 'incomeCategory' : 'expenseCategory'),
          method: f.value('method'),
          date: f.value('date'),
          note: f.text('note'),
          accountId: AccountField.chosen(f, old: tx?.accountId),
          detected: tx?.detected ?? false,
          reference: tx?.reference ?? '',
          sourceApp: tx?.sourceApp ?? '',
          createdAt: tx?.createdAt ?? DateTime.now(),
        ),
      );
      onSaved?.call(id);
      return null;
    },
  );
}

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool? _income;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TransactionProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final s = p.summary(_month);
    final q = _query.trim().toLowerCase();
    final list = [
      for (final t in p.inMonth(_month))
        if ((_income == null || t.isIncome == _income) && (q.isEmpty || t.note.toLowerCase().contains(q) || context.t(t.category).toLowerCase().contains(q))) t,
    ];
    final days = <DateTime, List<MoneyTransaction>>{};
    for (final t in list) {
      days.putIfAbsent(t.date, () => []).add(t);
    }
    final dayList = days.entries.toList();
    return AppPage(
      title: context.t('Income & Expenses'),
      onAdd: () => showTransactionForm(context),
      body: LoadGate(
        providers: [p],
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverList.list(
                children: [
                  MonthPicker(month: _month, onChanged: (m) => setState(() => _month = m)),
                  const SizedBox(height: 8),
                  BalanceCard(summary: s, currency: cur),
                  SearchField(hint: context.t('Search transactions'), onChanged: (v) => setState(() => _query = v)),
                  FilterChips<bool?>(options: {null: context.t('All'), false: context.t('Expense'), true: context.t('Income')}, value: _income, onChanged: (v) => setState(() => _income = v)),
                ],
              ),
            ),
            if (list.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(icon: Icons.receipt_long_outlined, title: context.t('No transactions here'), message: context.t('Tap Add to record income or an expense.')),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                sliver: SliverList.builder(
                  itemCount: dayList.length,
                  itemBuilder: (context, i) => Entrance(
                    key: ValueKey(dayList[i].key),
                    index: i,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(context.l10n.relative(dayList[i].key)),
                        AppCard(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(children: [for (final t in dayList[i].value) TransactionTile(tx: t)]),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.summary, required this.currency, this.onTap});
  final MonthSummary summary;
  final Currency currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HeroCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('Balance this month')),
        CountUp(
          summary.balance / 100,
          format: currency.format,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            HeroFigure(Icons.south_west_rounded, context.t('Income'), currency.minor(summary.income)),
            const SizedBox(width: 12),
            HeroFigure(Icons.north_east_rounded, context.t('Expense'), currency.minor(summary.expense)),
          ],
        ),
      ],
    ),
  );
}

/// A labelled amount inside a headline card.
class HeroFigure extends StatelessWidget {
  const HeroFigure(this.icon, this.label, this.value, {super.key});
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFFE3BE6C)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx, this.showDate = false});
  final MoneyTransaction tx;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final cur = context.watch<SettingsProvider>().currency;
    final account = context.watch<BankAccountProvider>().byId(tx.accountId);
    final color = tx.isIncome ? AppColors.income : AppColors.expense;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 14),
      onTap: () => showTransactionForm(context, tx: tx),
      leading: IconBadge(MoneyTransaction.iconOf(tx.category), color: color, size: 40),
      title: Text(context.t(tx.category)),
      subtitle: Text(
        [if (showDate) context.l10n.dayMonth(tx.date), if (tx.detected) context.t('Detected'), context.t(tx.method), ?account?.label, if (tx.note.isNotEmpty) tx.note].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${tx.isIncome ? '+' : '−'}${cur.minor(tx.amount)}', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Color.lerp(color, Theme.of(context).colorScheme.onSurface, 0.25))),
          ItemMenu(
            onEdit: () => showTransactionForm(context, tx: tx),
            onDelete: () => confirmDelete(context, '${context.t(tx.category)} ${cur.minor(tx.amount)}', () => context.read<TransactionProvider>().remove(tx.id!)),
          ),
        ],
      ),
    );
  }
}
