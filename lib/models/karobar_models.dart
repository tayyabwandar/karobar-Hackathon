/// Supported messaging channels for incoming customer orders.
enum OrderChannel {
  whatsapp('WhatsApp'),
  instagram('Instagram'),
  facebook('Facebook'),
  manual('Manual');

  const OrderChannel(this.label);

  final String label;
}

/// Payment settlement status for an invoice.
enum InvoiceStatus {
  paid('Paid'),
  partial('Partial'),
  unpaid('Unpaid');

  const InvoiceStatus(this.label);

  final String label;
}

/// Direction of a ledger entry.
enum LedgerEntryType {
  debit('Debit'),
  credit('Credit');

  const LedgerEntryType(this.label);

  final String label;
}

/// Single line item extracted from a DM or added manually.
class OrderItem {
  const OrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.unit = 'pcs',
  });

  final String name;
  final double quantity;
  final double unitPrice;
  final String unit;

  double get lineTotal => quantity * unitPrice;

  OrderItem copyWith({
    String? name,
    double? quantity,
    double? unitPrice,
    String? unit,
  }) {
    return OrderItem(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      unit: unit ?? this.unit,
    );
  }
}

/// Structured result produced by parsing a WhatsApp or social DM message.
class ParsedOrder {
  const ParsedOrder({
    required this.customerName,
    required this.customerPhone,
    required this.channel,
    required this.rawMessage,
    required this.items,
    this.discount = 0,
    this.deliveryFee = 0,
    this.paidAmount = 0,
    this.notes = '',
  });

  final String customerName;
  final String customerPhone;
  final OrderChannel channel;
  final String rawMessage;
  final List<OrderItem> items;
  final double discount;
  final double deliveryFee;
  final double paidAmount;
  final String notes;

  double get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  double get grandTotal {
    final total = subtotal + deliveryFee - discount;
    return total < 0 ? 0 : total;
  }

  double get balanceDue {
    final due = grandTotal - paidAmount;
    return due < 0 ? 0 : due;
  }

  ParsedOrder copyWith({
    String? customerName,
    String? customerPhone,
    OrderChannel? channel,
    String? rawMessage,
    List<OrderItem>? items,
    double? discount,
    double? deliveryFee,
    double? paidAmount,
    String? notes,
  }) {
    return ParsedOrder(
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      channel: channel ?? this.channel,
      rawMessage: rawMessage ?? this.rawMessage,
      items: items ?? this.items,
      discount: discount ?? this.discount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      paidAmount: paidAmount ?? this.paidAmount,
      notes: notes ?? this.notes,
    );
  }
}

/// Persisted invoice generated from a parsed DM order.
class InvoiceRecord {
  const InvoiceRecord({
    required this.invoiceNumber,
    required this.createdAt,
    required this.customerName,
    required this.customerPhone,
    required this.channel,
    required this.items,
    required this.rawMessage,
    this.discount = 0,
    this.deliveryFee = 0,
    this.paidAmount = 0,
    this.ledgerUpdated = true,
  });

  final String invoiceNumber;
  final DateTime createdAt;
  final String customerName;
  final String customerPhone;
  final OrderChannel channel;
  final List<OrderItem> items;
  final String rawMessage;
  final double discount;
  final double deliveryFee;
  final double paidAmount;
  final bool ledgerUpdated;

  double get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  double get grandTotal {
    final total = subtotal + deliveryFee - discount;
    return total < 0 ? 0 : total;
  }

  double get balanceDue {
    final due = grandTotal - paidAmount;
    return due < 0 ? 0 : due;
  }

  InvoiceStatus get status {
    if (balanceDue <= 0.01) return InvoiceStatus.paid;
    if (paidAmount > 0.01) return InvoiceStatus.partial;
    return InvoiceStatus.unpaid;
  }

  InvoiceRecord copyWith({
    String? customerName,
    String? customerPhone,
    OrderChannel? channel,
    List<OrderItem>? items,
    String? rawMessage,
    double? discount,
    double? deliveryFee,
    double? paidAmount,
    bool? ledgerUpdated,
  }) {
    return InvoiceRecord(
      invoiceNumber: invoiceNumber,
      createdAt: createdAt,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      channel: channel ?? this.channel,
      items: items ?? this.items,
      rawMessage: rawMessage ?? this.rawMessage,
      discount: discount ?? this.discount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      paidAmount: paidAmount ?? this.paidAmount,
      ledgerUpdated: ledgerUpdated ?? this.ledgerUpdated,
    );
  }
}

