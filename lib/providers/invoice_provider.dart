import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/invoice.dart';

class InvoiceProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<Invoice> _invoices = [];
  bool _loading = true;

  List<Invoice> get invoices => _invoices;
  bool get loading => _loading;

  Invoice? byId(int? id) {
    if (id == null) return null;
    for (final invoice in _invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  Future<void> load() async {
    _invoices = await _db.getInvoices();
    _loading = false;
    notifyListeners();
  }

  Future<int> add(Invoice invoice) async {
    final id = await _db.insertInvoice(invoice);
    await load();
    return id;
  }

  Future<void> update(Invoice invoice) async {
    await _db.updateInvoice(invoice);
    await load();
  }

  Future<void> remove(Invoice invoice) async {
    await _db.deleteInvoice(invoice);
    await load();
  }

  Future<String> nextNumber() => _db.nextInvoiceNumber();
}
