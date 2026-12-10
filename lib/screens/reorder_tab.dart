import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/dm_order_parser.dart';
import '../services/karobar_store.dart';
import '../services/reorder_controller.dart';
import '../services/reorder_negotiation_engine.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';

/// Smart Wholesale Reorder List & Supplier Negotiation Drafter tab
/// styled in the Premium Dark (Violet & Gold) theme.
class ReorderTab extends StatelessWidget {
  const ReorderTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<KarobarStore, ReorderController>(
      builder: (context, store, ctrl, _) {
        final allSuggestions = store.reorderSuggestions;
        final reorderNeeded = allSuggestions
            .where((s) => s.needsReorder)
            .toList();

        final suppliers = allSuggestions
            .map((s) => s.supplierName)
            .toSet()
            .toList();
        final activeSupplier =
            (ctrl.selectedSupplier != null &&
                suppliers.contains(ctrl.selectedSupplier))
            ? ctrl.selectedSupplier!
            : (suppliers.isNotEmpty ? suppliers.first : 'General Supplier');

        final supplierReorderItems = reorderNeeded
            .where((s) => s.supplierName == activeSupplier)
            .toList();
        final draftItems = supplierReorderItems.isNotEmpty
            ? supplierReorderItems
            : allSuggestions
                  .where((s) => s.supplierName == activeSupplier)
                  .toList();

        final estCost = reorderNeeded.fold<double>(
          0,
          (sum, s) => sum + s.estimatedOrderCost,
        );
        final estSavings = reorderNeeded.fold<double>(
          0,
          (sum, s) => sum + s.savingsFor(ctrl.strategy),
        );

        final draftText = ReorderNegotiationEngine.formatNegotiationDraft(
          supplierName: activeSupplier,
          items: draftItems,
          strategy: ctrl.strategy,
        );

        final visibleList = ctrl.onlyNeedReorder
            ? reorderNeeded
            : allSuggestions;

        return ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
          children: [
            Row(
              children: [
                Expanded(
                  child: KarobarMetricTile(
                    label: 'Low SKUs',
                    value: '${reorderNeeded.length}',
                    accent: reorderNeeded.isNotEmpty
                        ? KarobarColors.danger
                        : KarobarColors.success,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KarobarMetricTile(
                    label: 'Est. Order',
                    value: DmOrderParser.formatPkr(estCost),
                    accent: KarobarColors.accentSecondaryLight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KarobarMetricTile(
                    label: 'Target Save',
                    value: DmOrderParser.formatPkr(estSavings),
                    accent: KarobarColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Supplier Negotiation Drafter Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: KarobarColors.accentPrimary.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.handshake_outlined,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Supplier Negotiation Drafter',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: KarobarColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Auto-draft bulk RFQs using stock demand & hike history',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: KarobarColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (suppliers.isNotEmpty) ...[
                      const Text(
                        'Select Supplier:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: KarobarColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: suppliers.map((supplier) {
                          final selected = supplier == activeSupplier;
                          return ChoiceChip(
                            label: Text(supplier),
                            selected: selected,
                            selectedColor: KarobarColors.accentPrimary,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: selected
                                  ? KarobarColors.textPrimary
                                  : KarobarColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                ctrl.setSelectedSupplier(supplier),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                    ],

                    const Text(
                      'Negotiation Target:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: KarobarColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: NegotiationStrategy.values.map((strategy) {
                        final selected = ctrl.strategy == strategy;
                        return ChoiceChip(
                          label: Text(strategy.label),
                          selected: selected,
                          selectedColor: KarobarColors.accentSecondary
                              .withValues(alpha: 0.22),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: selected
                                ? KarobarColors.accentSecondaryLight
                                : KarobarColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => ctrl.setStrategy(strategy),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: KarobarColors.bgCanvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: KarobarColors.borderSubtle),
                      ),
                      child: SelectableText(
                        draftText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: KarobarColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: draftText),
                              );
                              if (!context.mounted) return;
                              showKarobarSnack(
                                context,
                                'Negotiation RFQ copied for $activeSupplier!',
                              );
                            },
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                            label: const Text('Copy Draft'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          onPressed: draftItems.isEmpty
                              ? null
                              : () {
                                  store.placeWholesaleReorder(
                                    supplierName: activeSupplier,
                                    items: draftItems,
                                    strategy: ctrl.strategy,
                                  );
                                  showKarobarSnack(
                                    context,
                                    'Restocked ${draftItems.length} item(s) from $activeSupplier!',
                                  );
                                },
                          icon: const Icon(
                            Icons.local_shipping_outlined,
                            size: 18,
                            color: KarobarColors.accentSecondary,
                          ),
                          label: const Text('Mark Ordered'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Smart Wholesale Reorder List',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _showSkuEditorDialog(context, store),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add SKU'),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: Text(
                    ctrl.onlyNeedReorder ? 'Need Reorder' : 'All SKUs',
                  ),
                  selected: ctrl.onlyNeedReorder,
                  onSelected: ctrl.toggleOnlyNeedReorder,
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (visibleList.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: KarobarColors.bgSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: KarobarColors.borderSubtle),
                ),
                child: const Text(
                  'All tracked SKUs are comfortably stocked!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KarobarColors.success),
                ),
              )
            else
              ...visibleList.map(
                (suggestion) => _ReorderSkuCard(
                  suggestion: suggestion,
                  strategy: ctrl.strategy,
                  onEditStock: () => _showSkuEditorDialog(
                    context,
                    store,
                    existing: suggestion.stockItem,
                  ),
                  onDelete: () =>
                      _confirmDeleteSku(context, store, suggestion.stockItem),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _showSkuEditorDialog(
    BuildContext context,
    KarobarStore store, {
    WholesaleStockItem? existing,
  }) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'kg');
    final stockCtrl = TextEditingController(
      text: existing != null
          ? DmOrderParser.formatQty(existing.currentStock)
          : '0',
    );
    final reorderCtrl = TextEditingController(
      text: existing != null
          ? DmOrderParser.formatQty(existing.reorderPoint)
          : '10',
    );
    final targetCtrl = TextEditingController(
      text: existing != null
          ? DmOrderParser.formatQty(existing.targetStock)
          : '50',
    );
    final supplierCtrl = TextEditingController(
      text: existing?.preferredSupplier ?? 'Lahore Wholesale Traders',
    );
    final costCtrl = TextEditingController(
      text: existing != null
          ? DmOrderParser.formatQty(existing.defaultUnitCost)
          : '100',
    );

    final saved = await showDialog<WholesaleStockItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit SKU: ${existing.name}' : 'Add Wholesale SKU'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Item Name'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(labelText: 'Unit'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: stockCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Current Stock',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: reorderCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Reorder Point',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Target Stock',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: supplierCtrl,
                decoration: const InputDecoration(
                  labelText: 'Preferred Supplier',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: costCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Default Unit Cost (Rs)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final unit = unitCtrl.text.trim().isEmpty
                  ? 'pcs'
                  : unitCtrl.text.trim();
              final stock = double.tryParse(stockCtrl.text.trim()) ?? 0;
              final reorder = double.tryParse(reorderCtrl.text.trim()) ?? 10;
              final target = double.tryParse(targetCtrl.text.trim()) ?? 50;
              final cost = double.tryParse(costCtrl.text.trim()) ?? 0;
              final supplier = supplierCtrl.text.trim().isEmpty
                  ? 'General Supplier'
                  : supplierCtrl.text.trim();

              Navigator.of(ctx).pop(
                WholesaleStockItem(
                  name: name,
                  unit: unit,
                  currentStock: stock < 0 ? 0 : stock,
                  reorderPoint: reorder < 0 ? 0 : reorder,
                  targetStock: target <= 0 ? 10 : target,
                  preferredSupplier: supplier,
                  defaultUnitCost: cost < 0 ? 0 : cost,
                ),
              );
            },
            child: Text(isEdit ? 'Update' : 'Add'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    unitCtrl.dispose();
    stockCtrl.dispose();
    reorderCtrl.dispose();
    targetCtrl.dispose();
    supplierCtrl.dispose();
    costCtrl.dispose();

    if (saved != null) {
      store.addOrUpdateStockItem(saved, previousName: existing?.name);
      if (context.mounted) {
        showKarobarSnack(
          context,
          isEdit ? '${saved.name} updated.' : '${saved.name} added.',
        );
      }
    }
  }

  Future<void> _confirmDeleteSku(
    BuildContext context,
    KarobarStore store,
    WholesaleStockItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${item.name}?'),
        content: const Text(
          'Remove this SKU from your wholesale reorder catalog?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KarobarColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      store.deleteStockItem(item.name);
      if (context.mounted) {
        showKarobarSnack(context, '${item.name} removed.');
      }
    }
  }
}

class _ReorderSkuCard extends StatelessWidget {
  const _ReorderSkuCard({
    required this.suggestion,
    required this.strategy,
    required this.onEditStock,
    required this.onDelete,
  });

  final ReorderSuggestion suggestion;
  final NegotiationStrategy strategy;
  final VoidCallback onEditStock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = switch (suggestion.urgency) {
      ReorderUrgency.critical => KarobarColors.danger,
      ReorderUrgency.restock => KarobarColors.accentSecondaryLight,
      ReorderUrgency.healthy => KarobarColors.success,
    };

    final stock = suggestion.stockItem;
    final ratio = stock.targetStock > 0
        ? (stock.currentStock / stock.targetStock).clamp(0.0, 1.0)
        : 1.0;
    final targetRate = suggestion.targetUnitPriceFor(strategy);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(KarobarColors.cardRadius),
        onTap: onEditStock,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RtlAwareText(
                          suggestion.itemName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${suggestion.supplierName} • Sold: ${DmOrderParser.formatQty(suggestion.recentSoldQty)} ${suggestion.unit}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: KarobarColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: urgencyColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      suggestion.needsReorder
                          ? '${suggestion.urgency.label} • +${DmOrderParser.formatQty(suggestion.suggestedQty)} ${suggestion.unit}'
                          : suggestion.urgency.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: urgencyColor,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete SKU',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: KarobarColors.danger,
                    ),
                    onPressed: onDelete,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: ratio,
                  backgroundColor: KarobarColors.borderSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(urgencyColor),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Stock: ${DmOrderParser.formatQty(stock.currentStock)} / ${DmOrderParser.formatQty(stock.targetStock)} ${suggestion.unit}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: KarobarColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Last ${DmOrderParser.formatPkr(suggestion.lastUnitCost)} -> Target ${DmOrderParser.formatPkr(targetRate)}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
