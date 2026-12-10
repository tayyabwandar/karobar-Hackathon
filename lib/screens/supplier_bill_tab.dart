import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/dm_order_parser.dart';
import '../services/karobar_store.dart';
import '../services/supplier_bill_detector.dart';
import '../services/supplier_detector_controller.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';

/// Tab view for scanning supplier bills/receipts and detecting hidden
/// unit-price hikes in the Premium Dark (Violet & Gold) theme.
class SupplierBillTab extends StatelessWidget {
  const SupplierBillTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Selector<
            KarobarStore,
            ({int hikeCount, double extraCost, int skuCount})
          >(
            selector: (_, store) => (
              hikeCount: store.supplierHikeAlerts.length,
              extraCost: store.totalHikeExtraCost,
              skuCount: store.trackedSupplierSkuCount,
            ),
            builder: (context, metrics, _) {
              return Row(
                children: [
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Price Hikes',
                      value: '${metrics.hikeCount}',
                      accent: metrics.hikeCount > 0
                          ? KarobarColors.danger
                          : KarobarColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Extra Cost',
                      value: DmOrderParser.formatPkr(metrics.extraCost),
                      accent: metrics.extraCost > 0
                          ? KarobarColors.accentSecondaryLight
                          : KarobarColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Tracked SKUs',
                      value: '${metrics.skuCount}',
                      accent: KarobarColors.accentPrimary,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          Consumer<SupplierDetectorController>(
            builder: (context, ctrl, _) {
              return Card(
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
                              color: KarobarColors.accentSecondary.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.trending_up_rounded,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Supplier Bill Price-Hike Detector',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: KarobarColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Paste a supplier receipt to spot rate jumps instantly',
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

                      const Text(
                        'Quick Demo Supplier Bills (tap to compare vs baseline):',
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
                        children: SupplierBillDetector.sampleBills.map((
                          sample,
                        ) {
                          return ActionChip(
                            avatar: const Icon(
                              Icons.receipt_outlined,
                              size: 16,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                            backgroundColor: KarobarColors.bgCanvas,
                            side: const BorderSide(
                              color: KarobarColors.borderSubtle,
                            ),
                            label: Text(
                              sample.title,
                              style: const TextStyle(
                                fontSize: 12,
                                color: KarobarColors.textPrimary,
                              ),
                            ),
                            onPressed: () {
                              ctrl.applySample(sample);
                              showKarobarSnack(
                                context,
                                'Scanned ${ctrl.draftItems.length} supplier item(s) against price history.',
                              );
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: ctrl.billInputController,
                        minLines: 4,
                        maxLines: 8,
                        style: const TextStyle(color: KarobarColors.textPrimary),
                        decoration: const InputDecoration(
                          hintText:
                              'Example:\nSupplier: Lahore Wholesale Traders\n50 kg Basmati Rice @ 375\n24 bottle Cooking Oil @ 535',
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            onPressed: () => _pasteBill(context, ctrl),
                            icon: const Icon(
                              Icons.content_paste_rounded,
                              size: 18,
                              color: KarobarColors.accentSecondary,
                            ),
                            label: const Text('Paste'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () => _scanBill(context, ctrl),
                              icon: const Icon(
                                Icons.manage_search_rounded,
                                color: KarobarColors.accentSecondaryLight,
                              ),
                              label: const Text(
                                'Detect Price Hikes',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 14),

          Consumer<SupplierDetectorController>(
            builder: (context, ctrl, _) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  );
                },
                child: ctrl.hasDraft
                    ? _SupplierDraftCard(
                        key: const ValueKey('sup_draft'),
                        ctrl: ctrl,
                      )
                    : Container(
                        key: const ValueKey('sup_hint'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: KarobarColors.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: KarobarColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              color: KarobarColors.accentSecondary,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Tap a demo bill above or scan your own receipt to compare rates against past purchases.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: KarobarColors.textSecondary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _showAddSupplierItemDialog(context, ctrl),
                              child: const Text('Add Item'),
                            ),
                          ],
                        ),
                      ),
              );
            },
          ),

          const SizedBox(height: 18),
          _HistorySection(),
        ],
      ),
    );
  }

  Future<void> _pasteBill(
    BuildContext context,
    SupplierDetectorController ctrl,
  ) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!context.mounted) return;
    if (text.isEmpty) {
      showKarobarSnack(context, 'Clipboard is empty.');
      return;
    }
    ctrl.setRawBillAndParse(text);
    showKarobarSnack(
      context,
      'Scanned ${ctrl.draftItems.length} item(s) from clipboard.',
    );
  }

  void _scanBill(BuildContext context, SupplierDetectorController ctrl) {
    if (ctrl.billInputController.text.trim().isEmpty) {
      showKarobarSnack(context, 'Please paste or type a supplier bill first.');
      return;
    }
    final count = ctrl.parseCurrentInput();
    if (count == 0) {
      showKarobarSnack(
        context,
        'No line items detected. You can add items manually below.',
      );
    } else {
      showKarobarSnack(
        context,
        'Compared $count item(s) against previous supplier rates.',
      );
    }
  }
}

class _SupplierDraftCard extends StatelessWidget {
  const _SupplierDraftCard({super.key, required this.ctrl});

  final SupplierDetectorController ctrl;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KarobarStore>();
    final draft = ctrl.buildDraftBill();
    final previewAlerts = store.previewSupplierBillAlerts(draft);
    final alertByKey = <String, PriceHikeAlert>{
      for (final a in previewAlerts)
        SupplierBillDetector.normalizeItemKey(a.itemName): a,
    };
    final hikeAlerts = previewAlerts.where((a) => a.isHike).toList();
    final extraImpact = hikeAlerts.fold<double>(
      0,
      (sum, a) => sum + a.extraCostImpact,
    );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: hikeAlerts.isNotEmpty
              ? KarobarColors.danger
              : KarobarColors.accentSecondary,
          width: 1.4,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Bill Scan & Rate Audit',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddSupplierItemDialog(context, ctrl),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Item'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              TextField(
                controller: ctrl.supplierNameController,
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Supplier / Vendor Name',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              if (hikeAlerts.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: KarobarColors.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: KarobarColors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: KarobarColors.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${hikeAlerts.length} price hike(s) detected • Extra impact: ${DmOrderParser.formatPkr(extraImpact)}',
                          style: const TextStyle(
                            color: KarobarColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              ...List.generate(ctrl.draftItems.length, (index) {
                final item = ctrl.draftItems[index];
                final key = SupplierBillDetector.normalizeItemKey(item.name);
                final alert = alertByKey[key];

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: KarobarColors.bgCanvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: KarobarColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RtlAwareText(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: KarobarColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${DmOrderParser.formatQty(item.quantity)} ${item.unit} × ${DmOrderParser.formatPkr(item.unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: KarobarColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            DmOrderParser.formatPkr(item.lineTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove item',
                            onPressed: () => ctrl.removeItemAt(index),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: KarobarColors.danger,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _PriceVarianceBadge(alert: alert),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: KarobarColors.accentPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: KarobarColors.accentPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Supplier Bill Total',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: KarobarColors.textSecondary,
                      ),
                    ),
                    Text(
                      DmOrderParser.formatPkr(ctrl.draftTotal),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => _saveBill(context, ctrl, store),
                icon: const Icon(
                  Icons.fact_check_rounded,
                  color: KarobarColors.accentSecondaryLight,
                ),
                label: const Text(
                  'Save Bill & Log Price Hikes',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveBill(
    BuildContext context,
    SupplierDetectorController ctrl,
    KarobarStore store,
  ) {
    if (ctrl.draftItems.isEmpty) {
      showKarobarSnack(context, 'Add at least one item before saving.');
      return;
    }
    final record = store.recordSupplierBill(ctrl.buildDraftBill());
    ctrl.resetDraft();

    if (record.hikeCount > 0) {
      showKarobarSnack(
        context,
        'Saved ${record.billNumber}: ${record.hikeCount} price hike(s) flagged (+${DmOrderParser.formatPkr(record.totalExtraCost)}).',
      );
    } else {
      showKarobarSnack(
        context,
        'Saved ${record.billNumber} as baseline. No price hikes found.',
      );
    }
  }
}

class _PriceVarianceBadge extends StatelessWidget {
  const _PriceVarianceBadge({required this.alert});

  final PriceHikeAlert? alert;

  @override
  Widget build(BuildContext context) {
    if (alert == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: KarobarColors.accentPrimary.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'NEW BASELINE RATE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: KarobarColors.textPrimary,
          ),
        ),
      );
    }

    final pct = alert!.percentChange.abs().toStringAsFixed(1);
    final Color color;
    final String text;

    if (alert!.severity == PriceHikeSeverity.high) {
      color = KarobarColors.danger;
      text =
          'HIGH HIKE +$pct% (was ${DmOrderParser.formatPkr(alert!.previousUnitPrice)} -> ${DmOrderParser.formatPkr(alert!.newUnitPrice)} | +${DmOrderParser.formatPkr(alert!.extraCostImpact)})';
    } else if (alert!.severity == PriceHikeSeverity.watch) {
      color = KarobarColors.accentSecondaryLight;
      text =
          'PRICE WATCH +$pct% (was ${DmOrderParser.formatPkr(alert!.previousUnitPrice)} -> ${DmOrderParser.formatPkr(alert!.newUnitPrice)} | +${DmOrderParser.formatPkr(alert!.extraCostImpact)})';
    } else {
      color = KarobarColors.success;
      text =
          'PRICE DROP -$pct% (was ${DmOrderParser.formatPkr(alert!.previousUnitPrice)} -> ${DmOrderParser.formatPkr(alert!.newUnitPrice)})';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer2<KarobarStore, SupplierDetectorController>(
      builder: (context, store, ctrl, _) {
        final filter = ctrl.filter;
        final alerts = switch (filter) {
          PriceHikeFilter.allHikes => store.supplierHikeAlerts,
          PriceHikeFilter.highOnly =>
            store.supplierHikeAlerts
                .where((a) => a.severity == PriceHikeSeverity.high)
                .toList(),
          PriceHikeFilter.bills => const <PriceHikeAlert>[],
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PriceHikeFilter.values.map((option) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(option.label),
                      selected: filter == option,
                      onSelected: (_) => ctrl.setFilter(option),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            if (filter == PriceHikeFilter.bills)
              ...store.supplierBills.map(
                (bill) => _SupplierBillTile(
                  bill: bill,
                  onDelete: () =>
                      _confirmDeleteSupplierBill(context, store, bill),
                ),
              )
            else if (alerts.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: KarobarColors.bgSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: KarobarColors.borderSubtle),
                ),
                child: const Text(
                  'No price hikes logged yet. Scan a supplier bill above to compare against baseline rates.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: KarobarColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              )
            else
              ...alerts.map((alert) => _HikeAlertCard(alert: alert)),
          ],
        );
      },
    );
  }
}

class _HikeAlertCard extends StatelessWidget {
  const _HikeAlertCard({required this.alert});

  final PriceHikeAlert alert;

  @override
  Widget build(BuildContext context) {
    final isHigh = alert.severity == PriceHikeSeverity.high;
    final badgeColor = isHigh
        ? KarobarColors.danger
        : KarobarColors.accentSecondaryLight;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
                        alert.itemName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: KarobarColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${alert.supplierName} • ${alert.newBillNumber} vs ${alert.previousBillNumber}',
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
                    color: badgeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+${alert.percentChange.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${DmOrderParser.formatPkr(alert.previousUnitPrice)} -> ${DmOrderParser.formatPkr(alert.newUnitPrice)} / ${alert.unit}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: KarobarColors.textPrimary,
                  ),
                ),
                Text(
                  'Impact: +${DmOrderParser.formatPkr(alert.extraCostImpact)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () async {
                  final msg = SupplierBillDetector.formatDisputeMessage(alert);
                  await Clipboard.setData(ClipboardData(text: msg));
                  if (!context.mounted) return;
                  showKarobarSnack(
                    context,
                    'Supplier rate inquiry copied for WhatsApp!',
                  );
                },
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: KarobarColors.accentSecondaryLight,
                ),
                label: const Text('Copy Dispute Message'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplierBillTile extends StatelessWidget {
  const _SupplierBillTile({required this.bill, required this.onDelete});

  final SupplierBillRecord bill;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: KarobarColors.accentPrimary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: KarobarColors.accentSecondaryLight,
          ),
        ),
        title: Text(
          bill.supplierName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: KarobarColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${bill.billNumber} • ${bill.items.length} items • ${bill.hikeCount} hike(s)',
          style: const TextStyle(
            fontSize: 12,
            color: KarobarColors.textSecondary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DmOrderParser.formatPkr(bill.totalAmount),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: KarobarColors.accentSecondaryLight,
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Delete supplier bill',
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
      ),
    );
  }
}

Future<void> _confirmDeleteSupplierBill(
  BuildContext context,
  KarobarStore store,
  SupplierBillRecord bill,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete ${bill.billNumber}?'),
      content: Text(
        'Remove ${bill.billNumber} (${bill.supplierName}) from supplier history?',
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
    store.deleteSupplierBill(bill.billNumber);
    if (context.mounted) {
      showKarobarSnack(context, '${bill.billNumber} deleted.');
    }
  }
}

Future<void> _showAddSupplierItemDialog(
  BuildContext context,
  SupplierDetectorController ctrl,
) async {
  final nameCtrl = TextEditingController();
  final qtyCtrl = TextEditingController(text: '1');
  final unitCtrl = TextEditingController(text: 'kg');
  final priceCtrl = TextEditingController();

  final created = await showDialog<OrderItem>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add Supplier Line Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Item Name'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Unit (kg/pcs)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Unit Cost (Rs)'),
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
            final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1;
            final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
            if (name.isEmpty || price <= 0) return;
            Navigator.of(ctx).pop(
              OrderItem(
                name: name,
                quantity: qty <= 0 ? 1 : qty,
                unit: unitCtrl.text.trim().isEmpty
                    ? 'pcs'
                    : unitCtrl.text.trim(),
                unitPrice: price,
              ),
            );
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );

  nameCtrl.dispose();
  qtyCtrl.dispose();
  unitCtrl.dispose();
  priceCtrl.dispose();

  if (created != null) {
    ctrl.addItem(created);
  }
}
