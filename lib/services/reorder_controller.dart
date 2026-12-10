import 'package:material_ui/material_ui.dart';

import '../models/karobar_models.dart';

/// Manages supplier selection, negotiation strategy, and stock filter state
/// for the Wholesale Reorder & Negotiation Drafter tab.
class ReorderController extends ChangeNotifier {
  NegotiationStrategy _strategy = NegotiationStrategy.matchPrevious;
  String? _selectedSupplier;
  bool _onlyNeedReorder = true;

  NegotiationStrategy get strategy => _strategy;
  String? get selectedSupplier => _selectedSupplier;
  bool get onlyNeedReorder => _onlyNeedReorder;

  void setStrategy(NegotiationStrategy strategy) {
    if (_strategy == strategy) return;
    _strategy = strategy;
    notifyListeners();
  }

  void setSelectedSupplier(String? supplier) {
    if (_selectedSupplier == supplier) return;
    _selectedSupplier = supplier;
    notifyListeners();
  }

  void toggleOnlyNeedReorder(bool value) {
    if (_onlyNeedReorder == value) return;
    _onlyNeedReorder = value;
    notifyListeners();
  }
}
