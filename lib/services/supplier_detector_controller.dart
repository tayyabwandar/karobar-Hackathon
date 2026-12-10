import 'package:material_ui/material_ui.dart';

import '../models/karobar_models.dart';
import 'supplier_bill_detector.dart';

/// Filter options for the Supplier Price-Hike Detector history view.
enum PriceHikeFilter {
  allHikes('All Hikes'),
  highOnly('High >=10%'),
  bills('Bills');

  const PriceHikeFilter(this.label);

  final String label;
}

/// Reactive controller managing supplier bill scanning, draft line edits,
/// and alert filtering.
class SupplierDetectorController extends ChangeNotifier {
  final TextEditingController billInputController = TextEditingController();
  final TextEditingController supplierNameController = TextEditingController();

  final List<OrderItem> _draftItems = [];
  bool _hasDraft = false;
  PriceHikeFilter _filter = PriceHikeFilter.allHikes;

  List<OrderItem> get draftItems => List.unmodifiable(_draftItems);
  bool get hasDraft => _hasDraft;
  PriceHikeFilter get filter => _filter;

  double get draftTotal =>
      _draftItems.fold(0, (sum, item) => sum + item.lineTotal);

  int parseCurrentInput() {
    final parsed = SupplierBillDetector.parse(billInputController.text);
    supplierNameController.text = parsed.supplierName;
    _draftItems
      ..clear()
      ..addAll(parsed.items);
    _hasDraft = true;
    notifyListeners();
    return parsed.items.length;
  }

  void applySample(SupplierSampleBill sample) {
    billInputController.text = sample.rawText;
    parseCurrentInput();
  }

  void setRawBillAndParse(String rawText) {
    billInputController.text = rawText;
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

  ParsedSupplierBill buildDraftBill() {
    return ParsedSupplierBill(
      supplierName: supplierNameController.text.trim().isEmpty
          ? 'General Supplier'
          : supplierNameController.text.trim(),
      rawText: billInputController.text.trim(),
      items: List<OrderItem>.from(_draftItems),
    );
  }

  void resetDraft() {
    billInputController.clear();
    supplierNameController.clear();
    _draftItems.clear();
    _hasDraft = false;
    notifyListeners();
  }

  void setFilter(PriceHikeFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  @override
  void dispose() {
    billInputController.dispose();
    supplierNameController.dispose();
    super.dispose();
  }
}
