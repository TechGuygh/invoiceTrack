import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../utils/constants.dart';

class SettingsProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase.instance;

  Map<String, String> _values = {};
  bool _loaded = false;

  bool get loaded => _loaded;

  String get(String key) => _values[key] ?? '';

  String get businessName =>
      _values[AppConst.kBusinessName]?.trim().isNotEmpty == true
          ? _values[AppConst.kBusinessName]!.trim()
          : 'My Laptop Accessories Shop';

  double get vatRate {
    final raw = _values[AppConst.kVatRate];
    return double.tryParse(raw ?? '') ?? AppConst.defaultVatRate;
  }

  Future<void> load() async {
    _values = await _db.getSettings();
    _loaded = true;
    notifyListeners();
  }

  Future<void> save(Map<String, String> updates) async {
    await _db.setSettings(updates);
    _values = {..._values, ...updates};
    notifyListeners();
  }
}
