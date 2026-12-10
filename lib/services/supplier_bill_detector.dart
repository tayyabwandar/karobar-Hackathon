import '../models/karobar_models.dart';
import 'dm_order_parser.dart';

/// Quick demo supplier bill template for testing price-hike detection.
class SupplierSampleBill {
  const SupplierSampleBill({required this.title, required this.rawText});

  final String title;
  final String rawText;
}

/// Parses supplier receipts/bills and detects unit-price hikes against
/// previously recorded supplier bills.
class SupplierBillDetector {
  const SupplierBillDetector._();

  static const List<SupplierSampleBill> sampleBills = [
    SupplierSampleBill(
      title: 'Wholesale Hike Bill (3 Hikes)',
      rawText: '''Supplier: Lahore Wholesale Traders
Bill # LWT-904
50 kg Basmati Rice @ 375
24 bottle Cooking Oil @ 535
40 kg Sugar @ 148
10 bag Flour @ 1480''',
    ),
    SupplierSampleBill(
      title: 'Electronics Supplier Bill',
      rawText: '''Vendor: Metro Electricals
30 pcs LED Bulb 12W @ 265
10 pcs Extension Board @ 540''',
    ),
  ];

  /// Normalizes item names so minor casing/whitespace differences match across bills.
  static String normalizeItemKey(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parses raw receipt/bill text into a [ParsedSupplierBill].
  static ParsedSupplierBill parse(String rawText) {
    final normalized = DmOrderParser.normalizeDigits(rawText).trim();
    final lines = normalized
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    String supplierName = '';
    final items = <OrderItem>[];

    for (final rawLine in lines) {
      final line = rawLine
          .replaceFirst(RegExp(r'^(?:[-•*]+|\d+[.)]+)\s*'), '')
          .trim();
      if (line.isEmpty) continue;

      final supplierMatch = RegExp(
        r'^(?:supplier|vendor|distributor|company|from|shop|مرسل|سپلائر)\s*[:：-]\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(line);
      if (supplierMatch != null) {
        supplierName = supplierMatch.group(1)!.trim();
        continue;
      }

      // Skip bill/receipt reference or date metadata lines.
      if (RegExp(
        r'^(?:bill|receipt|invoice|inv|date|ref|total|subtotal)\b',
        caseSensitive: false,
      ).hasMatch(line)) {
        continue;
      }

      final segments = line.contains(',') && !RegExp(r'\d,\d{3}').hasMatch(line)
          ? line.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty)
          : [line];

      bool parsedAny = false;
      for (final segment in segments) {
        final item = DmOrderParser.parseItemSegment(segment);
        if (item != null) {
          items.add(item);
          parsedAny = true;
        }
      }
      if (parsedAny) continue;

      if (supplierName.isEmpty && !RegExp(r'\d{2,}').hasMatch(line)) {
        supplierName = line;
      }
    }

    return ParsedSupplierBill(
      supplierName: supplierName.isEmpty ? 'General Supplier' : supplierName,
      rawText: rawText,
      items: items,
    );
  }

  /// Finds the most recent recorded unit price and bill number for [itemName].
  static ({double unitPrice, String billNumber, String supplierName})?
  findLatestBaseline(String itemName, List<SupplierBillRecord> history) {
    final targetKey = normalizeItemKey(itemName);
    if (targetKey.isEmpty) return null;

    // History is newest-first.
    for (final bill in history) {
      for (final item in bill.items) {
        if (normalizeItemKey(item.name) == targetKey) {
          return (
            unitPrice: item.unitPrice,
            billNumber: bill.billNumber,
            supplierName: bill.supplierName,
          );
        }
      }
    }
    return null;
  }

  /// Compares each item in [bill] against [history] and returns all price
  /// changes (both hikes and drops).
  static List<PriceHikeAlert> detectPriceChanges({
    required ParsedSupplierBill bill,
    required List<SupplierBillRecord> history,
    required String newBillNumber,
    required DateTime detectedAt,
  }) {
    final alerts = <PriceHikeAlert>[];

    for (final item in bill.items) {
      final baseline = findLatestBaseline(item.name, history);
      if (baseline == null || baseline.unitPrice <= 0) continue;

      final diff = item.unitPrice - baseline.unitPrice;
      if (diff.abs() < 0.01) continue;

      alerts.add(
        PriceHikeAlert(
          itemName: item.name,
          supplierName: bill.supplierName,
          unit: item.unit,
          previousUnitPrice: baseline.unitPrice,
          newUnitPrice: item.unitPrice,
          quantity: item.quantity,
          previousBillNumber: baseline.billNumber,
          newBillNumber: newBillNumber,
          detectedAt: detectedAt,
        ),
      );
    }

    return alerts;
  }

  /// Formats a polite WhatsApp supplier inquiry message for a detected price hike.
  static String formatDisputeMessage(PriceHikeAlert alert) {
    final pct = alert.percentChange.toStringAsFixed(1);
    return 'Hello ${alert.supplierName},\n'
        'We noticed a price increase on *${alert.itemName}* in bill ${alert.newBillNumber}:\n'
        '• Previous Rate (${alert.previousBillNumber}): ${DmOrderParser.formatPkr(alert.previousUnitPrice)}/${alert.unit}\n'
        '• Billed Rate Now: ${DmOrderParser.formatPkr(alert.newUnitPrice)}/${alert.unit} (+$pct%)\n'
        '• Extra Cost on ${DmOrderParser.formatQty(alert.quantity)} ${alert.unit}: ${DmOrderParser.formatPkr(alert.extraCostImpact)}\n'
        'Please confirm if the rate can be revised to the previous agreed price. Thank you!\n— Karobaar';
  }
}
