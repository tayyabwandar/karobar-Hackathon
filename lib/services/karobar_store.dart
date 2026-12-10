import 'package:material_ui/material_ui.dart';

import '../models/karobar_models.dart';
import 'credit_risk_engine.dart';
import 'reorder_negotiation_engine.dart';
import 'supplier_bill_detector.dart';

/// Central reactive store managing generated invoices and automated ledger
/// entries for the Karobaar app.
class KarobarStore extends ChangeNotifier {
  KarobarStore() {
    _seedInitialData();
  }

  final List<InvoiceRecord> _invoices = [];
  final List<LedgerEntry> _ledgerEntries = [];
  final List<SupplierBillRecord> _supplierBills = [];
  final List<WholesaleStockItem> _stockItems = [];
  final Map<String, double> _creditLimits = {};
  final Map<String, bool> _autoRemindEnabled = {};
  final Map<String, DateTime> _lastRemindedAt = {};
  final List<AutoReminderLog> _reminderLogs = [];

  List<CustomerLedgerSummary>? _cachedLedgers;
  List<PriceHikeAlert>? _cachedHikeAlerts;
  List<CustomerCreditProfile>? _cachedCreditProfiles;
  List<ReorderSuggestion>? _cachedReorderSuggestions;
  int _nextInvoiceSeq = 1001;
  int _nextLedgerSeq = 1;
  int _nextSupplierBillSeq = 2003;
  int _nextReminderSeq = 1;

  List<InvoiceRecord> get invoices => List.unmodifiable(_invoices);

  List<LedgerEntry> get ledgerEntries => List.unmodifiable(_ledgerEntries);

  List<SupplierBillRecord> get supplierBills =>
      List.unmodifiable(_supplierBills);

  /// All detected supplier price hikes, newest first.
  List<PriceHikeAlert> get supplierHikeAlerts {
    if (_cachedHikeAlerts != null) return _cachedHikeAlerts!;
    final alerts = _supplierBills
        .expand((bill) => bill.alerts)
        .where((alert) => alert.isHike)
        .toList();
    _cachedHikeAlerts = List.unmodifiable(alerts);
    return _cachedHikeAlerts!;
  }

  double get totalHikeExtraCost => supplierHikeAlerts.fold(
    0,
    (sum, alert) => sum + alert.extraCostImpact,
  );

  int get trackedSupplierSkuCount {
    final keys = <String>{};
    for (final bill in _supplierBills) {
      for (final item in bill.items) {
        final key = SupplierBillDetector.normalizeItemKey(item.name);
        if (key.isNotEmpty) keys.add(key);
      }
    }
    return keys.length;
  }

  /// Previews price changes for [draft] against recorded supplier history.
  List<PriceHikeAlert> previewSupplierBillAlerts(ParsedSupplierBill draft) {
    return SupplierBillDetector.detectPriceChanges(
      bill: draft,
      history: _supplierBills,
      newBillNumber: 'SUP-$_nextSupplierBillSeq',
      detectedAt: DateTime.now(),
    );
  }

  /// Saves [draft] as a [SupplierBillRecord] and flags any detected price hikes.
  SupplierBillRecord recordSupplierBill(ParsedSupplierBill draft) {
    final billNumber = 'SUP-${_nextSupplierBillSeq++}';
    final now = DateTime.now();
    final alerts = SupplierBillDetector.detectPriceChanges(
      bill: draft,
      history: _supplierBills,
      newBillNumber: billNumber,
      detectedAt: now,
    );

    final record = SupplierBillRecord(
      billNumber: billNumber,
      supplierName: draft.supplierName.trim().isEmpty
          ? 'General Supplier'
          : draft.supplierName.trim(),
      billDate: now,
      rawText: draft.rawText,
      items: List.unmodifiable(draft.items),
      alerts: List.unmodifiable(alerts),
    );

    _supplierBills.insert(0, record);
    _cachedHikeAlerts = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return record;
  }

