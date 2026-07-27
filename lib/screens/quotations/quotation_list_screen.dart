import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/quotation_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_chip.dart';
import 'quotation_detail_screen.dart';
import 'quotation_form_screen.dart';

class QuotationListScreen extends StatefulWidget {
  const QuotationListScreen({super.key});

  @override
  State<QuotationListScreen> createState() => _QuotationListScreenState();
}

class _QuotationListScreenState extends State<QuotationListScreen> {
  String _query = '';
  String _filter = 'All';

  static const _filters = [
    'All',
    'Pending',
    'Accepted',
    'Rejected',
    'Expired'
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<QuotationProvider>();
    final query = _query.trim().toLowerCase();

    final filtered = provider.quotations.where((quotation) {
      final matchesFilter =
          _filter == 'All' || quotation.displayStatus == _filter;
      final matchesQuery = query.isEmpty ||
          quotation.number.toLowerCase().contains(query) ||
          quotation.customerName.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Quotations')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'quotation-fab',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuotationFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Quote'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search quote # or customer…',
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
                return FilterChip(
                  label: Text(filter),
                  selected: filter == _filter,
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
                        icon: Icons.request_quote_outlined,
                        title: provider.quotations.isEmpty
                            ? 'No quotations yet'
                            : 'Nothing matches',
                        message: provider.quotations.isEmpty
                            ? 'Send price quotes to customers and convert them to invoices when accepted.'
                            : 'Try a different search or filter.',
                        actionLabel:
                            provider.quotations.isEmpty ? 'New Quote' : null,
                        onAction: provider.quotations.isEmpty
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const QuotationFormScreen()),
                                )
                            : null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final quotation = filtered[index];
                          return Card(
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => QuotationDetailScreen(
                                      quotationId: quotation.id!),
                                ),
                              ),
                              title: Text(
                                quotation.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${quotation.number} · ${fmtDate(quotation.date)} · Valid till ${fmtDate(quotation.validUntil)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    money(quotation.total),
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusChip(label: quotation.displayStatus),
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
