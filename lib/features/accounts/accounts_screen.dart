import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import '../../shared/services/app_lock.dart';
import '../detection/detection_screen.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/transaction_provider.dart';
import 'bank_account.dart';
import 'bank_account_provider.dart';
import 'bank_card.dart';
import 'card_details.dart';
import 'card_details_card.dart';

Future<bool> showAccountForm(BuildContext context, [BankAccount? a]) async {
  final p = context.read<BankAccountProvider>(), device = context.read<AppLock>().device;
  CardDetails? saved;
  if (a != null && p.faceOf(a) != null) {
    // The form shows the saved numbers.
    if (!await confirmOwner(context)) return false;
    saved = await p.details(a);
    if (!context.mounted) return false;
  }
  String upTo(int n, String s) => onlyDigits(s).characters.take(n).toString();
  return showFormSheet(
    context,
    title: context.t(a == null ? 'Add bank account' : 'Edit bank account'),
    fields: (context, f) => [
      AppTextField(f, 'bank', label: context.t('Bank name'), initial: a?.bank ?? '', required: true, maxLength: 40),
      CodeField(
        f,
        'account',
        label: context.t('Account number, or its last 4 digits'),
        initial: saved != null && saved.accountNumber.isNotEmpty ? saved.accountNumber : a?.lastDigits ?? '',
        format: (s) => upTo(18, s),
        validator: (s) => s.isEmpty || s.length == 3 || s.length == 4 || s.length >= 6 ? null : context.t('Enter the full account number, or only its last 4 digits.'),
      ),
      NumberField(
        f,
        'balance',
        label: context.t('Balance now (optional)'),
        initial: a?.balance == null ? null : a!.balance! / 100,
        min: -999999999,
        allowMin: true,
        required: false,
        prefix: context.read<SettingsProvider>().currency.symbol,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
        child: Text(context.t('ATM card (optional)'), style: Theme.of(context).textTheme.titleMedium),
      ),
      CodeField(
        f,
        'card',
        label: context.t('Card number'),
        initial: groupCardNumber(saved?.cardNumber ?? ''),
        format: (s) => groupCardNumber(upTo(19, s)),
        suffix: (s) => CardNetwork.of(s) == null ? null : NetworkMark(CardNetwork.of(s)!, ink: Theme.of(context).colorScheme.onSurface),
        validator: (s) => s.isEmpty
            ? (f.text('expiry').isEmpty && f.text('cvc').isEmpty ? null : context.t('Enter the card number too'))
            : validCardNumber(s)
            ? null
            : context.t('Check the card number. A digit seems wrong.'),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: CodeField(
              f,
              'expiry',
              label: context.t('Expiry date'),
              hint: 'MM/YY',
              initial: saved?.expiry ?? '',
              format: formatExpiry,
              validator: (s) => s.isEmpty || validExpiry(s) ? null : context.t('Enter it as MM/YY'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CodeField(
              f,
              'cvc',
              label: context.t('CVC'),
              secret: true,
              initial: saved?.cvc ?? '',
              format: (s) => upTo(4, s),
              validator: (s) {
                final n = CardNetwork.of(f.text('card'))?.cvcLength ?? 3;
                return s.isEmpty || s.length == n ? null : context.t('Enter {n} digits', {'n': n});
              },
            ),
          ),
        ],
      ),
      ChoiceField<CardKind>(f, 'kind', label: context.t('Card type'), options: {for (final k in CardKind.values) k: cardKindName(context, k)}, initial: saved?.kind ?? CardKind.debit),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
        child: Text(
          context.t('Full numbers are encrypted on this phone, shown only after your fingerprint or screen lock, and never put in a backup. Never enter your ATM PIN here.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
    onSave: (f) async {
      final number = f.text('account');
      final d = CardDetails(accountNumber: number.length > 4 ? number : '', cardNumber: onlyDigits(f.text('card')), expiry: f.text('expiry'), cvc: f.text('cvc'), kind: f.value('kind'));
      if (!d.isEmpty && !await device.hasScreenLock()) return needsScreenLock;
      final typed = f.number('balance');
      final balance = typed == null ? null : toMinor(typed);
      // An untouched balance keeps its own time and source.
      final same = a != null && balance == a.balance;
      await p.saveWith(
        BankAccount(
          id: a?.id,
          bank: f.text('bank'),
          lastDigits: number.length > 4 ? number.substring(number.length - 4) : number,
          balance: balance,
          balanceAt: same ? a.balanceAt : (balance == null ? null : DateTime.now()),
          fromBank: same && a.fromBank,
          createdAt: a?.createdAt ?? DateTime.now(),
        ),
        d,
      );
      return null;
    },
  );
}

/// "26 Dec, 2:53 PM · from bank message", and what the balance does not include.
String balanceNote(BuildContext context, BankAccount a) {
  final at = a.balanceAt;
  if (a.balance == null || at == null) return context.t('Balance not known yet');
  context.watch<TransactionProvider>(); // For the count of newer entries.
  final since = context.watch<BankAccountProvider>().since(a);
  return [
    '${context.l10n.dayMonth(at)}, ${context.l10n.time(at)}',
    context.t(a.fromBank ? 'from bank message' : 'entered by you'),
    if (since > 0) context.t(since == 1 ? '1 transaction after this' : '{n} transactions after this', {'n': since}),
  ].join(' · ');
}

void openAccount(BuildContext context, BankAccount a) => Navigator.push(
  context,
  RevealRoute<void>(
    world: World.money,
    origin: RevealRoute.originOf(context),
    builder: (_) => AccountScreen(accountId: a.id!),
  ),
);

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BankAccountProvider>();
    return AppPage(
      title: context.t('Bank Accounts'),
      onAdd: () => showAccountForm(context),
      addLabel: context.t('Add bank'),
      body: LoadGate(
        providers: [p],
        builder: (context) => p.items.isEmpty
            ? EmptyState(icon: Icons.account_balance_outlined, title: context.t('No bank accounts yet'), message: context.t('Add each bank here. Every bank is shown separately.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: staggered([
                  const HeroCard(child: TotalBalance()),
                  for (final a in p.items)
                    Padding(
                      key: ValueKey(a.id),
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: BankCard(
                            a,
                            menu: ItemMenu(onEdit: () => showAccountForm(context, a), onDelete: () => confirmDelete(context, a.label, () => context.read<BankAccountProvider>().remove(a.id!))),
                          ),
                        ),
                      ),
                    ),
                  NoticeCard(context.t('Each balance is the last one your bank or you stated, with its time. It is never guessed from transactions. To correct one, open the menu and choose Edit.')),
                ]),
              ),
      ),
    );
  }
}

