import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/invoice.dart';
import '../providers/invoice_provider.dart';
import '../providers/product_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../widgets/status_chip.dart';
import '../widgets/summary_card.dart';
import 'invoices/invoice_detail_screen.dart';
import 'invoices/invoice_form_screen.dart';
import 'quotations/quotation_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final invoiceProvider = context.watch<InvoiceProvider>();
    final productProvider = context.watch<ProductProvider>();

    final now = DateTime.now();
    final invoices = invoiceProvider.invoices;
    final monthInvoices = invoices
        .where((i) => i.date.year == now.year && i.date.month == now.month)
        .toList();

    final monthRevenue = monthInvoices.fold(0.0, (sum, i) => sum + i.total);
    final monthCollected =
        monthInvoices.fold(0.0, (sum, i) => sum + i.amountPaid);
    final monthVat = monthInvoices.fold(0.0, (sum, i) => sum + i.vatTotal);
    final outstandingAll = invoices.fold(0.0, (sum, i) => sum + i.balanceDue);

    final unpaidCount = invoices
        .where((i) =>
            i.status == InvoiceStatus.unpaid ||
            i.status == InvoiceStatus.partial)
        .length;
    final overdueCount =
        invoices.where((i) => i.status == InvoiceStatus.overdue).length;
    final lowStock = productProvider.lowStockProducts;
    final recent = invoices.take(5).toList();
    final monthLabel = DateFormat('MMMM yyyy').format(now);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              settings.businessName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            Text(
              monthLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        toolbarHeight: 68,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<InvoiceProvider>().load();
          if (context.mounted) {
            await context.read<ProductProvider>().load();
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                SummaryCard(
                  title: 'Revenue',
                  value: money(monthRevenue),
                  icon: Icons.trending_up,
                  color: AppColors.primary,
                  subtitle: 'This month, incl. VAT',
                ),
                SummaryCard(
                  title: 'Collected',
                  value: money(monthCollected),
                  icon: Icons.payments_outlined,
                  color: AppColors.paid,
                  subtitle: 'This month',
                ),
                SummaryCard(
                  title: 'Outstanding',
                  value: money(outstandingAll),
                  icon: Icons.hourglass_bottom,
                  color: AppColors.partial,
                  subtitle: 'All unpaid balances',
                ),
                SummaryCard(
                  title: 'VAT Collected',
                  value: money(monthVat),
                  icon: Icons.account_balance_outlined,
                  color: AppColors.pending,
                  subtitle: 'This month, for GRA',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const InvoiceFormScreen()),
                    ),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('New Invoice'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const QuotationFormScreen()),
                    ),
                    icon: const Icon(Icons.request_quote_outlined),
                    label: const Text('New Quote'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (unpaidCount > 0 || overdueCount > 0) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined,
                          color: AppColors.overdue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          [
                            if (overdueCount > 0)
                              '$overdueCount overdue invoice${overdueCount == 1 ? '' : 's'}',
                            if (unpaidCount > 0)
                              '$unpaidCount awaiting payment',
                          ].join(' · '),
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (lowStock.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.inventory_outlined,
                              size: 18, color: AppColors.partial),
                          SizedBox(width: 8),
                          Text(
                            'Low stock — reorder soon',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...lowStock.take(4).map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• ${p.name} — ${p.stockQty} left',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                      if (lowStock.length > 4)
                        Text(
                          '+ ${lowStock.length - 4} more',
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Invoices',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${invoices.length} total',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (recent.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 34,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 10),
                      const Text(
                        'No invoices yet',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create your first invoice to start tracking sales.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...recent.map((invoice) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                InvoiceDetailScreen(invoiceId: invoice.id!),
                          ),
                        ),
                        title: Text(
                          invoice.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${invoice.number} · ${fmtDate(invoice.date)}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              money(invoice.total),
                              style: const TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            StatusChip(label: invoice.status.label),
                          ],
                        ),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
