import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invoice_tracker_gh/models/line_item.dart';
import 'package:invoice_tracker_gh/utils/formatters.dart';
import 'package:invoice_tracker_gh/widgets/status_chip.dart';

void main() {
  test('line item totals follow the spreadsheet rules (15% VAT)', () {
    const item = LineItem(
      description: 'Laptop Backpack',
      qty: 2,
      unitPrice: 150,
      discountPercent: 10,
    );

    expect(item.subtotal, 300);
    expect(item.discountAmount, 30);
    expect(item.netAmount, 270);
    expect(item.vatAmount(15), closeTo(40.5, 0.001));
    expect(item.totalInclVat(15), closeTo(310.5, 0.001));
  });

  test('money formatter uses the cedi symbol', () {
    expect(money(1234.5), 'GH₵ 1,234.50');
  });

  testWidgets('status chip renders its label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusChip(label: 'Paid')),
      ),
    );
    expect(find.text('Paid'), findsOneWidget);
  });
}
