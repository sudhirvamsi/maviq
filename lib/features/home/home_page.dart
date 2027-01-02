import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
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
import '../../shared/services/app_services.dart';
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
import '../weather/weather_badge.dart';
import 'tool_widgets.dart';
import 'tools.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrolled = ValueNotifier<double>(0);

  /// Reads everything again: saved data, new bank messages and the weather.
  Future<void> _refresh() async {
    final s = context.read<AppServices>();
    // A slow connection goes on in the background without holding up the page.
    final weather = s.weather.refresh(force: true).timeout(const Duration(seconds: 8), onTimeout: () {});
    await Future.wait([s.loadAll(), s.detection.check(), weather]);
  }

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hour = DateTime.now().hour;
    final greeting = context.t(hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening'));
    final recent = [for (final id in settings.recentTools) ?toolById(id)];
    final favorites = [for (final id in context.watch<FavoritesProvider>().ids) ?toolById(id)];
    final top = Entrance(
      child: Row(
        children: [
          const LiveLogo(size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: text.bodySmall?.copyWith(color: muted)),
                Text(settings.userName.isEmpty ? context.t('MAVIQ') : settings.userName, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.headlineSmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // The weather and the search share one piece of glass.
          Glass(
            shape: const StadiumBorder(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WeatherBadge(onOpen: (c) => openTool(c, toolById('weather')!)),
                Container(width: 1, height: 28, color: Theme.of(context).colorScheme.outlineVariant),
                Builder(
                  builder: (context) => InkResponse(
                    radius: 28,
                    onTap: () => openPage(context, (_) => const SearchScreen(), origin: RevealRoute.originOf(context)),
                    child: Tooltip(
                      message: context.t('Search all tools'),
                      child: Padding(padding: const EdgeInsets.fromLTRB(10, 10, 14, 10), child: SvgPicture.asset('assets/icons/search.svg', width: 30, height: 30, excludeFromSemantics: true)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final first = <Widget>[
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
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, c) {
            final safe = MediaQuery.paddingOf(context), side = 16 + math.max<double>(0, (c.maxWidth - 1100) / 2);
            return NotificationListener<ScrollUpdateNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.axis == Axis.vertical) _scrolled.value = (n.metrics.pixels / 28).clamp(0.0, 1.0);
                return false;
              },
              child: RefreshIndicator(
                // Comes out from under the line that stays in place.
                edgeOffset: safe.top + 74,
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Android's stretch at the ends would pull the top line along.
                  scrollBehavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
                  slivers: [
                    // Stays in place while the rest scrolls beneath it.
                    PinnedHeaderSliver(
                      child: TopGlass(
                        scrolled: _scrolled,
                        child: Padding(padding: EdgeInsets.fromLTRB(side, safe.top + 14, side, 10), child: top),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(side, 8, side, 28 + safe.bottom),
                      sliver: SliverList.list(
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
                  ],
                ),
              ),
            );
          },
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
    return HeroCard(
      onTap: () => openTool(context, toolById('expenses')!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Balance this month'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CountUp(
                        m.balance / 100,
                        format: cur.format,
                        style: text.displaySmall?.copyWith(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _SpentRing(income: m.income, expense: m.expense),
            ],
          ),
          const SizedBox(height: 16),
          // Always side by side: on narrow phones the text shrinks instead of wrapping.
          Row(
            children: [
              _MoneyTile(
                label: context.t('Income'),
                amount: cur.minor(m.income),
                icon: Icons.south_west_rounded,
                color: const Color(0xFF0E7A4B),
                action: context.t('Add income'),
                onAdd: () => showTransactionForm(context, income: true),
              ),
              const SizedBox(width: 10),
              _MoneyTile(
                label: context.t('Expense'),
                amount: cur.minor(m.expense),
                icon: Icons.north_east_rounded,
                color: const Color(0xFFC2363B),
                action: context.t('Add expense'),
                onAdd: () => showTransactionForm(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// How much of the month's income is gone: green is left, red is spent.
class _SpentRing extends StatelessWidget {
  const _SpentRing({required this.income, required this.expense});
  final int income, expense;

  @override
  Widget build(BuildContext context) {
    final share = income > 0 ? expense / income : (expense > 0 ? 1.0 : 0.0);
    final percent = '${(share * 100).round().clamp(0, 999)}%';
    return Semantics(
      label: income > 0 ? '$percent ${context.t('spent')}' : null,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 78,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: share.clamp(0.0, 1.0)),
          duration: Motion.off(context) ? Duration.zero : const Duration(milliseconds: 1100),
          curve: Curves.easeInOutCubic,
          builder: (_, value, child) => CustomPaint(
            painter: _RingPainter(value, empty: income == 0 && expense == 0),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: FittedBox(
              child: income > 0
                  ? Column(
                      children: [
                        Text(
                          percent,
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, height: 1.1),
                        ),
                        Text(context.t('spent'), style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.1)),
                      ],
                    )
                  : const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.account_balance_wallet_rounded, color: Colors.white),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.spent, {required this.empty});
  final double spent;
  final bool empty;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9;
    final rect = (Offset.zero & size).deflate(4.5);
    canvas.drawOval(rect, pen..color = empty ? const Color(0x33FFFFFF) : const Color(0xFF45D69A));
    if (spent > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * spent, false, pen..color = const Color(0xFFFF7A7A));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.spent != spent || old.empty != empty;
}

/// Money in or money out, with the button that adds to it.
class _MoneyTile extends StatelessWidget {
  const _MoneyTile({required this.label, required this.amount, required this.icon, required this.color, required this.action, required this.onAdd});
  final String label, amount, action;
  final IconData icon;
  final Color color;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: color.withValues(alpha: 0.13),
                      child: Icon(icon, size: 16, color: color),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF44506A))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // The same height for a short and a long amount, so the buttons line up.
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(19) * 1.35,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      amount,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFF14213D)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // The foot of the tile is the button.
          Semantics(
            button: true,
            child: Ink(
              color: color.withValues(alpha: 0.09),
              child: InkWell(
                onTap: onAdd,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Icon(Icons.add_circle_rounded, size: 20, color: color),
                        const SizedBox(width: 6),
                        Text(
                          action,
                          maxLines: 1,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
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
  final _words = TextEditingController();
  ToolGroup? _group;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _words.text, searching = query.trim().isNotEmpty;
    final results = [
      for (final t in appTools)
        if ((_group == null || t.group == _group) && t.matches(query)) t,
    ];
    return AppPage(
      title: context.t('Search all tools'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Glass(
              shape: const StadiumBorder(),
              child: TextField(
                controller: _words,
                textInputAction: TextInputAction.search,
                textAlignVertical: TextAlignVertical.center,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: context.t('Search, e.g. EMI or water'),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  prefixIcon: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 12, 10),
                    child: SvgPicture.asset('assets/icons/search.svg', width: 28, height: 28, excludeFromSemantics: true),
                  ),
                  suffixIcon: query.isEmpty ? null : IconButton(tooltip: context.t('Clear'), onPressed: () => setState(_words.clear), icon: const Icon(Icons.cancel_rounded, size: 22)),
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                children: [
                  for (final g in [null, ...ToolGroup.values]) _GroupPill(group: g, selected: g == _group, onTap: () => setState(() => _group = g)),
                ],
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyState(icon: Icons.search_off_rounded, title: context.t('Nothing matches'), message: context.t('Try another word.'))
                : ListView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                    children: [
                      // What was searched for comes in one panel, the rest by category.
                      if (searching)
                        _ToolPanel(results, showGroup: true)
                      else
                        for (final g in ToolGroup.values)
                          if (results.where((t) => t.group == g).toList() case final tools when tools.isNotEmpty) ...[_GroupTitle(g, tools.length), _ToolPanel(tools)],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Filters the tools by category; no [group] means all of them.
class _GroupPill extends StatelessWidget {
  const _GroupPill({required this.group, required this.selected, required this.onTap});
  final ToolGroup? group;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = WorldStyle.create(group?.world ?? World.home).primary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? color : Colors.white.withValues(alpha: 0.6),
          shape: StadiumBorder(side: BorderSide(color: selected ? color : Colors.white)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (group != null && !selected) ...[CircleAvatar(radius: 4, backgroundColor: color), const SizedBox(width: 8)],
                  Text(
                    context.t(group?.title ?? 'All'),
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: selected ? Colors.white : const Color(0xFF26324A)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.group, this.count);
  final ToolGroup group;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(color: WorldStyle.create(group.world).primary, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(header: true, child: Text(context.t(group.title), style: Theme.of(context).textTheme.titleLarge)),
        ),
        Text('$count', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    ),
  );
}

/// Tools under each other on one pane of glass, with hairlines in between.
class _ToolPanel extends StatelessWidget {
  const _ToolPanel(this.tools, {this.showGroup = false});
  final List<AppTool> tools;
  final bool showGroup;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, t) in tools.indexed) ...[
          if (i > 0) Divider(height: 1, thickness: 1, indent: 72, endIndent: 16, color: const Color(0xFF12306B).withValues(alpha: 0.07)),
          Builder(
            key: ValueKey(t.id),
            builder: (context) => ListTile(
              contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 6, 4),
              horizontalTitleGap: 14,
              onTap: () => openTool(context, t),
              leading: RoundIcon(t.id, size: 42),
              title: Text(context.t(t.title), style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: showGroup ? Text(context.t(t.group.title)) : null,
              trailing: FavoriteButton(tool: t),
            ),
          ),
        ],
      ],
    ),
  );
}