/// Individual ledger transaction tied to a customer.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.date,
    required this.type,
    required this.amount,
    required this.note,
    this.invoiceNumber,
    this.shopOrCompanyName = '',
    this.returnDate,
    this.proofImagePath,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final DateTime date;
  final LedgerEntryType type;
  final double amount;
  final String note;
  final String? invoiceNumber;
  final String shopOrCompanyName;
  final DateTime? returnDate;
  final String? proofImagePath;
}

/// Aggregated customer ledger summary.
class CustomerLedgerSummary {
  const CustomerLedgerSummary({
    required this.customerName,
    required this.customerPhone,
    required this.totalBilled,
    required this.totalPaid,
    required this.entries,
    this.shopOrCompanyName = '',
    this.nextReturnDate,
  });

  final String customerName;
  final String customerPhone;
  final double totalBilled;
  final double totalPaid;
  final List<LedgerEntry> entries;
  final String shopOrCompanyName;
  final DateTime? nextReturnDate;

  double get balanceDue {
    final due = totalBilled - totalPaid;
    return due < 0 ? 0 : due;
  }
}

/// Severity classification for a detected supplier price change.
enum PriceHikeSeverity {
  high('High Hike'),
  watch('Price Watch'),
  drop('Price Drop');

  const PriceHikeSeverity(this.label);

  final String label;
}

/// Parsed supplier bill ready for review before saving.
class ParsedSupplierBill {
  const ParsedSupplierBill({
    required this.supplierName,
    required this.rawText,
    required this.items,
  });

  final String supplierName;
  final String rawText;
  final List<OrderItem> items;

  double get totalAmount => items.fold(0, (sum, item) => sum + item.lineTotal);
}

/// Detected unit-price variance compared to historical supplier bills.
class PriceHikeAlert {
  const PriceHikeAlert({
    required this.itemName,
    required this.supplierName,
    required this.unit,
    required this.previousUnitPrice,
    required this.newUnitPrice,
    required this.quantity,
    required this.previousBillNumber,
    required this.newBillNumber,
    required this.detectedAt,
  });

  final String itemName;
  final String supplierName;
  final String unit;
  final double previousUnitPrice;
  final double newUnitPrice;
  final double quantity;
  final String previousBillNumber;
  final String newBillNumber;
  final DateTime detectedAt;

  double get deltaPerUnit => newUnitPrice - previousUnitPrice;

  double get percentChange {
    if (previousUnitPrice <= 0) return 0;
    return (deltaPerUnit / previousUnitPrice) * 100;
  }

  double get extraCostImpact => deltaPerUnit * quantity;

  bool get isHike => deltaPerUnit > 0.01;

  PriceHikeSeverity get severity {
    if (percentChange >= 10) return PriceHikeSeverity.high;
    if (deltaPerUnit > 0.01) return PriceHikeSeverity.watch;
    return PriceHikeSeverity.drop;
  }
}

/// Saved supplier bill / purchase receipt with any detected price hikes.
class SupplierBillRecord {
  const SupplierBillRecord({
    required this.billNumber,
    required this.supplierName,
    required this.billDate,
    required this.rawText,
    required this.items,
    required this.alerts,
  });

  final String billNumber;
  final String supplierName;
  final DateTime billDate;
  final String rawText;
  final List<OrderItem> items;
  final List<PriceHikeAlert> alerts;

  double get totalAmount => items.fold(0, (sum, item) => sum + item.lineTotal);

  int get hikeCount => alerts.where((a) => a.isHike).length;

  double get totalExtraCost => alerts
      .where((a) => a.isHike)
      .fold(0, (sum, alert) => sum + alert.extraCostImpact);
}

/// Customer credit (Udhaar) risk classification.
enum CreditRiskLevel {
  high('High Risk'),
  medium('Watchlist'),
  low('Low Risk');

  const CreditRiskLevel(this.label);

  final String label;
}

/// Tone used when generating WhatsApp payment reminders.
enum ReminderTone {
  gentle('Gentle Nudge'),
  firm('Firm Follow-Up'),
  urgent('Final Notice');

  const ReminderTone(this.label);

  final String label;
}

/// Computed credit risk profile and auto-reminder state for a customer.
class CustomerCreditProfile {
  const CustomerCreditProfile({
    required this.summary,
    required this.creditLimit,
    required this.oldestUnpaidDays,
    required this.unpaidInvoiceCount,
    required this.riskScore,
    required this.riskLevel,
    required this.riskReasons,
    required this.recommendedTone,
    required this.autoRemindEnabled,
    this.lastRemindedAt,
  });

