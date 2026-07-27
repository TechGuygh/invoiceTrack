import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_database.dart';
import '../providers/customer_provider.dart';
import '../providers/invoice_provider.dart';
import '../providers/product_provider.dart';
import '../providers/quotation_provider.dart';
import '../providers/settings_provider.dart';
import '../services/excel_export_service.dart';
import '../utils/constants.dart';
import 'customers/customer_list_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _exporting = false;
  bool _loadingSample = false;

  Future<void> _exportToExcel() async {
    final invoiceProvider = context.read<InvoiceProvider>();
    final quotationProvider = context.read<QuotationProvider>();
    final productProvider = context.read<ProductProvider>();
    final customerProvider = context.read<CustomerProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _exporting = true);
    try {
      final totals = await AppDatabase.instance.getCustomerTotals();
      final settings = await AppDatabase.instance.getSettings();
      final path = await ExcelExportService.buildWorkbookFile(
        invoices: invoiceProvider.invoices,
        quotations: quotationProvider.quotations,
        products: productProvider.products,
        customers: customerProvider.customers,
        customerTotals: totals,
        settings: settings,
      );
      await Share.shareXFiles(
        [XFile(path)],
        text:
            '${settingsProvider.businessName} — Invoice & Quotation Tracker export',
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Export failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _loadSampleData() async {
    final messenger = ScaffoldMessenger.of(context);
    final invoiceProvider = context.read<InvoiceProvider>();
    final quotationProvider = context.read<QuotationProvider>();
    final productProvider = context.read<ProductProvider>();
    final customerProvider = context.read<CustomerProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Load sample data?'),
        content: const Text(
            'Adds the example customers, invoices, and quotations from the original spreadsheet so you can explore the app. You can clear them later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Load'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loadingSample = true);
    try {
      await AppDatabase.instance.loadSampleData();
      await invoiceProvider.load();
      await quotationProvider.load();
      await productProvider.load();
      await customerProvider.load();
      messenger.showSnackBar(
        const SnackBar(content: Text('Sample data loaded.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not load sample data: $error')),
      );
    } finally {
      if (mounted) setState(() => _loadingSample = false);
    }
  }

  Future<void> _clearData() async {
    final messenger = ScaffoldMessenger.of(context);
    final invoiceProvider = context.read<InvoiceProvider>();
    final quotationProvider = context.read<QuotationProvider>();
    final customerProvider = context.read<CustomerProvider>();
    final productProvider = context.read<ProductProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear business data?'),
        content: const Text(
            'This deletes ALL invoices, quotations, and customers. Products and settings are kept. This cannot be undone — consider exporting to Excel first.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.overdue),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await AppDatabase.instance.clearBusinessData();
    await invoiceProvider.load();
    await quotationProvider.load();
    await customerProvider.load();
    await productProvider.load(); // stock was restored by the clear
    messenger.showSnackBar(
      const SnackBar(content: Text('Business data cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.storefront_outlined,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          settings.get(AppConst.kLocation).isEmpty
                              ? 'Ghana'
                              : settings.get(AppConst.kLocation),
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Customers'),
                  subtitle: const Text('Manage your customer list'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CustomerListScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Business Settings'),
                  subtitle: const Text('Name, TIN, VAT rate, contact info'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: _exporting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.table_view_outlined,
                      color: AppColors.primary),
              title: const Text('Export to Excel'),
              subtitle: const Text(
                  'Full workbook: invoices, quotes, products, customers, monthly summary'),
              onTap: _exporting ? null : _exportToExcel,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: _loadingSample
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.dataset_outlined),
                  title: const Text('Load Sample Data'),
                  subtitle:
                      const Text('Example invoices to explore the app'),
                  onTap: _loadingSample ? null : _loadSampleData,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined,
                      color: AppColors.overdue),
                  title: const Text('Clear Business Data'),
                  subtitle: const Text(
                      'Delete all invoices, quotations, and customers'),
                  onTap: _clearData,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppConst.appName} · Built for Ghanaian SMEs\nGHS currency · VAT ready · MoMo friendly',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
