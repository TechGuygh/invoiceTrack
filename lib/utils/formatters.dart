import 'package:intl/intl.dart';

import 'constants.dart';

final NumberFormat _moneyFormat = NumberFormat('#,##0.00');
final DateFormat appDateFormat = DateFormat('dd/MM/yyyy');

/// Formats [value] as Ghanaian cedi, e.g. "GH₵ 1,250.00".
String money(num value) => '${AppConst.currencySymbol} ${_moneyFormat.format(value)}';

/// Formats a number without the currency symbol, e.g. "1,250.00".
String moneyPlain(num value) => _moneyFormat.format(value);

/// Formats a date as dd/MM/yyyy, or a dash when null.
String fmtDate(DateTime? date) => date == null ? '—' : appDateFormat.format(date);

/// Percentage like "15%" or "12.5%".
String fmtPercent(double value) {
  if (value == value.roundToDouble()) {
    return '${value.toStringAsFixed(0)}%';
  }
  return '${value.toStringAsFixed(1)}%';
}

DateTime? parseIso(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value);
}