  /// Deletes a recorded supplier bill and recalculates price-hike & reorder state.
  bool deleteSupplierBill(String billNumber) {
    final before = _supplierBills.length;
    _supplierBills.removeWhere((b) => b.billNumber == billNumber);
    if (_supplierBills.length == before) return false;
    _cachedHikeAlerts = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  /// Adds a new wholesale SKU or updates an existing one (optionally renamed).
  void addOrUpdateStockItem(WholesaleStockItem item, {String? previousName}) {
    final lookupKey = SupplierBillDetector.normalizeItemKey(
      previousName ?? item.name,
    );
    final idx = _stockItems.indexWhere(
      (s) => SupplierBillDetector.normalizeItemKey(s.name) == lookupKey,
    );
    if (idx == -1) {
      _stockItems.add(item);
    } else {
      _stockItems[idx] = item;
    }
    _cachedReorderSuggestions = null;
    notifyListeners();
  }

  /// Removes a tracked wholesale SKU from the reorder catalog.
  bool deleteStockItem(String itemName) {
    final key = SupplierBillDetector.normalizeItemKey(itemName);
    final before = _stockItems.length;
    _stockItems.removeWhere(
      (s) => SupplierBillDetector.normalizeItemKey(s.name) == key,
    );
    if (_stockItems.length == before) return false;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  /// Prioritized wholesale reorder suggestions combining stock, sales & hikes.
  List<ReorderSuggestion> get reorderSuggestions {
    if (_cachedReorderSuggestions != null) return _cachedReorderSuggestions!;
    final list = ReorderNegotiationEngine.buildSuggestions(
      stockItems: _stockItems,
      invoices: _invoices,
      supplierBills: _supplierBills,
    );
    _cachedReorderSuggestions = List.unmodifiable(list);
    return _cachedReorderSuggestions!;
  }

  List<ReorderSuggestion> get itemsNeedingReorder =>
      reorderSuggestions.where((s) => s.needsReorder).toList();

  /// Updates current stock quantity for a tracked SKU.
  void updateStockLevel(String itemName, double newStock) {
    final key = SupplierBillDetector.normalizeItemKey(itemName);
    final idx = _stockItems.indexWhere(
      (s) => SupplierBillDetector.normalizeItemKey(s.name) == key,
    );
    if (idx == -1) return;
    _stockItems[idx] = _stockItems[idx].copyWith(
      currentStock: newStock.clamp(0.0, 99999.0),
    );
    _cachedReorderSuggestions = null;
    notifyListeners();
  }

  /// Marks wholesale reorder items as placed/restocked at negotiated rates.
  void placeWholesaleReorder({
    required String supplierName,
    required List<ReorderSuggestion> items,
    required NegotiationStrategy strategy,
  }) {
    if (items.isEmpty) return;

    final billedItems = <OrderItem>[];
    for (final suggestion in items) {
      final qty = suggestion.suggestedQty > 0
          ? suggestion.suggestedQty
          : suggestion.stockItem.targetStock;
      final negotiatedRate = suggestion.targetUnitPriceFor(strategy);
      billedItems.add(
        OrderItem(
          name: suggestion.itemName,
          quantity: qty,
          unit: suggestion.unit,
          unitPrice: negotiatedRate,
        ),
      );

      final key = SupplierBillDetector.normalizeItemKey(suggestion.itemName);
      final idx = _stockItems.indexWhere(
        (s) => SupplierBillDetector.normalizeItemKey(s.name) == key,
      );
      if (idx != -1) {
        final cur = _stockItems[idx];
        _stockItems[idx] = cur.copyWith(
          currentStock: cur.currentStock + qty,
          defaultUnitCost: negotiatedRate,
        );
      }
    }

    final billNumber = 'SUP-${_nextSupplierBillSeq++}';
    _supplierBills.insert(
      0,
      SupplierBillRecord(
        billNumber: billNumber,
        supplierName: supplierName,
        billDate: DateTime.now(),
        rawText: 'Negotiated reorder (${strategy.label})',
        items: List.unmodifiable(billedItems),
        alerts: const [],
      ),
    );
    _cachedHikeAlerts = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
  }

  double get totalSales =>
      _invoices.fold(0, (sum, inv) => sum + inv.grandTotal);

  double get totalCollected =>
      _invoices.fold(0, (sum, inv) => sum + inv.paidAmount);

  double get totalReceivable =>
      _invoices.fold(0, (sum, inv) => sum + inv.balanceDue);

  List<InvoiceRecord> get unpostedLedgerInvoices =>
      _invoices.where((inv) => !inv.ledgerUpdated).toList();

  int get unpostedLedgerCount =>
      _invoices.where((inv) => !inv.ledgerUpdated).length;

  /// Generates an [InvoiceRecord] from [parsedOrder]. When [updateLedger] is
  /// true, automatically posts corresponding debit and credit ledger entries.
  InvoiceRecord createInvoiceFromParsedOrder(
    ParsedOrder parsedOrder, {
    bool updateLedger = true,
  }) {
    final invoiceNumber = 'KBR-${_nextInvoiceSeq++}';
    final now = DateTime.now();

    final invoice = InvoiceRecord(
      invoiceNumber: invoiceNumber,
      createdAt: now,
      customerName: parsedOrder.customerName.trim().isEmpty
          ? 'Walk-in Customer'
          : parsedOrder.customerName.trim(),
      customerPhone: parsedOrder.customerPhone.trim(),
      channel: parsedOrder.channel,
      items: List.unmodifiable(parsedOrder.items),
      rawMessage: parsedOrder.rawMessage,
      discount: parsedOrder.discount,
      deliveryFee: parsedOrder.deliveryFee,
      paidAmount: parsedOrder.paidAmount.clamp(0, parsedOrder.grandTotal),
      ledgerUpdated: updateLedger,
    );

    _invoices.insert(0, invoice);

    if (updateLedger) {
      _appendLedgerEntriesForInvoice(invoice);
    }

    // Deduct sold quantities from tracked wholesale stock if present.
    for (final sold in invoice.items) {
      _applyStockDelta(sold.name, -sold.quantity);
    }

    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return invoice;
  }

  /// Updates an existing invoice, synchronizes any linked ledger entries, and
  /// adjusts tracked stock quantities for changed items.
  bool updateInvoice(InvoiceRecord updated) {
    final idx = _invoices.indexWhere(
      (i) => i.invoiceNumber == updated.invoiceNumber,
    );
    if (idx == -1) return false;

    final previous = _invoices[idx];
    final safeName = updated.customerName.trim().isEmpty
        ? 'Walk-in Customer'
        : updated.customerName.trim();
    final normalizedPaid = updated.paidAmount
        .clamp(0.0, updated.grandTotal)
        .toDouble();
    final next = updated.copyWith(
      customerName: safeName,
      customerPhone: updated.customerPhone.trim(),
      items: List.unmodifiable(updated.items),
      discount: updated.discount < 0 ? 0 : updated.discount,
      deliveryFee: updated.deliveryFee < 0 ? 0 : updated.deliveryFee,
      paidAmount: normalizedPaid,
    );

    _invoices[idx] = next;
    _adjustStockForItemDiff(previous.items, next.items);

    _ledgerEntries.removeWhere(
      (entry) => entry.invoiceNumber == next.invoiceNumber,
    );
    if (next.ledgerUpdated) {
      _appendLedgerEntriesForInvoice(next, entryDate: next.createdAt);
    }

    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  /// Deletes an invoice by [invoiceNumber], removes its linked ledger entries,
  /// and restores sold quantities back to tracked stock.
  bool deleteInvoice(String invoiceNumber) {
    final idx = _invoices.indexWhere((i) => i.invoiceNumber == invoiceNumber);
    if (idx == -1) return false;

    final removed = _invoices.removeAt(idx);
    _ledgerEntries.removeWhere(
      (entry) => entry.invoiceNumber == invoiceNumber,
    );
    for (final item in removed.items) {
      _applyStockDelta(item.name, item.quantity);
    }

    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  void _applyStockDelta(String itemName, double delta) {
    if (delta == 0) return;
    final key = SupplierBillDetector.normalizeItemKey(itemName);
    final idx = _stockItems.indexWhere(
      (s) => SupplierBillDetector.normalizeItemKey(s.name) == key,
    );
    if (idx == -1) return;
    final cur = _stockItems[idx];
    final nextQty = (cur.currentStock + delta).clamp(0.0, 99999.0);
    _stockItems[idx] = cur.copyWith(currentStock: nextQty);
  }

  void _adjustStockForItemDiff(
    List<OrderItem> oldItems,
    List<OrderItem> newItems,
  ) {
    final oldQtyByKey = <String, double>{};
    final nameByKey = <String, String>{};
    for (final item in oldItems) {
      final key = SupplierBillDetector.normalizeItemKey(item.name);
      oldQtyByKey[key] = (oldQtyByKey[key] ?? 0) + item.quantity;
      nameByKey.putIfAbsent(key, () => item.name);
    }

    final newQtyByKey = <String, double>{};
    for (final item in newItems) {
      final key = SupplierBillDetector.normalizeItemKey(item.name);
      newQtyByKey[key] = (newQtyByKey[key] ?? 0) + item.quantity;
      nameByKey.putIfAbsent(key, () => item.name);
    }

    final allKeys = {...oldQtyByKey.keys, ...newQtyByKey.keys};
    for (final key in allKeys) {
      final delta = (oldQtyByKey[key] ?? 0) - (newQtyByKey[key] ?? 0);
      final name = nameByKey[key];
      if (name != null) {
        _applyStockDelta(name, delta);
      }
    }
  }

  /// Posts ledger entries for an existing invoice that was generated without
  /// updating the ledger.
  bool syncInvoiceToLedger(String invoiceNumber) {
    final idx = _invoices.indexWhere((i) => i.invoiceNumber == invoiceNumber);
    if (idx == -1) return false;
    final inv = _invoices[idx];
    if (inv.ledgerUpdated) return false;

    _appendLedgerEntriesForInvoice(inv);
    _invoices[idx] = inv.copyWith(ledgerUpdated: true);
    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    notifyListeners();
    return true;
  }

  /// Posts all unposted invoices to the customer ledger and returns the count.
  int syncAllPendingToLedger() {
    int count = 0;
    for (int i = 0; i < _invoices.length; i++) {
      final inv = _invoices[i];
      if (inv.ledgerUpdated) continue;
      _appendLedgerEntriesForInvoice(inv);
      _invoices[i] = inv.copyWith(ledgerUpdated: true);
      count++;
    }
    if (count > 0) {
      _cachedLedgers = null;
      _cachedCreditProfiles = null;
      notifyListeners();
    }
    return count;
  }

  void _appendLedgerEntriesForInvoice(
    InvoiceRecord invoice, {
    DateTime? entryDate,
  }) {
    final timestamp = entryDate ?? DateTime.now();
    _ledgerEntries.insert(
      0,
      LedgerEntry(
        id: 'LED-${_nextLedgerSeq++}',
        customerName: invoice.customerName,
        customerPhone: invoice.customerPhone,
        invoiceNumber: invoice.invoiceNumber,
        date: timestamp,
        type: LedgerEntryType.debit,
        amount: invoice.grandTotal,
        note:
            '${invoice.channel.label} Order Invoice (${invoice.items.length} items)',
      ),
    );

    if (invoice.paidAmount > 0) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'LED-${_nextLedgerSeq++}',
          customerName: invoice.customerName,
          customerPhone: invoice.customerPhone,
          invoiceNumber: invoice.invoiceNumber,
          date: timestamp,
          type: LedgerEntryType.credit,
          amount: invoice.paidAmount,
          note: 'Payment received with ${invoice.invoiceNumber}',
        ),
      );
    }
  }

  /// Adds a manual lending / Udhaar entry directly into the customer ledger.
  LedgerEntry addManualLedgerEntry({
    required String customerName,
    required double amount,
    required DateTime lendingDate,
    DateTime? returnDate,
    String shopOrCompanyName = '',
    String customerPhone = '',
    String? proofImagePath,
    String note = 'Manual Udhaar / Lending Entry',
  }) {
    final trimmedName = customerName.trim();
    final entry = LedgerEntry(
      id: 'LED-${_nextLedgerSeq++}',
      customerName: trimmedName,
      customerPhone: customerPhone.trim(),
      shopOrCompanyName: shopOrCompanyName.trim(),
      date: lendingDate,
      returnDate: returnDate,
      proofImagePath: proofImagePath,
      type: LedgerEntryType.debit,
      amount: amount,
      note: note.trim().isEmpty ? 'Manual Udhaar / Lending Entry' : note.trim(),
    );

    _ledgerEntries.insert(0, entry);
    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    notifyListeners();
    return entry;
  }

  /// Updates an existing invoice's editable fields and synchronizes its ledger entries.
  bool updateInvoice(InvoiceRecord updated) {
    final idx = _invoices.indexWhere(
      (inv) => inv.invoiceNumber == updated.invoiceNumber,
    );
    if (idx == -1) return false;

    final clampedPaid = updated.paidAmount.clamp(0.0, updated.grandTotal);
    final normalized = updated.copyWith(paidAmount: clampedPaid);
    _invoices[idx] = normalized;

    // Replace ledger entries tied to this invoice so totals stay consistent.
    _ledgerEntries.removeWhere(
      (e) => e.invoiceNumber == normalized.invoiceNumber,
    );
    _ledgerEntries.insert(
      0,
      LedgerEntry(
        id: 'LED-${_nextLedgerSeq++}',
        customerName: normalized.customerName,
        customerPhone: normalized.customerPhone,
        invoiceNumber: normalized.invoiceNumber,
        date: normalized.createdAt,
        type: LedgerEntryType.debit,
        amount: normalized.grandTotal,
        note:
            '${normalized.channel.label} Order Invoice (${normalized.items.length} items)',
      ),
    );
    if (normalized.paidAmount > 0) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'LED-${_nextLedgerSeq++}',
          customerName: normalized.customerName,
          customerPhone: normalized.customerPhone,
          invoiceNumber: normalized.invoiceNumber,
          date: DateTime.now(),
          type: LedgerEntryType.credit,
          amount: normalized.paidAmount,
          note: 'Payment recorded for ${normalized.invoiceNumber}',
        ),
      );
    }

    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  /// Deletes an invoice and its associated ledger entries.
  bool deleteInvoice(String invoiceNumber) {
    final before = _invoices.length;
    _invoices.removeWhere((inv) => inv.invoiceNumber == invoiceNumber);
    if (_invoices.length == before) return false;

    _ledgerEntries.removeWhere((e) => e.invoiceNumber == invoiceNumber);
    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    _cachedReorderSuggestions = null;
    notifyListeners();
    return true;
  }

  /// Records a payment against a customer's ledger and settles matching
  /// unpaid invoices.
  void recordPayment({
    required String customerName,
    required double amount,
    String customerPhone = '',
    String? invoiceNumber,
    String note = 'Cash / Online Payment',
  }) {
    if (amount <= 0) return;

    var remaining = amount;
    for (int i = 0; i < _invoices.length && remaining > 0.01; i++) {
      final inv = _invoices[i];
      final matchesCustomer = inv.customerName == customerName;
      final matchesInvoice =
          invoiceNumber == null || inv.invoiceNumber == invoiceNumber;
      if (!matchesCustomer || !matchesInvoice || inv.balanceDue <= 0.01) {
        continue;
      }

      final applied = remaining > inv.balanceDue ? inv.balanceDue : remaining;
      _invoices[i] = inv.copyWith(paidAmount: inv.paidAmount + applied);
      remaining -= applied;
    }

    _ledgerEntries.insert(
      0,
      LedgerEntry(
        id: 'LED-${_nextLedgerSeq++}',
        customerName: customerName,
        customerPhone: customerPhone,
        invoiceNumber: invoiceNumber,
        date: DateTime.now(),
        type: LedgerEntryType.credit,
        amount: amount,
        note: note,
      ),
    );

    _cachedLedgers = null;
    _cachedCreditProfiles = null;
    notifyListeners();
  }

  List<AutoReminderLog> get reminderLogs => List.unmodifiable(_reminderLogs);

  /// Evaluated customer credit risk profiles sorted by risk score descending.
  List<CustomerCreditProfile> get creditProfiles {
    if (_cachedCreditProfiles != null) return _cachedCreditProfiles!;
    final now = DateTime.now();
    final profiles = customerLedgers.map((summary) {
      final customerInvoices = _invoices
          .where((inv) => inv.customerName == summary.customerName)
          .toList();
      final limit =
          _creditLimits[summary.customerName] ??
          CreditRiskEngine.defaultCreditLimit;
      final autoRemind = _autoRemindEnabled[summary.customerName] ?? true;
      final lastReminded = _lastRemindedAt[summary.customerName];
      return CreditRiskEngine.evaluateCustomer(
        summary: summary,
        customerInvoices: customerInvoices,
        creditLimit: limit,
        autoRemindEnabled: autoRemind,
        lastRemindedAt: lastReminded,
        now: now,
      );
    }).toList();

    profiles.sort((a, b) {
      final riskCmp = b.riskScore.compareTo(a.riskScore);
      if (riskCmp != 0) return riskCmp;
      return b.balanceDue.compareTo(a.balanceDue);
    });
    _cachedCreditProfiles = List.unmodifiable(profiles);
    return _cachedCreditProfiles!;
  }

  int get highRiskCustomerCount =>
      creditProfiles.where((p) => p.riskLevel == CreditRiskLevel.high).length;

  int get watchlistCustomerCount =>
      creditProfiles.where((p) => p.riskLevel == CreditRiskLevel.medium).length;

  List<CustomerCreditProfile> get dueAutoReminders => creditProfiles
      .where((p) => CreditRiskEngine.isDueForAutoReminder(p))
      .toList();

  void setCustomerCreditLimit(String customerName, double limit) {
    if (limit <= 0) return;
    _creditLimits[customerName] = limit;
    _cachedCreditProfiles = null;
    notifyListeners();
  }

  void toggleAutoRemind(String customerName, bool enabled) {
    _autoRemindEnabled[customerName] = enabled;
    _cachedCreditProfiles = null;
    notifyListeners();
  }

  /// Sends/logs a tailored reminder for one customer and returns the message.
  String sendCustomerReminder(
    String customerName, {
    ReminderTone? tone,
  }) {
    final profile = creditProfiles.firstWhere(
      (p) => p.customerName == customerName,
    );
    final chosenTone = tone ?? profile.recommendedTone;
    final message = CreditRiskEngine.buildReminderMessage(
      profile,
      tone: chosenTone,
    );
    final now = DateTime.now();
    _lastRemindedAt[customerName] = now;
    _reminderLogs.insert(
      0,
      AutoReminderLog(
        id: 'REM-${_nextReminderSeq++}',
        customerName: customerName,
        amountDue: profile.balanceDue,
        tone: chosenTone,
        sentAt: now,
        message: message,
      ),
    );
    _cachedCreditProfiles = null;
    notifyListeners();
    return message;
  }

  /// Runs the Auto-Reminder Engine across all eligible overdue customers.
  List<AutoReminderLog> triggerAutoReminderSweep() {
    final now = DateTime.now();
    final due = dueAutoReminders;
    final batch = <AutoReminderLog>[];

    for (final profile in due) {
      final msg = CreditRiskEngine.buildReminderMessage(profile);
      final log = AutoReminderLog(
        id: 'REM-${_nextReminderSeq++}',
        customerName: profile.customerName,
        amountDue: profile.balanceDue,
        tone: profile.recommendedTone,
        sentAt: now,
        message: msg,
      );
      _lastRemindedAt[profile.customerName] = now;
      _reminderLogs.insert(0, log);
      batch.add(log);
    }

    if (batch.isNotEmpty) {
      _cachedCreditProfiles = null;
      notifyListeners();
    }
    return batch;
  }

  /// Aggregates chronological ledger entries grouped by customer name.
  List<CustomerLedgerSummary> get customerLedgers {
    if (_cachedLedgers != null) return _cachedLedgers!;

    final grouped = <String, List<LedgerEntry>>{};
    for (final entry in _ledgerEntries) {
      grouped.putIfAbsent(entry.customerName, () => []).add(entry);
    }

    final summaries = grouped.entries.map((group) {
      double billed = 0;
      double paid = 0;
      String phone = '';
      String shopName = '';
      DateTime? nextReturnDate;
      for (final entry in group.value) {
        if (phone.isEmpty && entry.customerPhone.isNotEmpty) {
          phone = entry.customerPhone;
        }
        if (shopName.isEmpty && entry.shopOrCompanyName.isNotEmpty) {
          shopName = entry.shopOrCompanyName;
        }
        if (entry.type == LedgerEntryType.debit) {
          billed += entry.amount;
          final rDate = entry.returnDate;
          if (rDate != null &&
              (nextReturnDate == null || rDate.isBefore(nextReturnDate))) {
            nextReturnDate = rDate;
          }
        } else {
          paid += entry.amount;
        }
      }
      return CustomerLedgerSummary(
        customerName: group.key,
        customerPhone: phone,
        shopOrCompanyName: shopName,
        nextReturnDate: nextReturnDate,
        totalBilled: billed,
        totalPaid: paid,
        entries: List.unmodifiable(group.value),
      );
    }).toList();

    summaries.sort((a, b) => b.balanceDue.compareTo(a.balanceDue));
    _cachedLedgers = List.unmodifiable(summaries);
    return _cachedLedgers!;
  }

  void _seedInitialData() {
    final now = DateTime.now();

    final sup1 = SupplierBillRecord(
      billNumber: 'SUP-2001',
      supplierName: 'Lahore Wholesale Traders',
      billDate: now.subtract(const Duration(days: 6)),
      rawText: 'Baseline wholesale grocery bill',
      items: const [
        OrderItem(
          name: 'Basmati Rice',
          quantity: 50,
          unit: 'kg',
          unitPrice: 320,
        ),
        OrderItem(
          name: 'Cooking Oil',
          quantity: 24,
          unit: 'bottle',
          unitPrice: 480,
        ),
        OrderItem(name: 'Sugar', quantity: 40, unit: 'kg', unitPrice: 140),
        OrderItem(name: 'Flour', quantity: 10, unit: 'bag', unitPrice: 1500),
      ],
      alerts: const [],
    );

    final sup2 = SupplierBillRecord(
      billNumber: 'SUP-2002',
      supplierName: 'Al-Madina Distributors',
      billDate: now.subtract(const Duration(days: 3)),
      rawText: 'Baseline electrical & grocery bill',
      items: const [
        OrderItem(
          name: 'LED Bulb 12W',
          quantity: 30,
          unit: 'pcs',
          unitPrice: 220,
        ),
      ],
      alerts: const [],
    );

    _supplierBills.addAll([sup2, sup1]);

    _stockItems.addAll(const [
      WholesaleStockItem(
        name: 'Basmati Rice',
        unit: 'kg',
        currentStock: 8,
        reorderPoint: 25,
        targetStock: 60,
        preferredSupplier: 'Lahore Wholesale Traders',
        defaultUnitCost: 320,
      ),
      WholesaleStockItem(
        name: 'Cooking Oil',
        unit: 'bottle',
        currentStock: 4,
        reorderPoint: 12,
        targetStock: 30,
        preferredSupplier: 'Lahore Wholesale Traders',
        defaultUnitCost: 480,
      ),
      WholesaleStockItem(
        name: 'Sugar',
        unit: 'kg',
        currentStock: 14,
        reorderPoint: 20,
        targetStock: 50,
        preferredSupplier: 'Lahore Wholesale Traders',
        defaultUnitCost: 140,
      ),
      WholesaleStockItem(
        name: 'Flour',
        unit: 'bag',
        currentStock: 9,
        reorderPoint: 8,
        targetStock: 20,
        preferredSupplier: 'Lahore Wholesale Traders',
        defaultUnitCost: 1500,
      ),
      WholesaleStockItem(
        name: 'LED Bulb 12W',
        unit: 'pcs',
        currentStock: 6,
        reorderPoint: 20,
        targetStock: 50,
        preferredSupplier: 'Al-Madina Distributors',
        defaultUnitCost: 220,
      ),
      WholesaleStockItem(
        name: 'Extension Board',
        unit: 'pcs',
        currentStock: 12,
        reorderPoint: 8,
        targetStock: 20,
        preferredSupplier: 'Al-Madina Distributors',
        defaultUnitCost: 540,
      ),
    ]);
  }
}
