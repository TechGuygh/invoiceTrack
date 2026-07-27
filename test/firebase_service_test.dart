import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_tracker_gh/models/customer.dart';
import 'package:invoice_tracker_gh/models/invoice.dart';
import 'package:invoice_tracker_gh/models/line_item.dart';
import 'package:invoice_tracker_gh/models/product.dart';
import 'package:invoice_tracker_gh/services/firebase_service.dart';

void main() {
  group('FirebaseService serialization', () {
    test('product maps round-trip correctly', () {
      const product = Product(
        id: 7,
        code: 'LAP-007',
        name: 'USB-C Hub',
        category: 'Accessories',
        costPrice: 120,
        sellingPrice: 180,
        stockQty: 4,
        reorderLevel: 2,
        supplier: 'Amtech',
        notes: 'Popular item',
      );

      final map = FirebaseService.instance.productToMap(product);
      final restored = FirebaseService.instance.productFromMap(map, docId: '7');

      expect(map['code'], 'LAP-007');
      expect(map['stockQty'], 4);
      expect(restored.id, 7);
      expect(restored.name, 'USB-C Hub');
    });

    test('invoice maps preserve line items and payment details', () {
      final invoice = Invoice(
        id: 12,
        number: 'INV-001',
        customerId: 4,
        customerName: 'Kwame Boateng',
        customerPhone: '0200000000',
        date: DateTime(2026, 7, 1),
        dueDate: DateTime(2026, 7, 15),
        vatRate: 15,
        amountPaid: 50,
        paymentMethod: 'Mobile Money',
        paymentDate: DateTime(2026, 7, 2),
        notes: 'Pay by Friday',
        items: const [
          LineItem(
            productId: 3,
            description: 'Laptop Stand',
            qty: 2,
            unitPrice: 80,
            discountPercent: 5,
          ),
        ],
      );

      final map = FirebaseService.instance.invoiceToMap(invoice);
      final restored = FirebaseService.instance.invoiceFromMap(map, docId: '12');

      expect(map['customerName'], 'Kwame Boateng');
      expect(map['items'], isA<List>());
      expect(restored.id, 12);
      expect(restored.items.single.description, 'Laptop Stand');
      expect(restored.paymentMethod, 'Mobile Money');
    });

    test('customer maps preserve created timestamp', () {
      final customer = Customer(
        id: 9,
        name: 'Ama Mensah',
        phone: '0241234567',
        email: 'ama@example.com',
        location: 'Accra',
        type: 'VIP',
        notes: 'Prefers WhatsApp',
        createdAt: DateTime(2026, 1, 10),
      );

      final map = FirebaseService.instance.customerToMap(customer);
      final restored = FirebaseService.instance.customerFromMap(map, docId: '9');

      expect(map['email'], 'ama@example.com');
      expect(restored.id, 9);
      expect(restored.createdAt, DateTime(2026, 1, 10));
    });
  });
}
