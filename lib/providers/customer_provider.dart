import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/customer.dart';

class CustomerProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<Customer> _customers = [];
  Map<int, double> _totals = {};
  bool _loading = true;

  List<Customer> get customers => _customers;
  bool get loading => _loading;

  double totalFor(int? id) => id == null ? 0 : (_totals[id] ?? 0);

  Customer? byId(int? id) {
    if (id == null) return null;
    for (final customer in _customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  Future<void> load() async {
    _customers = await _db.getCustomers();
    _totals = await _db.getCustomerTotals();
    _loading = false;
    notifyListeners();
  }

  Future<void> add(Customer customer) async {
    await _db.insertCustomer(customer);
    await load();
  }

  Future<void> update(Customer customer) async {
    await _db.updateCustomer(customer);
    await load();
  }

  Future<void> remove(int id) async {
    await _db.deleteCustomer(id);
    await load();
  }
}
