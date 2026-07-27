import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/app_database.dart';
import '../../models/quotation.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/quotation_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/status_chip.dart';
import '../invoices/invoice_detail_screen.dart';
import 'quotation_form_screen.dart';

class QuotationDetailScreen extends StatelessWidget {
  final int quotationId;

  const QuotationDetailScreen({super.key, required this.quotationId});

  @override
  Widget build(BuildContext context) {
    final quotation = context.watch<QuotationProvider>().byId(quotationId);

    if (quotation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quotation')),
        body: const Center(child: Text('This quotation no longer exists.')),
      );
    }

    final isPending = quotation.status == AppConst.quotePending;
    final isConverted = quotation.convertedInvoiceNumber != null &&
        quotation.convertedInvoiceNumber!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(quotation.number),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _share(context, quotation),
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuotationFormScreen(existing: quotation),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, quotation),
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
                          quotation.customerName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusChip(label: quotation.displayStatus),
                    ],
                  ),
                  if (quotation.customerPhone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      quotation.customerPhone,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Divider(height: 24),
                  _infoRow('Date issued', fmtDate(quotation.date)),
                  _infoRow('Valid until', fmtDate(quotation.validUntil)),
                  if (isConverted)
                    _infoRow(
                        'Invoice', quotation.convertedInvoiceNumber ?? ''),
                  if (quotation.notes.isNotEmpty)
                    _infoRow('Notes', quotation.notes),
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
                  ...quotation.items.map(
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
                  _totalRow('Net amount', money(quotation.netTotal)),
                  _totalRow(
                    'VAT (${fmtPercent(quotation.vatRate)})',
                    money(quotation.vatTotal),
                  ),
                  const SizedBox(height: 6),
                  _totalRow('Total quoted', money(quotation.total),
                      bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!isConverted) ...[
            FilledButton.icon(
              onPressed: () => _convertToInvoice(context, quotation),
              icon: const Icon(Icons.receipt_long),
              label: const Text('Convert to Invoice'),
            ),
            const SizedBox(height: 10),
          ],
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _setStatus(
                        context, quotation, AppConst.quoteAccepted),
                    icon: const Icon(Icons.check_circle_outline,
                        color: AppColors.accepted),
                    label: const Text('Mark Accepted'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _setStatus(
                        context, quotation, AppConst.quoteRejected),
                    icon: const Icon(Icons.cancel_outlined,
                        color: AppColors.rejected),
                    label: const Text('Mark Rejected'),
                  ),
                ),
              ],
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

  void _share(BuildContext context, Quotation quotation) {
    final settings = context.read<SettingsProvider>();
    final buffer = StringBuffer()
      ..writeln('QUOTATION ${quotation.number}')
      ..writeln(settings.businessName)
      ..writeln('')
      ..writeln('Customer: ${quotation.customerName}')
      ..writeln(
          'Date: ${fmtDate(quotation.date)}  Valid until: ${fmtDate(quotation.validUntil)}')
      ..writeln('');
    for (final item in quotation.items) {
      buffer.writeln(
          '- ${item.description}  ${item.qty} x ${money(item.unitPrice)} = ${money(item.netAmount)}');
    }
    buffer
      ..writeln('')
      ..writeln(
          'VAT (${fmtPercent(quotation.vatRate)}): ${money(quotation.vatTotal)}')
      ..writeln('TOTAL QUOTED: ${money(quotation.total)}')
      ..writeln('')
      ..writeln('Prices valid until ${fmtDate(quotation.validUntil)}.')
      ..writeln('We look forward to serving you!');
    Share.share(buffer.toString(), subject: 'Quotation ${quotation.number}');
  }

  Future<void> _setStatus(
    BuildContext context,
    Quotation quotation,
    String status,
  ) async {
    final provider = context.read<QuotationProvider>();
    await provider.update(quotation.copyWith(status: status));
  }

  Future<void> _convertToInvoice(
    BuildContext context,
    Quotation quotation,
  ) async {
    final invoiceProvider = context.read<InvoiceProvider>();
    final quotationProvider = context.read<QuotationProvider>();
    final productProvider = context.read<ProductProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Convert to invoice?'),
        content: Text(
            'A new invoice will be created from ${quotation.number} and the quote will be marked Accepted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Convert'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // One atomic step in the database: new invoice + items + stock
      // decrement + quote marked Accepted/converted.
      final newInvoiceId =
          await AppDatabase.instance.convertQuotationToInvoice(quotation);
      await invoiceProvider.load();
      await quotationProvider.load();
      await productProvider.load();
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: newInvoiceId),
        ),
      );
    } on StateError catch (error) {
      // e.g. already converted (double tap) or quote deleted meanwhile.
      await quotationProvider.load();
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not convert: $error')),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    Quotation quotation,
  ) async {
    final provider = context.read<QuotationProvider>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete quotation?'),
        content: Text(
            '${quotation.number} will be removed. This cannot be undone.'),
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
    await provider.remove(quotation.id!);
    navigator.pop();
  }
}
