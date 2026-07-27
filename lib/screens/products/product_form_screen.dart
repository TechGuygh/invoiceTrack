import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/quotation_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? existing;

  const ProductFormScreen({super.key, this.existing});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _reorderCtrl;
  late final TextEditingController _supplierCtrl;
  late final TextEditingController _notesCtrl;

  String _category = AppConst.productCategories.first;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _codeCtrl = TextEditingController(text: existing?.code ?? '');
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _costCtrl = TextEditingController(
        text: existing != null ? existing.costPrice.toStringAsFixed(2) : '');
    _priceCtrl = TextEditingController(
        text:
            existing != null ? existing.sellingPrice.toStringAsFixed(2) : '');
    _stockCtrl =
        TextEditingController(text: (existing?.stockQty ?? 0).toString());
    _reorderCtrl =
        TextEditingController(text: (existing?.reorderLevel ?? 3).toString());
    _supplierCtrl = TextEditingController(text: existing?.supplier ?? '');
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
    if (existing != null &&
        AppConst.productCategories.contains(existing.category)) {
      _category = existing.category;
    }
    if (existing == null) {
      _prefillCode();
    }
  }

  Future<void> _prefillCode() async {
    final code = await context.read<ProductProvider>().nextCode();
    if (mounted && _codeCtrl.text.isEmpty) {
      _codeCtrl.text = code;
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _costCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _reorderCtrl.dispose();
    _supplierCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _markup {
    final cost = double.tryParse(_costCtrl.text.trim()) ?? 0;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (cost <= 0) return 0;
    return (price - cost) / cost * 100;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<ProductProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      final product = Product(
        id: widget.existing?.id,
        code: _codeCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        category: _category,
        costPrice: double.tryParse(_costCtrl.text.trim()) ?? 0,
        sellingPrice: double.tryParse(_priceCtrl.text.trim()) ?? 0,
        stockQty: int.tryParse(_stockCtrl.text.trim()) ?? 0,
        reorderLevel: int.tryParse(_reorderCtrl.text.trim()) ?? 0,
        supplier: _supplierCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
      );

      if (_isEdit) {
        await provider.update(product);
      } else {
        await provider.add(product);
      }
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save product: $error')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final provider = context.read<ProductProvider>();
    final invoiceProvider = context.read<InvoiceProvider>();
    final quotationProvider = context.read<QuotationProvider>();
    final navigator = Navigator.of(context);
    final product = widget.existing!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
            '${product.name} will be removed from your catalog. Existing invoices are not affected.'),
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
    await provider.remove(product.id!);
    // Lines on old documents keep their text but drop the catalog link;
    // refresh in-memory copies to match.
    await invoiceProvider.load();
    await quotationProvider.load();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Product' : 'New Product'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration:
                        const InputDecoration(labelText: 'Product code *'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Required'
                            : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    items: AppConst.productCategories
                        .map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(category,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (value) => setState(
                        () => _category = value ?? _category),
                    decoration:
                        const InputDecoration(labelText: 'Category'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Product name *'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Product name is required'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _costCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Cost price (GHS)'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Selling price (GHS) *'),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Enter a price';
                      }
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Markup: ${fmtPercent(_markup)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Stock quantity'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _reorderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Reorder level',
                      helperText: 'Alert when stock falls to this',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _supplierCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Supplier'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Save Changes' : 'Add Product'),
            ),
          ],
        ),
      ),
    );
  }
}
