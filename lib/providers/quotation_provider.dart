import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/quotation.dart';

class QuotationProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<Quotation> _quotations = [];
  bool _loading = true;

  List<Quotation> get quotations => _quotations;
  bool get loading => _loading;

  Quotation? byId(int? id) {
    if (id == null) return null;
    for (final quotation in _quotations) {
      if (quotation.id == id) return quotation;
    }
    return null;
  }

  Future<void> load() async {
    _quotations = await _db.getQuotations();
    _loading = false;
    notifyListeners();
  }

  Future<int> add(Quotation quotation) async {
    final id = await _db.insertQuotation(quotation);
    await load();
    return id;
  }

  Future<void> update(Quotation quotation) async {
    await _db.updateQuotation(quotation);
    await load();
  }

  Future<void> remove(int id) async {
    await _db.deleteQuotation(id);
    await load();
  }

  Future<String> nextNumber() => _db.nextQuotationNumber();
}