/// All known balances added up, saying how old and how complete that is.
class TotalBalance extends StatelessWidget {
  const TotalBalance({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BankAccountProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final total = p.total, since = p.totalSince, known = p.known.length;
    const style = TextStyle(fontSize: 30, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('Total bank balance')),
        if (total == null) const Text('—', style: style) else CountUp(total / 100, format: cur.format, style: style),
        Text(
          p.items.isEmpty
              ? context.t('Add your bank accounts to see this')
              : since == null
              ? context.t('No balance known yet')
              : [
                  context.t(known < p.items.length ? '{n} of {all} accounts' : '{all} accounts', {'n': known, 'all': p.items.length}),
                  context.t('oldest update {time}', {'time': '${context.l10n.dayMonth(since)}, ${context.l10n.time(since)}'}),
                ].join(' · '),
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}

/// Bank name on the left, its balance on the right, the balance's age below.
class AccountLine extends StatelessWidget {
  const AccountLine(this.account, {super.key});
  final BankAccount account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, scheme = Theme.of(context).colorScheme;
    final balance = account.balance;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(account.label, maxLines: 3, overflow: TextOverflow.ellipsis, style: text.titleSmall),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    balance == null ? '—' : context.watch<SettingsProvider>().currency.minor(balance),
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: balance != null && balance < 0 ? scheme.error : null),
                  ),
                ),
              ),
            ],
          ),
          Text(balanceNote(context, account), style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Every bank with its own balance, for Home and the Money tab.
class BanksCard extends StatelessWidget {
  const BanksCard({super.key, required this.onOpen});
  final void Function(BuildContext) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BankAccountProvider>();
    if (!p.loaded) return const SizedBox();
    final text = Theme.of(context).textTheme;
    return Builder(
      builder: (context) => AppCard(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        onTap: () => p.items.isEmpty ? showAccountForm(context) : onOpen(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text(context.t('Bank accounts'), style: text.titleMedium)),
                ),
                Icon(p.items.isEmpty ? Icons.add_rounded : Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.primary),
              ],
            ),
            if (p.items.isEmpty)
              Text(context.t('Add your banks to see each balance here'), style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))
            else
              for (final a in p.items) Padding(padding: const EdgeInsets.only(top: 12), child: AccountLine(a)),
          ],
        ),
      ),
    );
  }
}

/// One account: its balance and its own credits and debits.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.accountId});
  final int accountId;
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool? _credit;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BankAccountProvider>();
    context.watch<TransactionProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final a = p.byId(widget.accountId);
    if (a == null) return const Scaffold();
    final all = p.transactionsOf(a.id!), now = DateTime.now();
    int thisMonth({required bool income}) => all.where((t) => t.isIncome == income && t.date.year == now.year && t.date.month == now.month).fold(0, (sum, t) => sum + t.amount);
    final list = [
      for (final t in all)
        if (_credit == null || t.isIncome == _credit) t,
    ];
    return AppPage(
      title: a.bank,
      actions: [
        ItemMenu(
          onEdit: () => showAccountForm(context, a),
          onDelete: () async {
            final navigator = Navigator.of(context);
            if (await confirmDelete(context, a.label, () => p.remove(a.id!))) navigator.pop();
          },
        ),
      ],
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverList.list(
              children: [
                HeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text([context.t('Last known balance'), if (a.lastDigits.isNotEmpty) 'A/c ··${a.lastDigits}'].join(' · ')),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(a.balance == null ? '—' : cur.minor(a.balance!), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
                      ),
                      Text(balanceNote(context, a), style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          HeroFigure(Icons.south_west_rounded, context.t('Credits this month'), cur.minor(thisMonth(income: true))),
                          const SizedBox(width: 12),
                          HeroFigure(Icons.north_east_rounded, context.t('Debits this month'), cur.minor(thisMonth(income: false))),
                        ],
                      ),
                    ],
                  ),
                ),
                // Money that came in may be waiting there, and is not in the list yet.
                ReviewBanner(onOpen: (_) => Navigator.of(context).push(RevealRoute<void>(world: World.money, builder: (_) => const DetectionScreen()))),
                CardDetailsCard(account: a, onAdd: () => showAccountForm(context, a)),
                FilterChips<bool?>(options: {null: context.t('All'), true: context.t('Credit'), false: context.t('Debit')}, value: _credit, onChanged: (v) => setState(() => _credit = v)),
              ],
            ),
          ),
          if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: context.t('No transactions here'),
                message: context.t('Choose this bank when you add one, or turn on bank message detection.'),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              sliver: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (_, i) => AppCard(
                  key: ValueKey(list[i].id),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.zero,
                  child: TransactionTile(tx: list[i], showDate: true),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
