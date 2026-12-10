import 'package:material_ui/material_ui.dart';

import '../models/karobar_models.dart';
import 'dm_order_parser.dart';

/// Reactive controller managing tab selection, DM draft parsing, and invoice
/// list filtering so only affected subtrees rebuild.
class DmAutomatorController extends ChangeNotifier {
  int _selectedTab = 0;
  OrderChannel _selectedChannel = OrderChannel.whatsapp;

  final TextEditingController dmInputController = TextEditingController();
  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController customerPhoneController = TextEditingController();
  final TextEditingController deliveryController = TextEditingController(
    text: '0',
  );
  final TextEditingController discountController = TextEditingController(
    text: '0',
  );
  final TextEditingController paidController = TextEditingController(text: '0');

  final List<OrderItem> _draftItems = [];
  bool _hasDraft = false;

  InvoiceStatus? _invoiceFilter;
  String _invoiceQuery = '';

  int get selectedTab => _selectedTab;
  OrderChannel get selectedChannel => _selectedChannel;
  List<OrderItem> get draftItems => List.unmodifiable(_draftItems);
  bool get hasDraft => _hasDraft;
  InvoiceStatus? get invoiceFilter => _invoiceFilter;
  String get invoiceQuery => _invoiceQuery;

  double get draftSubtotal =>
      _draftItems.fold(0, (sum, item) => sum + item.lineTotal);

  double get draftDelivery =>
      double.tryParse(deliveryController.text.trim()) ?? 0;

  double get draftDiscount =>
      double.tryParse(discountController.text.trim()) ?? 0;

  double get draftPaid => double.tryParse(paidController.text.trim()) ?? 0;

  double get draftGrandTotal {
    final total = draftSubtotal + draftDelivery - draftDiscount;
    return total < 0 ? 0 : total;
  }

  double get draftBalanceDue {
    final due = draftGrandTotal - draftPaid;
    return due < 0 ? 0 : due;
  }

  void setTab(int index) {
    if (_selectedTab == index) return;
    _selectedTab = index;
    notifyListeners();
  }

  void setChannel(OrderChannel channel) {
    if (_selectedChannel == channel) return;
    _selectedChannel = channel;
    notifyListeners();
  }

  /// Parses [dmInputController] text and populates draft fields.
  int parseCurrentInput() {
    final raw = dmInputController.text.trim();
    final parsed = DmOrderParser.parse(raw, channel: _selectedChannel);
    customerNameController.text = parsed.customerName;
    customerPhoneController.text = parsed.customerPhone;
    deliveryController.text = cleanNum(parsed.deliveryFee);
    discountController.text = cleanNum(parsed.discount);
    paidController.text = cleanNum(parsed.paidAmount);
    _draftItems
      ..clear()
      ..addAll(parsed.items);
    _hasDraft = true;
    notifyListeners();
    return parsed.items.length;
  }

  void applyTemplate(DmSampleTemplate template) {
    _selectedChannel = template.channel;
    dmInputController.text = template.message;
    parseCurrentInput();
  }

  void setRawMessageAndParse(String raw) {
    dmInputController.text = raw;
    parseCurrentInput();
  }

  void addItem(OrderItem item) {
    _draftItems.add(item);
    _hasDraft = true;
    notifyListeners();
  }

  void removeItemAt(int index) {
    if (index < 0 || index >= _draftItems.length) return;
    _draftItems.removeAt(index);
    notifyListeners();
  }

  void refreshTotals() {
    notifyListeners();
  }

  void markFullyPaid() {
    paidController.text = cleanNum(draftGrandTotal);
    notifyListeners();
  }

  void markFullCredit() {
    paidController.text = '0';
    notifyListeners();
  }

  ParsedOrder buildParsedOrder() {
    return ParsedOrder(
      customerName: customerNameController.text.trim(),
      customerPhone: customerPhoneController.text.trim(),
      channel: _selectedChannel,
      rawMessage: dmInputController.text.trim(),
      items: List<OrderItem>.from(_draftItems),
      deliveryFee: draftDelivery,
      discount: draftDiscount,
      paidAmount: draftPaid,
    );
  }

  void resetDraft() {
    dmInputController.clear();
    customerNameController.clear();
    customerPhoneController.clear();
    deliveryController.text = '0';
    discountController.text = '0';
    paidController.text = '0';
    _draftItems.clear();
    _hasDraft = false;
    notifyListeners();
  }

  void setInvoiceFilter(InvoiceStatus? status) {
    if (_invoiceFilter == status) return;
    _invoiceFilter = status;
    notifyListeners();
  }

  void setInvoiceQuery(String query) {
    if (_invoiceQuery == query) return;
    _invoiceQuery = query;
    notifyListeners();
  }

  String cleanNum(double value) {
    if ((value - value.roundToDouble()).abs() < 0.01) {
      return value.round().toString();
    }
    return value.toStringAsFixed(0);
  }

  @override
  void dispose() {
    dmInputController.dispose();
    customerNameController.dispose();
    customerPhoneController.dispose();
    deliveryController.dispose();
    discountController.dispose();
    paidController.dispose();
    super.dispose();
  }
}
