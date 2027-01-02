import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/l10n/l10n.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/motion.dart';
import 'core/theme/worlds.dart';
import 'core/widgets/glass.dart';
import 'core/widgets/adaptive.dart';
import 'core/widgets/app_icon.dart';
import 'core/widgets/liquid_touch.dart';
import 'features/daily_life/daily_life_page.dart';
import 'features/detection/detection_screen.dart';
import 'features/health/health_page.dart';
import 'features/home/home_page.dart';
import 'features/home/tools.dart';
import 'features/lock/lock_gate.dart';
import 'features/money/money_page.dart';
import 'features/splash/splash_screen.dart';
import 'features/settings/about_screens.dart';
import 'features/settings/settings_page.dart';
import 'features/welcome/welcome_screen.dart';
import 'shared/services/app_lock.dart';
import 'shared/services/app_services.dart';

class MaviqApp extends StatelessWidget {
  const MaviqApp({super.key, required this.services, this.showSplash = true});
  final AppServices services;
  final bool showSplash;

  @override
  Widget build(BuildContext context) => LockBackGuard(
    lock: services.lock,
    child: MultiProvider(
      providers: services.providers,
      child: MaterialApp(
        title: 'MAVIQ',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: '/',
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: LockGate(child: child!),
        ),
        // A locked app opens straight to its PIN screen.
        home: showSplash && services.lock.state == AppLockState.open ? const SplashGate(child: WelcomeGate(child: MainShell())) : const WelcomeGate(child: MainShell()),
      ),
    ),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  final _visited = {0};
  static const _pages = [HomePage(), DailyLifePage(), MoneyPage(), HealthPage(), SettingsPage()];
  DateTime _day = DateTime.now();

