import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/worlds.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/favorites_provider.dart';
import 'tools.dart';

/// Lays children out in as many equal columns as fit. Rows take the height of
/// their tallest child, so long names and large fonts never overflow.
class FlowGrid extends StatelessWidget {
  const FlowGrid({super.key, required this.children, this.minWidth = 160, this.maxColumns = 4});
  final List<Widget> children;
  final double minWidth;
  final int maxColumns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final columns = (c.maxWidth / (minWidth * scale.clamp(1, 1.6))).floor().clamp(1, maxColumns);
      return Column(
        children: [
          for (var i = 0; i < children.length; i += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // With two columns a lone last tile fills its row.
                  for (var j = i; j < i + columns; j++)
                    if (j < children.length || columns > 2) ...[
                      if (j > i) const SizedBox(width: 12),
                      Expanded(
                        child: j < children.length ? Entrance(index: j, child: children[j]) : const SizedBox(),
                      ),
                    ],
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// Icons with a name underneath, four to a row (fewer with large text).
class IconRow extends StatelessWidget {
  const IconRow({super.key, required this.actions});
  final List<(String icon, String label, void Function(BuildContext) onTap)> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = (c.maxWidth / (72 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6))).floor().clamp(2, 4);
      return Wrap(
        runSpacing: 8,
        children: [
          for (final (i, (icon, label, run)) in actions.indexed)
            SizedBox(
              width: c.maxWidth / columns,
              child: Builder(
                builder: (context) => RoundAction(icon: icon, label: label, index: i, onTap: () => run(context)),
              ),
            ),
        ],
      );
    },
  );
}

class _Status extends StatelessWidget {
  const _Status(this.id, {this.center = false});
  final String id;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final status = toolStatus(context, id);
    if (status == null) return const SizedBox();
    return Text(
      status,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: center ? TextAlign.center : null,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}

/// Daily Life: a roomy tile. [wide] puts the icon beside the text.
class PaperTile extends StatelessWidget {
  const PaperTile({super.key, required this.tool, this.wide = false});
  final AppTool tool;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t(tool.title), style: wide ? text.titleLarge : text.titleMedium),
        _Status(tool.id),
      ],
    );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 18),
      onTap: () => openTool(context, tool),
      child: wide
          ? Row(
              children: [
                RoundIcon(tool.id, size: 64),
                const SizedBox(width: 16),
                Expanded(child: label),
                FavoriteButton(tool: tool),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RoundIcon(tool.id, size: 54),
                    const Spacer(),
                    FavoriteButton(tool: tool),
                  ],
                ),
                const SizedBox(height: 18),
                Padding(padding: const EdgeInsets.only(right: 8), child: label),
              ],
            ),
    );
  }
}

/// Money: a full-width statement row.
class VaultRow extends StatelessWidget {
  const VaultRow({super.key, required this.tool});
  final AppTool tool;

  @override
  Widget build(BuildContext context) => AppCard(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
    onTap: () => openTool(context, tool),
    child: Row(
      children: [
        RoundIcon(tool.id, size: 50),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t(tool.title), style: Theme.of(context).textTheme.titleMedium),
              _Status(tool.id),
            ],
          ),
        ),
        FavoriteButton(tool: tool),
      ],
    ),
  );
}

/// Health: a calm tile, everything centred.
class PebbleTile extends StatelessWidget {
  const PebbleTile({super.key, required this.tool});
  final AppTool tool;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(10, 6, 10, 20),
    onTap: () => openTool(context, tool),
    child: Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FavoriteButton(tool: tool),
        ),
        RoundIcon(tool.id, size: 68),
        const SizedBox(height: 12),
        Text(context.t(tool.title), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
        _Status(tool.id, center: true),
      ],
    ),
  );
}

/// Calculators: a key on a keypad.
class KeyTile extends StatelessWidget {
  const KeyTile({super.key, required this.tool});
  final AppTool tool;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(14, 6, 4, 16),
    onTap: () => openTool(context, tool),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            RoundIcon(tool.id, size: 44),
            const Spacer(),
            FavoriteButton(tool: tool),
          ],
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(context.t(tool.title), style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    ),
  );
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.tool});
  final AppTool tool;

  @override
  Widget build(BuildContext context) {
    final on = context.select((FavoritesProvider p) => p.has(tool.id));
    return IconButton(
      tooltip: '${context.t(on ? 'Remove from favourites' : 'Add to favourites')}: ${context.t(tool.title)}',
      onPressed: () {
        HapticFeedback.selectionClick();
        context.read<FavoritesProvider>().toggle(tool.id);
      },
      icon: AnimatedSwitcher(
        duration: Motion.of(context, Motion.medium),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded, key: ValueKey(on), color: on ? AppColors.gold : Theme.of(context).colorScheme.outline, size: 22),
      ),
    );
  }
}

/// A round icon with its name underneath.
class RoundAction extends StatelessWidget {
  const RoundAction({super.key, required this.icon, required this.label, required this.onTap, this.index = 0});
  final int index;
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    child: Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              Glass(
                shape: const CircleBorder(),
                onTap: onTap,
                child: RoundIcon(icon, size: 54, index: index),
              ),
              const SizedBox(height: 8),
              Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    ),
  );
}

class ShortcutRow extends StatelessWidget {
  const ShortcutRow({super.key, required this.tools});
  final List<AppTool> tools;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, t) in tools.indexed)
          Entrance(
            key: ValueKey(t.id),
            index: i,
            child: Builder(
              builder: (context) => RoundAction(icon: t.id, label: context.t(t.short), onTap: () => openTool(context, t)),
            ),
          ),
      ],
    ),
  );
}

/// A category tab: its own light, title and arrangement of tools.
class HubPage extends StatelessWidget {
  const HubPage({super.key, required this.group, required this.subtitle, required this.children});
  final ToolGroup group;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => WorldTheme(
    world: group.world,
    child: Builder(
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: WorldBackdrop(
            child: SafeArea(
              bottom: false,
              child: MaxWidth(
                width: 1100,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 22, 16, 28 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    Text(context.t(group.title), style: text.headlineMedium),
                    const SizedBox(height: 2),
                    Text(context.t(subtitle), style: text.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 20),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

List<AppTool> toolsIn(ToolGroup g) => [
  for (final t in appTools)
    if (t.group == g) t,
];

/// The seven calculators, opened from Home.
class CalculatorsPage extends StatelessWidget {
  const CalculatorsPage({super.key});

  @override
  Widget build(BuildContext context) => WorldTheme(
    world: World.calc,
    child: Builder(
      builder: (context) => AppPage(
        title: context.t('Smart Calculators'),
        body: ListView(
          padding: pagePadding,
          children: [
            FlowGrid(minWidth: 150, children: [for (final t in toolsIn(ToolGroup.calculators)) KeyTile(tool: t)]),
          ],
        ),
      ),
    ),
  );
}
