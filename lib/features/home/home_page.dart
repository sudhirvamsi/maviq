import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/adaptive.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/favorites_provider.dart';
import '../../shared/providers/settings_provider.dart';
import '../accounts/accounts_screen.dart';
import '../assistant/widgets/feature_card.dart';
import '../birthdays/birthday_provider.dart';
import '../detection/detection_screen.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/transaction_provider.dart';
import '../medicine/medicine_provider.dart';
import '../notes/note_provider.dart';
import '../notes/notes_screen.dart';
import '../payments/payment_provider.dart';
import '../payments/payments_screen.dart';
import '../todo/todo_provider.dart';
import 'tool_widgets.dart';
import 'tools.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final now = DateTime.now(), hour = now.hour;
    final greeting = context.t(hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening'));
    final recent = [for (final id in settings.recentTools) ?toolById(id)];
    final favorites = [for (final id in context.watch<FavoritesProvider>().ids) ?toolById(id)];
    final first = <Widget>[
      Entrance(
        child: Row(
          children: [
            const LiveLogo(size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$greeting · ${context.l10n.weekday(now)}, ${context.l10n.dayMonth(now)}', style: text.bodySmall?.copyWith(color: muted)),
                  Text(settings.userName.isEmpty ? context.t('MAVIQ') : settings.userName, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.headlineSmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Builder(
              builder: (context) => Glass(
                shape: const CircleBorder(),
                onTap: () => openPage(context, (_) => const SearchScreen(), origin: RevealRoute.originOf(context)),
                child: Tooltip(
                  message: context.t('Search all tools'),
                  child: const Padding(padding: EdgeInsets.all(13), child: Icon(Icons.search_rounded)),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      const Entrance(index: 1, child: _BalancePanel()),
      Entrance(index: 2, child: HospitalFeatureCard(onOpen: (c) => openTool(c, toolById('hospitals')!))),
      const Entrance(index: 2, child: _QuickActions()),
      const MessageAccessCard(),
      ReviewBanner(onOpen: (c) => openTool(c, toolById('messages')!)),
      Entrance(index: 3, child: BanksCard(onOpen: (c) => openTool(c, toolById('accounts')!))),
      const _Section(ToolGroup.money, ['expenses', 'payments', 'budgets', 'savings']),
    ];
    final second = <Widget>[
      const _Section(ToolGroup.daily, ['todo', 'notes', 'shopping', 'medicine']),
      const _Section(ToolGroup.health, ['water', 'walking', 'weight', 'bmi']),
      const _Section(ToolGroup.calculators, ['emi', 'gst', 'age', 'percentage']),
      if (context.watch<PaymentProvider>().pending.isNotEmpty) PaymentsOverview(onOpen: (c) => openTool(c, toolById('payments')!)),
      const _Upcoming(),
      if (favorites.isNotEmpty) ...[SectionTitle(context.t('Favourite tools')), ShortcutRow(tools: favorites)],
      if (recent.isNotEmpty) ...[SectionTitle(context.t('Recently used')), ShortcutRow(tools: recent)],
      const _RecentNotes(),
    ];
    return WorldBackdrop(
      child: SafeArea(
        bottom: false,
        child: MaxWidth(
          width: 1100,
          child: LayoutBuilder(
            builder: (context, c) => ListView(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 28 + MediaQuery.paddingOf(context).bottom),
              children: [
                // Unfolded: the dashboard reads as two columns, not a stretched one.
                if (c.maxWidth >= 620)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: first),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: second),
                      ),
                    ],
                  )
                else ...[
                  ...first,
                  ...second,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// This month's money at a glance, with the two things done most often.
class _BalancePanel extends StatelessWidget {
  const _BalancePanel();

  @override
  Widget build(BuildContext context) {
    final cur = context.watch<SettingsProvider>().currency;
    final m = context.watch<TransactionProvider>().summary(DateTime.now());
    final text = Theme.of(context).textTheme;
    Widget side(String label, int amount, IconData icon) => Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(cur.minor(amount), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    Widget button(String label, IconData icon, Color back, Color front, VoidCallback onTap) => Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: back, foregroundColor: front, minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 12)),
        onPressed: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [Icon(icon, size: 20), const SizedBox(width: 6), Text(context.t(label), maxLines: 1)]),
        ),
      ),
    );
    return HeroCard(
      onTap: () => openTool(context, toolById('expenses')!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('Balance this month')),
          CountUp(
            m.balance / 100,
            format: cur.format,
            style: text.displaySmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),
          Row(children: [side(context.t('Income'), m.income, Icons.south_west_rounded), const SizedBox(width: 12), side(context.t('Expense'), m.expense, Icons.north_east_rounded)]),
          const SizedBox(height: 18),
          // Always side by side: on narrow phones the text shrinks instead of wrapping.
          Row(
            children: [
              button('Add expense', Icons.remove_rounded, Colors.white, const Color(0xFF12306B), () => showTransactionForm(context)),
              const SizedBox(width: 10),
              button('Add income', Icons.add_rounded, const Color(0x33FFFFFF), Colors.white, () => showTransactionForm(context, income: true)),
            ],
          ),
        ],
      ),
    );
  }
}

/// One category: its name, its four most used tools, and a way to the rest.
class _Section extends StatelessWidget {
  const _Section(this.group, this.ids);
  final ToolGroup group;
  final List<String> ids;

  /// One line that says how this category stands today.
  String _live(BuildContext context) {
    final due = context.watch<PaymentProvider>().pending.length;
    return switch (group) {
      ToolGroup.daily => toolStatus(context, 'todo') ?? '',
      ToolGroup.money => due == 0 ? context.t('No bills pending') : context.t(due == 1 ? '1 bill pending' : '{n} bills pending', {'n': due}),
      ToolGroup.health => '${toolStatus(context, 'water') ?? ''} ${context.t('water')}',
      ToolGroup.calculators => context.t('Quick answers, no internet'),
    };
  }

  void _all(BuildContext context) => switch (group) {
    ToolGroup.daily => DetailPane.of(context).selectTab(1),
    ToolGroup.money => DetailPane.of(context).selectTab(2),
    ToolGroup.health => DetailPane.of(context).selectTab(3),
    ToolGroup.calculators => openPage(context, (_) => const CalculatorsPage()),
  };

  @override
  Widget build(BuildContext context) => WorldTheme(
    world: World.home,
    child: Builder(
      builder: (context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(context.t(group.title), style: Theme.of(context).textTheme.titleLarge)),
                        Text(_live(context), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    style: IconButton.styleFrom(backgroundColor: const Color(0xFFE9F2FD), foregroundColor: Theme.of(context).colorScheme.primary),
                    tooltip: '${context.t('See all')}: ${context.t(group.title)}',
                    onPressed: () => _all(context),
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
              child: IconRow(
                actions: [
                  for (final id in ids)
                    if (toolById(id) case final tool?) (tool.id, context.t(tool.short), (c) => openTool(c, tool)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Two more things people add often, as wide buttons.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget action(String icon, String label, VoidCallback run) => AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: run,
      child: Row(
        children: [
          RoundIcon(icon, size: 38),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
        ],
      ),
    );
    return FlowGrid(
      minWidth: 140,
      maxColumns: 2,
      children: [
        action('quick_due', context.t('Add due date'), () => showPaymentForm(context)),
        action('quick_note', context.t('New note'), () => openPage(context, (_) => const WorldTheme(world: World.daily, child: NoteEditor()))),
      ],
    );
  }
}

/// The next tasks, doses and birthdays, soonest first.
class _Upcoming extends StatelessWidget {
  const _Upcoming();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now(), today = dateOnly(now);
    final entries = <(DateTime, String, String, String)>[
      for (final t in context.watch<TodoProvider>().pending)
        if (t.dueAt != null && t.dueAt!.isBefore(addDays(today, 7))) (t.dueAt!, 'todo', t.title, '${context.l10n.relative(t.dueAt!)}, ${context.l10n.time(t.dueAt!)}'),
      for (final d in context.watch<MedicineProvider>().dosesOn(now))
        if (d.log == null) (d.at, 'medicine', d.medicine.name, '${context.l10n.time(d.at)} · ${d.medicine.dosage}'),
      for (final b in context.watch<BirthdayProvider>().upcoming(today))
        if (b.daysLeft(today) <= 30) (b.next(today), 'birthdays', b.name, context.l10n.relative(b.next(today))),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.t('Upcoming reminders')),
        if (entries.isEmpty) NoticeCard(context.t('Nothing coming up. Tasks, medicines and birthdays will show here.'), icon: Icons.event_available_rounded),
        for (final (i, e) in entries.take(5).indexed)
          Entrance(
            index: i,
            child: Builder(
              builder: (context) {
                final tool = toolById(e.$2)!;
                return AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.zero,
                  onTap: () => openTool(context, tool),
                  child: ListTile(leading: RoundIcon(tool.id, size: 42), title: Text(e.$3), subtitle: Text(e.$4), trailing: const Icon(Icons.chevron_right_rounded)),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _RecentNotes extends StatelessWidget {
  const _RecentNotes();

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NoteProvider>().items.take(3).toList();
    if (notes.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.t('Notes'), action: context.t('See all'), onAction: () => openTool(context, toolById('notes')!, reveal: false)),
        for (final n in notes)
          Builder(
            builder: (context) => AppCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.zero,
              onTap: () => openPage(
                context,
                (_) => WorldTheme(
                  world: World.daily,
                  child: NoteEditor(note: n),
                ),
                origin: RevealRoute.originOf(context),
              ),
              child: ListTile(
                leading: const RoundIcon('notes', size: 42),
                title: Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: n.body.isEmpty ? null : Text(n.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
      ],
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final results = [
      for (final t in appTools)
        if (t.matches(_query)) t,
    ];
    return AppPage(
      title: context.t('Search all tools'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchField(autofocus: true, hint: context.t('Search, e.g. EMI or water'), onChanged: (v) => setState(() => _query = v)),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyState(icon: Icons.search_off_rounded, title: context.t('Nothing matches'), message: context.t('Try another word.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final t = results[i];
                      return Builder(
                        key: ValueKey(t.id),
                        builder: (context) => AppCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: EdgeInsets.zero,
                          onTap: () => openTool(context, t),
                          child: ListTile(
                            leading: RoundIcon(t.id, size: 42),
                            title: Text(context.t(t.title)),
                            subtitle: Text(context.t(t.group.title)),
                            trailing: FavoriteButton(tool: t),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
