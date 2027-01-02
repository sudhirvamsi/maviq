import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/worlds.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/month_picker.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import '../detection/detection_provider.dart';
import '../detection/detection_screen.dart';
import '../detection/inbox.dart';
import '../detection/payment_sources.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/transaction_provider.dart';
import 'payment_details_screen.dart';
import 'payment_list_screen.dart';
import 'tracked_payment.dart';

Future<void> openMoneyPage(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorldTheme(world: World.money, child: page)));

List<TrackedPayment> watchPayments(BuildContext context) {
  final d = context.watch<DetectionProvider>();
  return trackedPayments(context.watch<TransactionProvider>().items, d.failed, d.review);
}

/// Payments found in notifications: totals of a month and the latest ones.
class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});
  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    if (!BankInbox.available) return AppPage(title: context.t('Payment Tracker'), body: const NotOnThisPhone());
    final cur = context.watch<SettingsProvider>().currency;
    final list = [
      for (final p in watchPayments(context))
        if (p.at.year == _month.year && p.at.month == _month.month) p,
    ];
    final totals = TrackedTotals(list);
    void openList([PaymentKind? kind]) => openMoneyPage(context, PaymentListScreen(kind: kind, month: _month));
    return AppPage(
      title: context.t('Payment Tracker'),
      actions: [IconButton(tooltip: context.t('Settings'), icon: const Icon(Icons.tune_rounded), onPressed: () => openMoneyPage(context, const DetectionScreen()))],
      body: LoadGate(
        providers: [context.watch<DetectionProvider>(), context.watch<TransactionProvider>()],
        builder: (context) => ListView(
          padding: pagePadding,
          children: [
            MonthPicker(month: _month, onChanged: (m) => setState(() => _month = m)),
            const SizedBox(height: 8),
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Net tracked cash flow')),
                  CountUp(totals.net / 100, format: cur.format, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
                  if (totals.of(PaymentKind.refund) > 0) Text(context.t('Includes {amount} of refunds', {'amount': cur.minor(totals.of(PaymentKind.refund))}), style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      HeroFigure(Icons.south_west_rounded, context.t('Total income'), cur.minor(totals.of(PaymentKind.income))),
                      const SizedBox(width: 12),
                      HeroFigure(Icons.north_east_rounded, context.t('Total expenses'), cur.minor(totals.of(PaymentKind.expense))),
                    ],
                  ),
                ],
              ),
            ),
            const _AccessCard(),
            ReviewBanner(onOpen: (c) => openMoneyPage(c, const DetectionScreen())),
            SectionTitle(context.t('Recent payments'), action: context.t('See all'), onAction: openList),
            if (list.isEmpty)
              NoticeCard(context.t('No payments found in this month. New ones appear here by themselves once notifications are read.'), icon: Icons.receipt_long_outlined)
            else
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [for (final p in list.take(5)) PaymentTile(p, showDate: true)]),
              ),
            SectionTitle(context.t('History')),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final k in PaymentKind.values)
                    ListTile(
                      leading: IconBadge(kindIcon(k), color: kindColor(context, k), size: 40),
                      title: Text(context.t(k.label)),
                      subtitle: Text(k.counts ? cur.minor(totals.of(k)) : context.t('Not counted in the totals')),
                      trailing: Text('${totals.count[k] ?? 0}', style: Theme.of(context).textTheme.titleSmall),
                      onTap: () => openList(k),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether notifications can be read right now, and what to do if not.
class _AccessCard extends StatelessWidget {
  const _AccessCard();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DetectionProvider>(), s = p.status;
    if (!p.statusKnown) return const SizedBox();
    final (icon, title, detail, action) = switch (s) {
      InboxStatus(on: false) => (Icons.notifications_off_outlined, 'Tracking is off', 'Turn it on to find PhonePe, Google Pay, Paytm and bank payments', () => askForMessages(context)),
      InboxStatus(allowed: false) => (Icons.lock_outline_rounded, 'Notification access is not allowed', 'Tap to allow it in Android settings', () => openMessageAccess(context)),
      InboxStatus(apps: false) => (Icons.phonelink_erase_rounded, 'PhonePe and other payment apps are not read', 'Only bank SMS are. Tap to include payment apps', () => p.configure(apps: true)),
      InboxStatus(connected: false) => (
        Icons.sync_problem_rounded,
        'Android has not started the listener',
        'Tap, then turn the access off and on again',
        p.openAccessSettings,
      ),
      _ => (Icons.check_circle_outline_rounded, 'Tracking is on', 'Payment apps and bank SMS are being read', null),
    };
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: action,
      child: ListTile(
        leading: IconBadge(icon, size: 40, color: action == null ? AppColors.income : AppColors.gold),
        title: Text(context.t(title)),
        subtitle: Text(context.t(detail)),
        trailing: action == null ? null : const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

IconData kindIcon(PaymentKind k) => switch (k) {
  PaymentKind.income => Icons.south_west_rounded,
  PaymentKind.expense => Icons.north_east_rounded,
  PaymentKind.refund => Icons.replay_rounded,
  PaymentKind.failed => Icons.close_rounded,
  PaymentKind.pending => Icons.rate_review_outlined,
};

Color kindColor(BuildContext context, PaymentKind k) => switch (k) {
  PaymentKind.income => AppColors.income,
  PaymentKind.expense => AppColors.expense,
  PaymentKind.refund => AppColors.water,
  PaymentKind.failed => AppColors.slate,
  PaymentKind.pending => AppColors.gold,
};

/// "+₹500" for money in, "−₹500" for money out, and no sign if it did not move.
String signedAmount(BuildContext context, TrackedPayment p) {
  final amount = context.watch<SettingsProvider>().currency.minor(p.amount);
  return switch (p.kind) {
    PaymentKind.income || PaymentKind.refund => '+$amount',
    PaymentKind.expense => '−$amount',
    _ => amount,
  };
}

String paymentTitle(BuildContext context, TrackedPayment p) => p.party.isNotEmpty ? p.party : context.t(p.transaction?.category ?? 'No name in the message');

class PaymentTile extends StatelessWidget {
  const PaymentTile(this.payment, {super.key, this.showDate = false});
  final TrackedPayment payment;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final p = payment, color = kindColor(context, p.kind);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      onTap: () => openMoneyPage(context, p.review == null ? PaymentDetailsScreen(payment: p) : const DetectionScreen()),
      leading: IconBadge(kindIcon(p.kind), color: color, size: 40),
      title: Text(paymentTitle(context, p), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          if (p.kind != PaymentKind.income && p.kind != PaymentKind.expense) context.t(switch (p.kind) {
            PaymentKind.refund => 'Refund',
            PaymentKind.failed => 'Failed',
            _ => 'Pending review',
          }),
          context.t(sourceName(p.source)),
          if (showDate) context.l10n.dayMonth(p.at),
          if (p.hasTime) context.l10n.time(p.at),
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        signedAmount(context, p),
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(color: Color.lerp(color, Theme.of(context).colorScheme.onSurface, 0.25), decoration: p.kind == PaymentKind.failed ? TextDecoration.lineThrough : null),
      ),
    );
  }
}
