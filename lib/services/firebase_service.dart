import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/line_item.dart';
import '../models/product.dart';
import '../models/quotation.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  bool _initialized = false;
  bool get initialized => _initialized;

  Future<void> initialize({String? emulatorHost}) async {
    if (_initialized) return;
    if (emulatorHost != null) {
      FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
    }
    _initialized = true;
  }

  Future<void> syncAllCollections({required List<Product> products, required List<Customer> customers, required List<Invoice> invoices, required List<Quotation> quotations}) async {
    final batch = firestore.batch();

    for (final product in products) {
      final ref = firestore.collection('products').doc(product.id?.toString());
      batch.set(ref, productToMap(product));
    }

    for (final customer in customers) {
      final ref = firestore.collection('customers').doc(customer.id?.toString());
      batch.set(ref, customerToMap(customer));
    }

    for (final invoice in invoices) {
      final ref = firestore.collection('invoices').doc(invoice.id?.toString());
      batch.set(ref, invoiceToMap(invoice));
    }

    for (final quotation in quotations) {
      final ref = firestore.collection('quotations').doc(quotation.id?.toString());
      batch.set(ref, quotationToMap(quotation));
    }

    await batch.commit();
  }

  Future<List<Product>> readProducts() async {
    final snapshot = await firestore.collection('products').get();
    return snapshot.docs.map((doc) => productFromMap(doc.data(), docId: doc.id)).toList();
  }

  Future<List<Customer>> readCustomers() async {
    final snapshot = await firestore.collection('customers').get();
    return snapshot.docs.map((doc) => customerFromMap(doc.data(), docId: doc.id)).toList();
  }

  Future<List<Invoice>> readInvoices() async {
    final snapshot = await firestore.collection('invoices').get();
    return snapshot.docs.map((doc) => invoiceFromMap(doc.data(), docId: doc.id)).toList();
  }

  Future<List<Quotation>> readQuotations() async {
    final snapshot = await firestore.collection('quotations').get();
    return snapshot.docs.map((doc) => quotationFromMap(doc.data(), docId: doc.id)).toList();
  }

  Map<String, dynamic> productToMap(Product product) {
    return {
      'id': product.id,
      'code': product.code,
      'name': product.name,
      'category': product.category,
      'costPrice': product.costPrice,
      'sellingPrice': product.sellingPrice,
      'stockQty': product.stockQty,
      'reorderLevel': product.reorderLevel,
      'supplier': product.supplier,
      'notes': product.notes,
    };
  }

  Product productFromMap(Map<String, dynamic> map, {required String docId}) {
    return Product(
      id: int.tryParse(docId) ?? (map['id'] as int?),
      code: map['code'] as String? ?? '',
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? 'Other',
      costPrice: (map['costPrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0,
      stockQty: (map['stockQty'] as num?)?.toInt() ?? 0,
      reorderLevel: (map['reorderLevel'] as num?)?.toInt() ?? 0,
      supplier: map['supplier'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> customerToMap(Customer customer) {
    return {
      'id': customer.id,
      'name': customer.name,
      'phone': customer.phone,
      'email': customer.email,
      'location': customer.location,
      'type': customer.type,
      'notes': customer.notes,
      'createdAt': customer.createdAt?.toIso8601String(),
    };
  }

  Customer customerFromMap(Map<String, dynamic> map, {required String docId}) {
    return Customer(
      id: int.tryParse(docId) ?? (map['id'] as int?),
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      location: map['location'] as String? ?? '',
      type: map['type'] as String? ?? 'New',
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
    );
  }

  Map<String, dynamic> invoiceToMap(Invoice invoice) {
    return {
      'id': invoice.id,
      'number': invoice.number,
      'customerId': invoice.customerId,
      'customerName': invoice.customerName,
      'customerPhone': invoice.customerPhone,
      'date': invoice.date.toIso8601String(),
      'dueDate': invoice.dueDate.toIso8601String(),
      'vatRate': invoice.vatRate,
      'amountPaid': invoice.amountPaid,
      'paymentMethod': invoice.paymentMethod,
      'paymentDate': invoice.paymentDate?.toIso8601String(),
      'notes': invoice.notes,
      'items': invoice.items.map((item) => {
        'productId': item.productId,
        'description': item.description,
        'qty': item.qty,
        'unitPrice': item.unitPrice,
        'discountPercent': item.discountPercent,
      }).toList(),
    };
  }

  Invoice invoiceFromMap(Map<String, dynamic> map, {required String docId}) {
    final itemMaps = (map['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    return Invoice(
      id: int.tryParse(docId) ?? (map['id'] as int?),
      number: map['number'] as String? ?? '',
      customerId: map['customerId'] as int?,
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      dueDate: DateTime.tryParse(map['dueDate'] as String? ?? '') ?? DateTime.now(),
      vatRate: (map['vatRate'] as num?)?.toDouble() ?? 15,
      amountPaid: (map['amountPaid'] as num?)?.toDouble() ?? 0,
      paymentMethod: map['paymentMethod'] as String?,
      paymentDate: DateTime.tryParse(map['paymentDate'] as String? ?? ''),
      notes: map['notes'] as String? ?? '',
      items: itemMaps.map((itemMap) {
        return LineItem(
          productId: itemMap['productId'] as int?,
          description: itemMap['description'] as String? ?? '',
          qty: (itemMap['qty'] as num?)?.toInt() ?? 1,
          unitPrice: (itemMap['unitPrice'] as num?)?.toDouble() ?? 0,
          discountPercent: (itemMap['discountPercent'] as num?)?.toDouble() ?? 0,
        );
      }).toList(),
    );
  }

  Map<String, dynamic> quotationToMap(Quotation quotation) {
    return {
      'id': quotation.id,
      'number': quotation.number,
      'customerId': quotation.customerId,
      'customerName': quotation.customerName,
      'customerPhone': quotation.customerPhone,
      'date': quotation.date.toIso8601String(),
      'validUntil': quotation.validUntil.toIso8601String(),
      'vatRate': quotation.vatRate,
      'status': quotation.status,
      'convertedInvoiceNumber': quotation.convertedInvoiceNumber,
      'notes': quotation.notes,
      'items': quotation.items.map((item) => {
        'productId': item.productId,
        'description': item.description,
        'qty': item.qty,
        'unitPrice': item.unitPrice,
        'discountPercent': item.discountPercent,
      }).toList(),
    };
  }

  Quotation quotationFromMap(Map<String, dynamic> map, {required String docId}) {
    final itemMaps = (map['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    return Quotation(
      id: int.tryParse(docId) ?? (map['id'] as int?),
      number: map['number'] as String? ?? '',
      customerId: map['customerId'] as int?,
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      validUntil: DateTime.tryParse(map['validUntil'] as String? ?? '') ?? DateTime.now(),
      vatRate: (map['vatRate'] as num?)?.toDouble() ?? 15,
      status: map['status'] as String? ?? 'Pending',
      convertedInvoiceNumber: map['convertedInvoiceNumber'] as String?,
      notes: map['notes'] as String? ?? '',
      items: itemMaps.map((itemMap) {
        return LineItem(
          productId: itemMap['productId'] as int?,
          description: itemMap['description'] as String? ?? '',
          qty: (itemMap['qty'] as num?)?.toInt() ?? 1,
          unitPrice: (itemMap['unitPrice'] as num?)?.toDouble() ?? 0,
          discountPercent: (itemMap['discountPercent'] as num?)?.toDouble() ?? 0,
        );
      }).toList(),
    );
  }
}