  final CustomerLedgerSummary summary;
  final double creditLimit;
  final int oldestUnpaidDays;
  final int unpaidInvoiceCount;
  final int riskScore;
  final CreditRiskLevel riskLevel;
  final List<String> riskReasons;
  final ReminderTone recommendedTone;
  final bool autoRemindEnabled;
  final DateTime? lastRemindedAt;

  String get customerName => summary.customerName;
  String get customerPhone => summary.customerPhone;
  double get balanceDue => summary.balanceDue;

  double get utilizationRatio {
    if (creditLimit <= 0) return balanceDue > 0 ? 1.0 : 0.0;
    return (balanceDue / creditLimit).clamp(0.0, 1.5);
  }
}

/// Log record created whenever an auto or manual reminder is triggered.
class AutoReminderLog {
  const AutoReminderLog({
    required this.id,
    required this.customerName,
    required this.amountDue,
    required this.tone,
    required this.sentAt,
    required this.message,
  });

  final String id;
  final String customerName;
  final double amountDue;
  final ReminderTone tone;
  final DateTime sentAt;
  final String message;
}

/// Stock urgency tier for wholesale replenishment.
enum ReorderUrgency {
  critical('Critical'),
  restock('Reorder'),
  healthy('Healthy');

  const ReorderUrgency(this.label);

  final String label;
}

/// Pricing target strategy when drafting a supplier negotiation message.
enum NegotiationStrategy {
  matchPrevious('Match Prev Rate'),
  bulkFive('5% Bulk Off'),
  wholesaleTen('10% Wholesale');

  const NegotiationStrategy(this.label);

  final String label;
}

/// Tracked wholesale SKU inventory baseline.
class WholesaleStockItem {
  const WholesaleStockItem({
    required this.name,
    required this.unit,
    required this.currentStock,
    required this.reorderPoint,
    required this.targetStock,
    required this.preferredSupplier,
    required this.defaultUnitCost,
  });

  final String name;
  final String unit;
  final double currentStock;
  final double reorderPoint;
  final double targetStock;
  final String preferredSupplier;
  final double defaultUnitCost;

  WholesaleStockItem copyWith({
    double? currentStock,
    double? reorderPoint,
    double? targetStock,
    String? preferredSupplier,
    double? defaultUnitCost,
  }) {
    return WholesaleStockItem(
      name: name,
      unit: unit,
      currentStock: currentStock ?? this.currentStock,
      reorderPoint: reorderPoint ?? this.reorderPoint,
      targetStock: targetStock ?? this.targetStock,
      preferredSupplier: preferredSupplier ?? this.preferredSupplier,
      defaultUnitCost: defaultUnitCost ?? this.defaultUnitCost,
    );
  }
}

/// Computed wholesale reorder recommendation with negotiation targets.
class ReorderSuggestion {
  const ReorderSuggestion({
    required this.stockItem,
    required this.recentSoldQty,
    required this.lastUnitCost,
    required this.previousUnitCost,
    required this.suggestedQty,
    required this.urgency,
  });

  final WholesaleStockItem stockItem;
  final double recentSoldQty;
  final double lastUnitCost;
  final double? previousUnitCost;
  final double suggestedQty;
  final ReorderUrgency urgency;

  String get itemName => stockItem.name;
  String get unit => stockItem.unit;
  String get supplierName => stockItem.preferredSupplier;
  bool get needsReorder => suggestedQty > 0.01;
  bool get hasRecentHike =>
      previousUnitCost != null && lastUnitCost > previousUnitCost! + 0.01;

  double get estimatedOrderCost => suggestedQty * lastUnitCost;

  double targetUnitPriceFor(NegotiationStrategy strategy) {
    final prev = previousUnitCost;
    return switch (strategy) {
      NegotiationStrategy.matchPrevious =>
        (prev != null && prev < lastUnitCost) ? prev : lastUnitCost * 0.97,
      NegotiationStrategy.bulkFive => lastUnitCost * 0.95,
      NegotiationStrategy.wholesaleTen => lastUnitCost * 0.90,
    };
  }

  double savingsFor(NegotiationStrategy strategy) {
    final target = targetUnitPriceFor(strategy);
    final diff = lastUnitCost - target;
    return diff > 0 ? diff * suggestedQty : 0;
  }
}

/// Role of a participant in the Karobaar AI business chatbot conversation.
enum ChatRole { user, assistant }

/// Single message bubble in the Karobaar AI business chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.isError = false,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime timestamp;
  final bool isError;
}