  /// Keeps scroll positions when folding swaps the bar for the rail.
  final _tabsKey = GlobalKey();
  late final GlobalKey<NavigatorState> _paneKey = context.read<AppServices>().detailNavigator;
  late final _depth = _DepthObserver(() {
    // Navigator reports changes while building, so apply them afterwards.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  });
  bool get _paneOpen => _depth.value > 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final services = context.read<AppServices>();
    final waiting = services.pendingTool;
    services.pendingTool = null;
    final privacy = WidgetsBinding.instance.platformDispatcher.defaultRouteName == '/privacy';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (privacy) _open((_) => const PrivacyScreen(), null);
      if (waiting != null) openToolFromNotification(services, waiting);
      if (!privacy && waiting == null) _askForMessages(services);
    });
  }

  /// Once, on the first visit. After that a card on Home and Money offers it.
  Future<void> _askForMessages(AppServices s) async {
    if (s.settings.messagesAsked && s.settings.appsAsked) return;
    await s.detection.check();
    if (!mounted || !s.detection.statusKnown) return;
    final status = s.detection.status;
    // After an update: bank SMS are read, but payment apps were never offered.
    final offerApps = status.on && !status.apps && !s.settings.appsAsked;
    if (!offerApps && (status.on || s.settings.messagesAsked)) return;
    await s.settings.setMessagesAsked();
    if (mounted) await askForMessages(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final s = context.read<AppServices>();
    s.detection.check();
    s.walking.start();
    s.walking.load(); // Background readings may have added steps.
    final now = DateTime.now();
    if (now.day != _day.day) {
      _day = now;
      s.loadAll(); // "Today" has moved on.
      s.scheduler.refresh();
    }
  }

  /// Closes everything in the detail area. Returns false if a screen refused,
  /// e.g. a note asking about unsaved changes.
  Future<bool> _closePane() async {
    while (_depth.value > 1) {
      final before = _depth.value;
      await _paneKey.currentState!.maybePop();
      if (_depth.value >= before) return false;
    }
    return true;
  }

  Future<void> _open(WidgetBuilder builder, Rect? origin) async {
    if (!await _closePane() || !mounted) return;
    final split = WindowInfo.of(context).canSplit;
    await _paneKey.currentState!.push(RevealRoute<void>(origin: split ? null : origin, builder: builder));
  }

  Future<void> _select(int i) async {
    if (_paneOpen && !await _closePane()) return;
    if (!mounted) return;
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final window = WindowInfo.of(context);
    final media = MediaQuery.of(context);
    final split = window.canSplit && _paneOpen;
    final covered = _paneOpen && !split;
    final size = window.size;
    final left = !split ? 0.0 : window.bookHinge?.right ?? (size.width * 0.44).clamp(340.0, 520.0);
    final listWidth = !split ? size.width : window.bookHinge?.left ?? left;
    final tabs = Stack(
      key: _tabsKey,
      children: [
        for (final (i, page) in _pages.indexed)
          if (_visited.contains(i)) _TabLayer(active: i == _index, child: page),
      ],
    );
    return PopScope(
      canPop: _index == 0 && !_paneOpen,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        _paneOpen ? _paneKey.currentState!.maybePop() : setState(() => _index = 0);
      },
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: Motion.of(context, Motion.medium),
              curve: Motion.curve,
              left: 0,
              top: 0,
              bottom: 0,
              width: listWidth,
              child: ExcludeSemantics(
                excluding: covered,
                child: ExcludeFocus(
                  excluding: covered,
                  child: TickerMode(
                    enabled: !covered,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeRight: split,
                      child: DetailPane(
                        open: _open,
                        selectTab: _select,
                        child: Scaffold(
                          extendBody: true,
                          body: window.useRail
                              ? Row(
                                  children: [
                                    WorldTheme(
                                      world: _navItems[_index].$3,
                                      child: _NavRail(index: _index, onTap: _select),
                                    ),
                                    Expanded(
                                      child: MediaQuery.removePadding(context: context, removeLeft: true, child: tabs),
                                    ),
                                  ],
                                )
                              : tabs,
                          bottomNavigationBar: window.useRail
                              ? null
                              : WorldTheme(
                                  world: _navItems[_index].$3,
                                  child: _NavBar(index: _index, onTap: _select),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Always the same Navigator, so an open screen and anything typed
            // into it survive folding and unfolding.
            Positioned(
              left: left,
              top: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: !_paneOpen,
                child: ExcludeSemantics(
                  excluding: !_paneOpen,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: split ? Border(left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)) : null,
                    ),
                    child: MediaQuery(
                      data: split
                          // The pane lies wholly on one side of a vertical hinge.
                          ? media
                                .removePadding(removeLeft: true)
                                .copyWith(
                                  displayFeatures: [
                                    for (final f in media.displayFeatures)
                                      if (f.bounds.width > f.bounds.height) f,
                                  ],
                                )
                          : media,
                      child: Navigator(
                        key: _paneKey,
                        observers: [_depth],
                        onGenerateRoute: (_) => PageRouteBuilder<void>(opaque: false, pageBuilder: (_, _, _) => const SizedBox()),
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
}

class _DepthObserver extends NavigatorObserver {
  _DepthObserver(this.onChanged);
  final VoidCallback onChanged;
  int value = 0;

  void _add(int n) {
    value += n;
    onChanged();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _add(1);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _add(-1);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _add(-1);
}

/// Keeps a tab's scroll position while cross-fading between tabs.
class _TabLayer extends StatelessWidget {
  const _TabLayer({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ExcludeSemantics(
      excluding: !active,
      child: ExcludeFocus(
        excluding: !active,
        child: IgnorePointer(
          ignoring: !active,
          child: TickerMode(
            enabled: active,
            child: _FadeOffstage(active: active, child: child),
          ),
        ),
      ),
    ),
  );
}

class _FadeOffstage extends StatelessWidget {
  const _FadeOffstage({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !active,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: active ? 1 : 0),
      duration: active ? Motion.of(context, const Duration(milliseconds: 260)) : Duration.zero,
      curve: Motion.curve,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child),
      ),
      child: child,
    ),
  );
}

const _navItems = [('home', 'Home', World.home), ('daily', 'Daily Life', World.daily), ('money', 'Money', World.money), ('health', 'Health', World.health), ('settings', 'Settings', World.home)];

/// Side navigation for unfolded phones and tablets, within thumb reach.
class _NavRail extends StatelessWidget {
  const _NavRail({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F9FE),
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        right: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: NavigationRail(
            scrollable: true,
            backgroundColor: Colors.transparent,
            minWidth: 84,
            groupAlignment: 0,
            labelType: NavigationRailLabelType.all,
            indicatorColor: scheme.primary.withValues(alpha: 0.16),
            selectedIconTheme: IconThemeData(color: scheme.primary),
            selectedIndex: index,
            onDestinationSelected: onTap,
            destinations: [
              for (final (icon, label, _) in _navItems)
                NavigationRailDestination(
                  icon: TabGlyph(icon, key: ValueKey('tab_$icon'), selected: false, color: scheme.onSurfaceVariant),
                  selectedIcon: TabGlyph(icon, key: ValueKey('tab_$icon'), selected: true, color: scheme.primary),
                  label: Text(context.t(label)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom bar with a pill that glides to the selected tab.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const shape = StadiumBorder();
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LiquidTouch(
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  shape: shape,
                  shadows: [BoxShadow(color: Color(0x33123060), blurRadius: 24, blurStyle: BlurStyle.outer)],
                ),
                child: Frost(
                  system: true,
                  shape: shape,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedAlign(
                          duration: Motion.of(context, Motion.medium),
                          curve: Curves.easeInOutCubicEmphasized,
                          alignment: Alignment(index / (_navItems.length - 1) * 2 - 1, -1),
                          child: FractionallySizedBox(
                            widthFactor: 1 / _navItems.length,
                            child: Center(
                              heightFactor: 1,
                              child: Container(
                                margin: const EdgeInsets.only(top: 8),
                                width: 56,
                                height: 32,
                                decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, (icon, label, _)) in _navItems.indexed)
                            Expanded(
                              child: Semantics(
                                selected: i == index,
                                button: true,
                                child: InkWell(
                                  onTap: () => onTap(i),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(2, 12, 2, 10),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TabGlyph(icon, key: ValueKey('tab_$icon'), selected: i == index, color: i == index ? scheme.primary : scheme.onSurfaceVariant, size: 24),
                                        const SizedBox(height: 7),
                                        Text(
                                          context.t(label),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          // Bar labels stop growing before they would be cut off.
                                          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                                          style: Theme.of(context).textTheme.labelMedium
                                              ?.copyWith(color: i == index ? scheme.primary : scheme.onSurfaceVariant, fontWeight: i == index ? FontWeight.w600 : FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the tool behind a tapped notification. If the splash is still showing,
/// the shell picks it up as soon as it is ready.
void openToolFromNotification(AppServices services, String toolId) {
  final navigator = services.detailNavigator.currentState, tool = toolById(toolId);
  if (tool == null) return;
  if (navigator == null) {
    services.pendingTool = toolId;
    return;
  }
  // Goes on top of whatever is open, so unsaved text is never thrown away.
  navigator.push(RevealRoute<void>(builder: tool.build));
}
