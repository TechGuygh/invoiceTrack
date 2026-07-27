import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/line_item.dart';
import '../../providers/product_provider.dart';
import '../../utils/formatters.dart';

/// Bottom sheet for adding or editing a line item.
/// Pops with the resulting [LineItem], or null when cancelled.
class LineItemEditorSheet extends StatefulWidget {
  final LineItem? existing;

  const LineItemEditorSheet({super.key, this.existing});

  @override
  State<LineItemEditorSheet> createState() => _LineItemEditorSheetState();
}

class _LineItemEditorSheetState extends State<LineItemEditorSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _discountCtrl;

  int _productChoice = -1; // -1 = custom item

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _descriptionCtrl =
        TextEditingController(text: existing?.description ?? '');
    _qtyCtrl = TextEditingController(text: (existing?.qty ?? 1).toString());
    _priceCtrl = TextEditingController(
      text: existing != null ? existing.unitPrice.toStringAsFixed(2) : '',
    );
    _discountCtrl = TextEditingController(
      text: existing != null && existing.discountPercent > 0
          ? existing.discountPercent.toString()
          : '',
    );
    _productChoice = existing?.productId ?? -1;
  }

  @override
  void dispose() {
    _descriptionCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final item = LineItem(
      id: widget.existing?.id,
      productId: _productChoice == -1 ? null : _productChoice,
      description: _descriptionCtrl.text.trim(),
      qty: int.parse(_qtyCtrl.text.trim()),
      unitPrice: double.parse(_priceCtrl.text.trim()),
      discountPercent: double.tryParse(_discountCtrl.text.trim()) ?? 0,
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>().products;
    // If the linked product was deleted, treat the line as a custom item so
    // the dropdown value is always a valid option.
    if (_productChoice != -1 &&
        !products.any((p) => p.id == _productChoice)) {
      _productChoice = -1;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.existing == null ? 'Add Item' : 'Edit Item',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _productChoice,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: -1,
                      child: Text('Custom item (not in catalog)'),
                    ),
                    ...products.map(
                      (product) => DropdownMenuItem(
                        value: product.id,
                        child: Text(
                          '${product.name} · ${money(product.sellingPrice)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _productChoice = value ?? -1;
                      if (value != null && value != -1) {
                        final matches =
                            products.where((p) => p.id == value).toList();
                        if (matches.isNotEmpty) {
                          _descriptionCtrl.text = matches.first.name;
                          _priceCtrl.text =
                              matches.first.sellingPrice.toStringAsFixed(2);
                        }
                      }
                    });
                  },
                  decoration:
                      const InputDecoration(labelText: 'Product from catalog'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Description *'),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? 'Description is required'
                          : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Quantity *'),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 1) {
                            return 'Min 1';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Unit price (GHS) *'),
                        validator: (value) {
                          final parsed = double.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Enter a price';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _discountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Discount %',
                    hintText: '0',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed < 0 || parsed > 100) {
                      return '0–100 only';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _submit,
                  child: Text(
                      widget.existing == null ? 'Add Item' : 'Update Item'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
