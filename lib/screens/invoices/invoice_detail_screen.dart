import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/invoice.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_chip.dart';
import 'invoice_form_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  final int invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context) {
    final invoice = context.watch<InvoiceProvider>().byId(invoiceId);

    if (invoice == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invoice')),
        body: const Center(child: Text('This invoice no longer exists.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(invoice.number),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _share(context, invoice),
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => InvoiceFormScreen(existing: invoice),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, invoice),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          invoice.customerName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusChip(label: invoice.status.label),
                    ],
                  ),
                  if (invoice.customerPhone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      invoice.customerPhone,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Divider(height: 24),
                  _infoRow('Invoice date', fmtDate(invoice.date)),
                  _infoRow('Due date', fmtDate(invoice.dueDate)),
                  if (invoice.notes.isNotEmpty)
                    _infoRow('Notes', invoice.notes),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Items',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...invoice.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.description,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${item.qty} × ${money(item.unitPrice)}'
                                  '${item.discountPercent > 0 ? ' · ${fmtPercent(item.discountPercent)} off' : ''}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            money(item.netAmount),
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  _totalRow('Subtotal', money(invoice.subtotal)),
                  if (invoice.discountTotal > 0)
                    _totalRow('Discount', '- ${money(invoice.discountTotal)}'),
                  _totalRow('Net amount', money(invoice.netTotal)),
                  _totalRow(
                    'VAT (${fmtPercent(invoice.vatRate)})',
                    money(invoice.vatTotal),
                  ),
                  const SizedBox(height: 6),
                  _totalRow('Total', money(invoice.total), bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Payment',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _totalRow('Amount paid', money(invoice.amountPaid)),
                  _totalRow('Balance due', money(invoice.balanceDue),
                      bold: invoice.balanceDue > 0),
                  if (invoice.paymentMethod != null)
                    _infoRow('Method', invoice.paymentMethod!),
                  if (invoice.paymentDate != null)
                    _infoRow('Last payment', fmtDate(invoice.paymentDate)),
                  if (invoice.balanceDue > 0) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _recordPayment(context, invoice),
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Record Payment'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 15.5 : 13.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }

  void _share(BuildContext context, Invoice invoice) {
    final settings = context.read<SettingsProvider>();
    final buffer = StringBuffer()
      ..writeln('INVOICE ${invoice.number}')
      ..writeln(settings.businessName)
      ..writeln('')
      ..writeln('Customer: ${invoice.customerName}')
      ..writeln('Date: ${fmtDate(invoice.date)}  Due: ${fmtDate(invoice.dueDate)}')
      ..writeln('');
    for (final item in invoice.items) {
      buffer.writeln(
          '- ${item.description}  ${item.qty} x ${money(item.unitPrice)} = ${money(item.netAmount)}');
    }
    buffer
      ..writeln('')
      ..writeln('Subtotal: ${money(invoice.subtotal)}')
      ..writeln('VAT (${fmtPercent(invoice.vatRate)}): ${money(invoice.vatTotal)}')
      ..writeln('TOTAL: ${money(invoice.total)}')
      ..writeln('Paid: ${money(invoice.amountPaid)}')
      ..writeln('Balance due: ${money(invoice.balanceDue)}')
      ..writeln('')
      ..writeln('Status: ${invoice.status.label}')
      ..writeln('Thank you for your business!');
    Share.share(buffer.toString(), subject: 'Invoice ${invoice.number}');
  }

  Future<void> _recordPayment(BuildContext context, Invoice invoice) async {
    final amountCtrl =
        TextEditingController(text: invoice.balanceDue.toStringAsFixed(2));
    String method = invoice.paymentMethod ?? AppConst.paymentMethods.first;
    final provider = context.read<InvoiceProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record Payment'),
        content: StatefulBuilder(
          builder: (builderContext, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Amount received (GHS)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                items: AppConst.paymentMethods
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (value) => setDialogState(
                    () => method = value ?? AppConst.paymentMethods.first),
                decoration: const InputDecoration(labelText: 'Method'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) return;

    await provider.update(
      invoice.copyWith(
        amountPaid: invoice.amountPaid + amount,
        paymentMethod: method,
        paymentDate: DateTime.now(),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Invoice invoice) async {
    final invoiceProvider = context.read<InvoiceProvider>();
    final productProvider = context.read<ProductProvider>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete invoice?'),
        content: Text(
            '${invoice.number} will be removed and stock for catalog items restored. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.overdue),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await invoiceProvider.remove(invoice);
    await productProvider.load();
    navigator.pop();
  }
}
