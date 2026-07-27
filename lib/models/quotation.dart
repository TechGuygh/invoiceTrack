import '../utils/constants.dart';
import 'line_item.dart';

class Quotation {
  final int? id;
  final String number;
  final int? customerId;
  final String customerName;
  final String customerPhone;
  final DateTime date;
  final DateTime validUntil;
  final double vatRate;

  /// Stored status: Pending | Accepted | Rejected.
  final String status;
  final String? convertedInvoiceNumber;
  final String notes;
  final List<LineItem> items;

  const Quotation({
    this.id,
    required this.number,
    this.customerId,
    required this.customerName,
    this.customerPhone = '',
    required this.date,
    required this.validUntil,
    required this.vatRate,
    this.status = AppConst.quotePending,
    this.convertedInvoiceNumber,
    this.notes = '',
    this.items = const [],
  });

  double get subtotal => items.fold(0.0, (sum, i) => sum + i.subtotal);

  double get discountTotal =>
      items.fold(0.0, (sum, i) => sum + i.discountAmount);

  double get netTotal => items.fold(0.0, (sum, i) => sum + i.netAmount);

  double get vatTotal => items.fold(0.0, (sum, i) => sum + i.vatAmount(vatRate));

  double get total => netTotal + vatTotal;

  /// Pending quotations past their validity date display as Expired.
  String get displayStatus {
    if (status == AppConst.quotePending) {
      final endOfValidDay = DateTime(
          validUntil.year, validUntil.month, validUntil.day, 23, 59, 59);
      if (DateTime.now().isAfter(endOfValidDay)) return AppConst.quoteExpired;
    }
    return status;
  }

  Quotation copyWith({
    int? id,
    String? number,
    int? customerId,
    bool clearCustomerId = false,
    String? customerName,
    String? customerPhone,
    DateTime? date,
    DateTime? validUntil,
    double? vatRate,
    String? status,
    String? convertedInvoiceNumber,
    String? notes,
    List<LineItem>? items,
  }) {
    return Quotation(
      id: id ?? this.id,
      number: number ?? this.number,
      customerId: clearCustomerId ? null : (customerId ?? this.customerId),
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      date: date ?? this.date,
      validUntil: validUntil ?? this.validUntil,
      vatRate: vatRate ?? this.vatRate,
      status: status ?? this.status,
      convertedInvoiceNumber:
          convertedInvoiceNumber ?? this.convertedInvoiceNumber,
      notes: notes ?? this.notes,
      items: items ?? this.items,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'number': number,
        'customer_id': customerId,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'date': date.toIso8601String(),
        'valid_until': validUntil.toIso8601String(),
        'vat_rate': vatRate,
        'status': status,
        'converted_invoice_number': convertedInvoiceNumber,
        'notes': notes,
      };

  factory Quotation.fromMap(Map<String, Object?> map, List<LineItem> items) =>
      Quotation(
        id: map['id'] as int?,
        number: map['number'] as String? ?? '',
        customerId: map['customer_id'] as int?,
        customerName: map['customer_name'] as String? ?? '',
        customerPhone: map['customer_phone'] as String? ?? '',
        date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
        validUntil: DateTime.tryParse(map['valid_until'] as String? ?? '') ??
            DateTime.now(),
        vatRate: (map['vat_rate'] as num?)?.toDouble() ?? 15,
        status: map['status'] as String? ?? AppConst.quotePending,
        convertedInvoiceNumber: map['converted_invoice_number'] as String?,
        notes: map['notes'] as String? ?? '',
        items: items,
      );
}
