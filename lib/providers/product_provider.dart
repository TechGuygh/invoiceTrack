import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  List<Product> _products = [];
  bool _loading = true;

  List<Product> get products => _products;
  bool get loading => _loading;

  List<Product> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  Product? byId(int? id) {
    if (id == null) return null;
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  Future<void> load() async {
    _products = await _db.getProducts();
    _loading = false;
    notifyListeners();
  }

  Future<void> add(Product product) async {
    await _db.insertProduct(product);
    await load();
  }

  Future<void> update(Product product) async {
    await _db.updateProduct(product);
    await load();
  }

  Future<void> remove(int id) async {
    await _db.deleteProduct(id);
    await load();
  }

  Future<String> nextCode() => _db.nextProductCode();
}
