import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/database/crud_repository.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/motion.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_kit.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../shared/providers/settings_provider.dart';
import 'shopping_item.dart';
import 'shopping_provider.dart';

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key});

  Future<void> _edit(BuildContext context, [ShoppingItem? item]) {
    final p = context.read<ShoppingProvider>();
    final symbol = context.read<SettingsProvider>().currency.symbol;
    return showFormSheet(
      context,
      title: context.t(item == null ? 'Add item' : 'Edit item'),
      fields: (context, f) => [
        AppTextField(f, 'name', label: context.t('Item name'), initial: item?.name ?? '', required: true, maxLength: 80),
        NumberField(f, 'quantity', label: context.t('Quantity'), initial: item?.quantity ?? 1, max: 100000),
        ChoiceField<String>(f, 'unit', label: context.t('Unit'), options: {for (final u in ShoppingItem.units) u: context.t(u)}, initial: item?.unit ?? 'pcs'),
        NumberField(f, 'price', label: context.t('Price per unit (optional)'), initial: item == null || item.price == 0 ? null : item.price / 100, required: false, allowMin: true, prefix: symbol),
      ],
      onSave: (f) async {
        final duplicate = context.t('This item is already in your list.');
        try {
          await p.save(
            ShoppingItem(
              id: item?.id,
              name: f.text('name'),
              quantity: f.number('quantity')!,
              unit: f.value('unit'),
              price: toMinor(f.number('price') ?? 0),
              purchased: item?.purchased ?? false,
              purchasedAt: item?.purchasedAt,
              createdAt: item?.createdAt ?? DateTime.now(),
            ),
          );
        } on DuplicateRecordException {
          return duplicate;
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: AppPage(
      title: context.t('Shopping List'),
      onAdd: () => _edit(context),
      addLabel: context.t('Add item'),
      bottom: TabBar(
        tabs: [
          Tab(text: context.t('List')),
          Tab(text: context.t('History')),
        ],
      ),
      body: LoadGate(
        providers: [context.watch<ShoppingProvider>()],
        builder: (context) => TabBarView(children: [_list(context), _history(context)]),
      ),
    ),
  );

  Widget _list(BuildContext context) {
    final p = context.watch<ShoppingProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final items = p.active;
    if (items.isEmpty) {
      return EmptyState(icon: Icons.shopping_basket_outlined, title: context.t('Your list is empty'), message: context.t('Add what you need and tick it off while you shop.'));
    }
    final done = items.where((i) => i.purchased).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('Total shopping cost')),
              CountUp(
                p.total / 100,
                format: cur.format,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              ProgressBar(done / items.length, color: const Color(0xFFE3BE6C), background: Colors.white24),
              const SizedBox(height: 8),
              Text(context.t('{done} of {total} bought · {amount} spent', {'done': done, 'total': items.length, 'amount': cur.minor(p.spent)})),
            ],
          ),
        ),
        for (final (i, item) in items.indexed)
          Entrance(
            key: ValueKey(item.id),
            index: i,
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(6, 6, 4, 6),
              onTap: () => p.setPurchased(item, !item.purchased),
              child: Row(
                children: [
                  TickBox(value: item.purchased, label: item.name, onChanged: (v) => p.setPurchased(item, v)),
                  Expanded(
                    child: AnimatedOpacity(
                      opacity: item.purchased ? 0.5 : 1,
                      duration: Motion.of(context, Motion.medium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(decoration: item.purchased ? TextDecoration.lineThrough : null)),
                          Text('${trimNum(item.quantity)} ${context.t(item.unit)}${item.price == 0 ? '' : ' × ${cur.minor(item.price)}'}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  if (item.price > 0) Text(cur.minor(item.total), style: Theme.of(context).textTheme.titleSmall),
                  ItemMenu(onEdit: () => _edit(context, item), onDelete: () => confirmDelete(context, item.name, () => p.remove(item.id!))),
                ],
              ),
            ),
          ),
        if (done > 0)
          OutlinedButton.icon(
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(context.t('Move bought items to history')),
            onPressed: () async {
              await p.finish();
              if (context.mounted) showSnack(context, context.t('Moved to history'));
            },
          ),
      ],
    );
  }

  Widget _history(BuildContext context) {
    final p = context.watch<ShoppingProvider>();
    final cur = context.watch<SettingsProvider>().currency;
    final history = p.history;
    if (history.isEmpty) {
      return EmptyState(icon: Icons.history_rounded, title: context.t('No shopping history yet'), message: context.t('Bought items appear here after you move them from the list.'));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        for (final e in history.entries) ...[
          SectionTitle('${context.l10n.relative(e.key)} · ${cur.minor(e.value.fold(0, (a, i) => a + i.total))}'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final i in e.value)
                  ListTile(
                    title: Text(i.name),
                    subtitle: Text('${trimNum(i.quantity)} ${context.t(i.unit)}${i.price == 0 ? '' : ' · ${cur.minor(i.total)}'}'),
                    trailing: IconButton(
                      tooltip: context.t('Add to list again'),
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      onPressed: () async {
                        try {
                          await p.addAgain(i);
                          if (context.mounted) showSnack(context, context.t('Added to your list'));
                        } on DuplicateRecordException {
                          if (context.mounted) showSnack(context, context.t('This item is already in your list.'));
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
        TextButton.icon(
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(context.t('Clear history')),
          onPressed: () => confirmDelete(context, context.t('Shopping history'), p.clearHistory),
        ),
      ],
    );
  }
}
