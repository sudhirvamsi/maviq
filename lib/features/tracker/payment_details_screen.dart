import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/widgets/common.dart';
import '../../shared/providers/settings_provider.dart';
import '../accounts/bank_account_provider.dart';
import '../detection/detection_provider.dart';
import '../detection/detection_repository.dart';
import '../detection/payment_sources.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/transaction_provider.dart';
import 'tracked_payment.dart';
import 'tracker_screen.dart';

class PaymentDetailsScreen extends StatefulWidget {
  const PaymentDetailsScreen({super.key, required this.payment});
  final TrackedPayment payment;
  @override
  State<PaymentDetailsScreen> createState() => _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends State<PaymentDetailsScreen> {
  late Future<List<PaymentMessage>> _messages = _load();

  Future<List<PaymentMessage>> _load() async {
    final id = widget.payment.transaction?.id;
    return id == null ? const [] : context.read<DetectionProvider>().messagesOf(id);
  }

  Future<void> _delete(TrackedPayment p) async {
    final navigator = Navigator.of(context);
    final transactions = context.read<TransactionProvider>(), detection = context.read<DetectionProvider>();
    final gone = await confirmDelete(
      context,
      '${paymentTitle(context, p)} ${context.read<SettingsProvider>().currency.minor(p.amount)}',
      () => p.transaction != null ? transactions.remove(p.transaction!.id!) : detection.removeFailed(p.failure!.id),
    );
    if (gone && mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    // The entry as it is now, also after an edit.
    final id = widget.payment.transaction?.id;
    final now = id == null ? null : context.watch<TransactionProvider>().items.where((t) => t.id == id).firstOrNull;
    final p = now == null ? widget.payment : TrackedPayment.of(now);
    final t = p.transaction;
    final account = context.watch<BankAccountProvider>().byId(t?.accountId);
    return AppPage(
      title: context.t('Payment details'),
      actions: [ItemMenu(onEdit: t == null ? null : () => showTransactionForm(context, tx: t), onDelete: () => _delete(p))],
      body: FutureBuilder(
        future: _messages,
        builder: (context, found) {
          final failure = p.failure;
          final texts = failure != null ? [if (failure.text.isNotEmpty) (failure.source, failure.text)] : [for (final m in found.data ?? const <PaymentMessage>[]) (m.source, m.text)];
          final confirmed = found.data?.any((m) => m.confirmed) ?? false;
          return ListView(
            padding: pagePadding,
            children: [
              HeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t(switch (p.kind) {
                      PaymentKind.income => 'Received',
                      PaymentKind.expense => 'Paid',
                      PaymentKind.refund => 'Refund',
                      PaymentKind.failed => 'Failed. No money is counted',
                      PaymentKind.pending => 'Pending review',
                    })),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(signedAmount(context, p), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
                    ),
                    if (p.party.isNotEmpty) Text(p.party),
                  ],
                ),
              ),
              AppCard(
                child: Column(
                  children: [
                    InfoRow(context.t('Date'), p.hasTime ? context.l10n.dateTime(p.at) : context.l10n.date(p.at)),
                    InfoRow(context.t('Source'), context.t(sourceName(p.source))),
                    if (t != null) InfoRow(context.t('Category'), context.t(t.category)),
                    if (t != null) InfoRow(context.t('Payment method'), context.t(t.method)),
                    if (account != null) InfoRow(context.t('Bank account'), account.label),
                    InfoRow(context.t('Reference'), p.reference.isEmpty ? context.t('Not in the message') : p.reference),
                    InfoRow(context.t('Status'), context.t(p.kind == PaymentKind.failed ? 'Failed' : (confirmed ? 'Confirmed by you' : 'Added automatically'))),
                  ],
                ),
              ),
              SectionTitle(context.t('Original message')),
              if (found.connectionState != ConnectionState.done)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else if (found.hasError)
                NoticeCard(
                  context.t('The message could not be loaded.'),
                  icon: Icons.error_outline_rounded,
                  action: context.t('Try again'),
                  onAction: () => setState(() => _messages = _load()),
                )
              else if (texts.isEmpty)
                NoticeCard(context.t('No text is stored for this payment.'))
              else
                for (final (source, text) in texts)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(context.t(sourceName(source)), style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 6),
                        SelectableText(text),
                      ],
                    ),
                  ),
              Text(context.t('Kept only on this phone. It is never part of a backup or an export.'), style: Theme.of(context).textTheme.bodySmall),
            ],
          );
        },
      ),
    );
  }
}
