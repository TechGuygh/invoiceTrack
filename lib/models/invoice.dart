import 'package:flutter/material.dart';

import '../utils/constants.dart';
import 'line_item.dart';

enum InvoiceStatus { paid, partial, unpaid, overdue }

extension InvoiceStatusX on InvoiceStatus {
  String get label {
    switch (this) {
      case InvoiceStatus.paid:
        return 'Paid';
      case InvoiceStatus.partial:
        return 'Partial';
      case InvoiceStatus.unpaid:
        return 'Unpaid';
      case InvoiceStatus.overdue:
        return 'Overdue';
    }
  }

  Color get color => AppColors.forStatusLabel(label);
}

class Invoice {
  final int? id;
  final String number;
  final int? customerId;
  final String customerName;
  final String customerPhone;
  final DateTime date;
  final DateTime dueDate;
  final double vatRate;
  final double amountPaid;
  final String? paymentMethod;
  final DateTime? paymentDate;
  final String notes;
  final List<LineItem> items;

  const Invoice({
    this.id,
    required this.number,
    this.customerId,
    required this.customerName,
    this.customerPhone = '',
    required this.date,
    required this.dueDate,
    required this.vatRate,
    this.amountPaid = 0,
    this.paymentMethod,
    this.paymentDate,
    this.notes = '',
    this.items = const [],
  });

  double get subtotal => items.fold(0.0, (sum, i) => sum + i.subtotal);

  double get discountTotal =>
      items.fold(0.0, (sum, i) => sum + i.discountAmount);

  double get netTotal => items.fold(0.0, (sum, i) => sum + i.netAmount);

  double get vatTotal => items.fold(0.0, (sum, i) => sum + i.vatAmount(vatRate));

  double get total => netTotal + vatTotal;

  double get balanceDue {
    final balance = total - amountPaid;
    return balance < 0 ? 0 : balance;
  }

  InvoiceStatus get status {
    if (total > 0 && amountPaid >= total - 0.005) return InvoiceStatus.paid;
    final endOfDueDay =
        DateTime(dueDate.year, dueDate.month, dueDate.day, 23, 59, 59);
    if (DateTime.now().isAfter(endOfDueDay)) return InvoiceStatus.overdue;
    if (amountPaid > 0) return InvoiceStatus.partial;
    return InvoiceStatus.unpaid;
  }

  Invoice copyWith({
    int? id,
    String? number,
    int? customerId,
    bool clearCustomerId = false,
    String? customerName,
    String? customerPhone,
    DateTime? date,
    DateTime? dueDate,
    double? vatRate,
    double? amountPaid,
    String? paymentMethod,
    DateTime? paymentDate,
    String? notes,
    List<LineItem>? items,
  }) {
    return Invoice(
      id: id ?? this.id,
      number: number ?? this.number,
      customerId: clearCustomerId ? null : (customerId ?? this.customerId),
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      vatRate: vatRate ?? this.vatRate,
      amountPaid: amountPaid ?? this.amountPaid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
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
        'due_date': dueDate.toIso8601String(),
        'vat_rate': vatRate,
        'amount_paid': amountPaid,
        'payment_method': paymentMethod,
        'payment_date': paymentDate?.toIso8601String(),
        'notes': notes,
      };

  factory Invoice.fromMap(Map<String, Object?> map, List<LineItem> items) =>
      Invoice(
        id: map['id'] as int?,
        number: map['number'] as String? ?? '',
        customerId: map['customer_id'] as int?,
        customerName: map['customer_name'] as String? ?? '',
        customerPhone: map['customer_phone'] as String? ?? '',
        date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
        dueDate: DateTime.tryParse(map['due_date'] as String? ?? '') ??
            DateTime.now(),
        vatRate: (map['vat_rate'] as num?)?.toDouble() ?? 15,
        amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0,
        paymentMethod: map['payment_method'] as String?,
        paymentDate: DateTime.tryParse(map['payment_date'] as String? ?? ''),
        notes: map['notes'] as String? ?? '',
        items: items,
      );
}
