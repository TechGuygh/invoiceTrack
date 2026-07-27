import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/invoice.dart';
import '../../providers/invoice_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_chip.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  String _query = '';
  String _filter = 'All';

  static const _filters = ['All', 'Paid', 'Partial', 'Unpaid', 'Overdue'];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InvoiceProvider>();
    final query = _query.trim().toLowerCase();

    final filtered = provider.invoices.where((invoice) {
      final matchesFilter =
          _filter == 'All' || invoice.status.label == _filter;
      final matchesQuery = query.isEmpty ||
          invoice.number.toLowerCase().contains(query) ||
          invoice.customerName.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Invoices')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'invoice-fab',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Invoice'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search invoice # or customer…',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final selected = filter == _filter;
                return FilterChip(
                  label: Text(filter),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter = filter),
                  showCheckmark: false,
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: provider.loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: provider.invoices.isEmpty
                            ? 'No invoices yet'
                            : 'Nothing matches',
                        message: provider.invoices.isEmpty
                            ? 'Create your first invoice to start tracking sales.'
                            : 'Try a different search or filter.',
                        actionLabel:
                            provider.invoices.isEmpty ? 'New Invoice' : null,
                        onAction: provider.invoices.isEmpty
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const InvoiceFormScreen()),
                                )
                            : null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final invoice = filtered[index];
                          return Card(
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => InvoiceDetailScreen(
                                      invoiceId: invoice.id!),
                                ),
                              ),
                              title: Text(
                                invoice.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${invoice.number} · ${fmtDate(invoice.date)} · Due ${fmtDate(invoice.dueDate)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    money(invoice.total),
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusChip(label: invoice.status.label),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
