import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/providers/crud_provider.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../theme/worlds.dart';
import 'glass.dart';
import 'live_blur.dart';
import 'motion_widgets.dart';

const pagePadding = EdgeInsets.fromLTRB(16, 8, 16, 32);

/// Screen shell: app bar, optional add button, and content capped at a
/// comfortable width on tablets.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.body, this.actions, this.onAdd, this.addLabel, this.bottom});

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final VoidCallback? onAdd;
  final String? addLabel;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) => WorldBackdrop(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title), actions: [...?actions, const SizedBox(width: 4)], bottom: bottom == null ? null : _PillTabs(bottom!)),
      floatingActionButton: onAdd == null
          ? null
          : PopIn(
              child: FloatingActionButton.extended(
                heroTag: null,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onAdd!();
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(addLabel ?? context.t('Add')),
              ),
            ),
      body: SafeArea(top: false, child: MaxWidth(child: body)),
    ),
  );
}

/// Tabs inside a glass capsule.
class _PillTabs extends StatelessWidget implements PreferredSizeWidget {
  const _PillTabs(this.child);
  final PreferredSizeWidget child;

  @override
  Size get preferredSize => Size.fromHeight(child.preferredSize.height + 8);

  @override
  Widget build(BuildContext context) => MaxWidth(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Glass(shape: const StadiumBorder(), child: child),
    ),
  );
}

class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.width = 720});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Glass card. Gives under the finger and springs back when it is tappable.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.onLongPress, this.padding = const EdgeInsets.all(16), this.color, this.gradient, this.margin = const EdgeInsets.only(bottom: 12)});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Glass(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(WorldStyle.radius)),
      onTap: onTap,
      onLongPress: onLongPress,
      color: color,
      gradient: gradient,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// The headline panel, lit in the category's own colour.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(22),
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: WorldStyle.of(context).hero),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: child,
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 44});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = color ?? scheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base.withValues(alpha: 0.26), base.withValues(alpha: 0.12)]),
      ),
      child: Icon(icon, color: base, size: size * 0.5),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 0, 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium?.merge(titleFont).copyWith(fontSize: 13))),
        ),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// Label on the left, value on the right.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.strong = false, this.color});
  final String label, value;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (strong ? text.titleMedium : text.bodyLarge)?.copyWith(fontWeight: strong ? FontWeight.w600 : FontWeight.w500, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String? message, actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopIn(child: IconBadge(icon, size: 88)),
          const SizedBox(height: 20),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
          if (actionLabel != null) ...[const SizedBox(height: 20), FilledButton(onPressed: onAction, child: Text(actionLabel!))],
        ],
      ),
    ),
  );
}

/// Shows loading, error-with-retry, or the content of one or more providers.
class LoadGate extends StatelessWidget {
  const LoadGate({super.key, required this.providers, required this.builder});
  final List<LoadableProvider> providers;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final failed = providers.where((p) => p.error != null);
    if (failed.isNotEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: context.t('Could not load your data'),
        message: context.t('Your saved data has not been changed. Please try again.'),
        actionLabel: context.t('Try again'),
        onAction: () {
          for (final p in failed.toList()) {
            p.load();
          }
        },
      );
    }
    if (providers.any((p) => !p.loaded)) return const Center(child: CircularProgressIndicator());
    return builder(context);
  }
}

Future<bool> confirm(BuildContext context, {required String title, required String message, required String action, bool destructive = true}) async {
  final scheme = Theme.of(context).colorScheme;
  return await showDialog<bool>(
        context: context,
        barrierColor: const Color(0x4D12306B),
        builder: (context) => BackdropFilter(
          enabled: LiveBlur.instance.value,
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AlertDialog(
            backgroundColor: Colors.white.withValues(alpha: 0.88),
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('Cancel'))),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(64, 44), backgroundColor: destructive ? scheme.error : null, foregroundColor: destructive ? scheme.onError : null),
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ),
      ) ??
      false;
}

void showSnack(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Asks first, then deletes and reports the outcome.
Future<bool> confirmDelete(BuildContext context, String name, Future<void> Function() delete) async {
  final ok = await confirm(context, title: context.t('Delete?'), message: context.t('"{name}" will be permanently deleted.', {'name': name}), action: context.t('Delete'));
  if (!ok) return false;
  try {
    await delete();
    if (context.mounted) showSnack(context, context.t('Deleted'));
    return true;
  } catch (_) {
    if (context.mounted) showSnack(context, context.t('Something went wrong. Please try again.'));
    return false;
  }
}

/// Edit / Delete overflow menu.
class ItemMenu extends StatelessWidget {
  const ItemMenu({super.key, this.onEdit, required this.onDelete, this.extra = const {}});
  final VoidCallback? onEdit;
  final VoidCallback onDelete;
  final Map<String, VoidCallback> extra;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    icon: Icon(Icons.more_vert_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
    onSelected: (f) => f(),
    itemBuilder: (context) => [
      for (final e in extra.entries) PopupMenuItem(value: e.value, child: Text(e.key)),
      if (onEdit != null) PopupMenuItem(value: onEdit, child: Text(context.t('Edit'))),
      PopupMenuItem(value: onDelete, child: Text(context.t('Delete'))),
    ],
  );
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged, this.autofocus = false});
  final String hint;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    autofocus: autofocus,
    textInputAction: TextInputAction.search,
    onChanged: onChanged,
    decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
  );
}

/// Horizontally scrolling single-choice filter.
class FilterChips<V> extends StatelessWidget {
  const FilterChips({super.key, required this.options, required this.value, required this.onChanged});
  final Map<V, String> options;
  final V value;
  final ValueChanged<V> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        for (final e in options.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: Text(e.value), selected: e.key == value, onSelected: (_) => onChanged(e.key)),
          ),
      ],
    ),
  );
}

class NoticeCard extends StatelessWidget {
  const NoticeCard(this.text, {super.key, this.icon = Icons.info_outline_rounded, this.action, this.onAction});
  final String text;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: scheme.secondary.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(22)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurface)),
                if (action != null)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 40), alignment: Alignment.centerLeft),
                    onPressed: onAction,
                    child: Text(action!),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HealthDisclaimer extends StatelessWidget {
  const HealthDisclaimer({super.key});
  @override
  Widget build(BuildContext context) =>
      NoticeCard(context.t('Health figures here are for information only. They are not a medical diagnosis. Please ask a doctor about any health concern.'), icon: Icons.health_and_safety_outlined);
}
