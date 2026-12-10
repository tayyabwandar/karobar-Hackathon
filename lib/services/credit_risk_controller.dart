import 'package:material_ui/material_ui.dart';

/// Filter options for the Credit Risk & Ledger tab.
enum CreditRiskFilter {
  all('All'),
  high('High Risk'),
  medium('Watchlist'),
  settled('Settled');

  const CreditRiskFilter(this.label);

  final String label;
}

/// Manages risk filter selection and search state in the Ledger & Risk tab.
class CreditRiskController extends ChangeNotifier {
  CreditRiskFilter _filter = CreditRiskFilter.all;
  String _searchQuery = '';

  CreditRiskFilter get filter => _filter;
  String get searchQuery => _searchQuery;

  void setFilter(CreditRiskFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }
}
