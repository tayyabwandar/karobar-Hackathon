import '../models/karobar_models.dart';
import 'dm_order_parser.dart';
import 'supplier_bill_detector.dart';

/// Computes smart wholesale reorder quantities from stock levels, invoice
/// demand, and supplier price-hike history, and drafts WhatsApp negotiation RFQs.
class ReorderNegotiationEngine {
  const ReorderNegotiationEngine._();

  /// Builds prioritized [ReorderSuggestion] items across [stockItems].
  static List<ReorderSuggestion> buildSuggestions({
    required List<WholesaleStockItem> stockItems,
    required List<InvoiceRecord> invoices,
    required List<SupplierBillRecord> supplierBills,
  }) {
    final soldByKey = <String, double>{};
    for (final inv in invoices) {
      for (final item in inv.items) {
        final key = SupplierBillDetector.normalizeItemKey(item.name);
        soldByKey[key] = (soldByKey[key] ?? 0) + item.quantity;
      }
    }

    final suggestions = stockItems.map((stock) {
      final key = SupplierBillDetector.normalizeItemKey(stock.name);
      final soldQty = soldByKey[key] ?? 0;

      double latestCost = stock.defaultUnitCost;
      double? previousCost;
      final matchedPrices = <double>[];

      for (final bill in supplierBills) {
        for (final item in bill.items) {
          if (SupplierBillDetector.normalizeItemKey(item.name) == key) {
            matchedPrices.add(item.unitPrice);
          }
        }
      }

      if (matchedPrices.isNotEmpty) {
        latestCost = matchedPrices.first;
        if (matchedPrices.length > 1) {
          previousCost = matchedPrices[1];
        }
      }

      // Boost target slightly if sales velocity exceeds remaining stock.
      final demandBoost = soldQty > stock.targetStock * 0.5 ? soldQty * 0.25 : 0;
      final dynamicTarget = (stock.targetStock + demandBoost).ceilToDouble();

      final bool belowReorder = stock.currentStock <= stock.reorderPoint + 0.01;
      final double suggestedQty = belowReorder
          ? (dynamicTarget - stock.currentStock).clamp(0, 99999).ceilToDouble()
          : 0;

      final ReorderUrgency urgency;
      if (stock.currentStock <= stock.reorderPoint * 0.35) {
        urgency = ReorderUrgency.critical;
      } else if (belowReorder) {
        urgency = ReorderUrgency.restock;
      } else {
        urgency = ReorderUrgency.healthy;
      }

      return ReorderSuggestion(
        stockItem: stock,
        recentSoldQty: soldQty,
        lastUnitCost: latestCost,
        previousUnitCost: previousCost,
        suggestedQty: suggestedQty,
        urgency: urgency,
      );
    }).toList();

    suggestions.sort((a, b) {
      final urgCmp = a.urgency.index.compareTo(b.urgency.index);
      if (urgCmp != 0) return urgCmp;
      return b.suggestedQty.compareTo(a.suggestedQty);
    });

    return suggestions;
  }

  /// Generates a persuasive WhatsApp wholesale reorder & negotiation message
  /// for [supplierName] covering [items].
  static String formatNegotiationDraft({
    required String supplierName,
    required List<ReorderSuggestion> items,
    required NegotiationStrategy strategy,
  }) {
    if (items.isEmpty) {
      return 'Hello $supplierName,\nNo reorder items selected yet.';
    }

    double quotedTotal = 0;
    double targetTotal = 0;

    final lines = StringBuffer();
    for (final s in items) {
      final qty = s.suggestedQty > 0 ? s.suggestedQty : s.stockItem.targetStock;
      final targetRate = s.targetUnitPriceFor(strategy);
      final targetLine = qty * targetRate;
      quotedTotal += qty * s.lastUnitCost;
      targetTotal += targetLine;

      final hikeNote = s.hasRecentHike
          ? ' (prev ${DmOrderParser.formatPkr(s.previousUnitCost!)} -> now ${DmOrderParser.formatPkr(s.lastUnitCost)})'
          : '';
      lines.writeln(
        '• *${s.itemName}*: ${DmOrderParser.formatQty(qty)} ${s.unit} @ target ${DmOrderParser.formatPkr(targetRate)}/${s.unit}$hikeNote',
      );
    }

    final savings = (quotedTotal - targetTotal)
        .clamp(0.0, double.infinity)
        .toDouble();

    return 'Hello $supplierName,\n'
        'We are placing our next bulk wholesale reorder from *Karobaar* (${strategy.label}):\n\n'
        '$lines\n'
        '• Last Billed Total: ${DmOrderParser.formatPkr(quotedTotal)}\n'
        '• Proposed Bulk Total: *${DmOrderParser.formatPkr(targetTotal)}* '
        '(Requested Savings: ${DmOrderParser.formatPkr(savings)})\n\n'
        'Please confirm dispatch availability at these rates so we can lock the order today.\n— Karobaar';
  }
}
