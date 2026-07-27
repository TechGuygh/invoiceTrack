import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/invoice.dart';
import '../../models/line_item.dart';
import '../../providers/customer_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../shared/line_item_editor_sheet.dart';

class InvoiceFormScreen extends StatefulWidget {
  final Invoice? existing;

  const InvoiceFormScreen({super.key, this.existing});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _amountPaidCtrl;

  int _customerChoice = -1; // -1 = walk-in / one-time customer
  DateTime _date = DateTime.now();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));
  String? _paymentMethod;
  DateTime? _paymentDate;
  List<LineItem> _items = [];
  double _vatRate = AppConst.defaultVatRate;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.customerName ?? '');
    _phoneCtrl = TextEditingController(text: existing?.customerPhone ?? '');
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
    _amountPaidCtrl = TextEditingController(
      text: existing != null && existing.amountPaid > 0
          ? existing.amountPaid.toStringAsFixed(2)
          : '',
    );
    if (existing != null) {
      _customerChoice = existing.customerId ?? -1;
      _date = existing.date;
      _dueDate = existing.dueDate;
      _paymentMethod = existing.paymentMethod;
      _paymentDate = existing.paymentDate;
      _items = List.of(existing.items);
      _vatRate = existing.vatRate;
    } else {
      _vatRate = context.read<SettingsProvider>().vatRate;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    _amountPaidCtrl.dispose();
    super.dispose();
  }

  double get _subtotal => _items.fold(0.0, (sum, i) => sum + i.subtotal);
  double get _discount => _items.fold(0.0, (sum, i) => sum + i.discountAmount);
  double get _net => _items.fold(0.0, (sum, i) => sum + i.netAmount);
  double get _vat => _items.fold(0.0, (sum, i) => sum + i.vatAmount(_vatRate));
  double get _total => _net + _vat;

  Future<void> _pickDate({required bool isDueDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDueDate ? _dueDate : _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() {
        if (isDueDate) {
          _dueDate = picked;
        } else {
          _date = picked;
          if (_dueDate.isBefore(_date)) {
            _dueDate = _date.add(const Duration(days: 14));
          }
        }
      });
    }
  }

  Future<void> _pickPaymentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) setState(() => _paymentDate = picked);
  }

  Future<void> _addOrEditItem({LineItem? existing, int? index}) async {
    final result = await showModalBottomSheet<LineItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LineItemEditorSheet(existing: existing),
    );
    if (result == null) return;
    setState(() {
      if (index != null) {
        _items[index] = result;
      } else {
        _items.add(result);
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one item to the invoice.')),
      );
      return;
    }

    final invoiceProvider = context.read<InvoiceProvider>();
    final productProvider = context.read<ProductProvider>();
    final customerProvider = context.read<CustomerProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      final number =
          widget.existing?.number ?? await invoiceProvider.nextNumber();
      final amountPaid = double.tryParse(_amountPaidCtrl.text.trim()) ?? 0;
      final invoice = Invoice(
        id: widget.existing?.id,
        number: number,
        customerId: _customerChoice == -1 ? null : _customerChoice,
        customerName: _nameCtrl.text.trim(),
        customerPhone: _phoneCtrl.text.trim(),
        date: _date,
        dueDate: _dueDate,
        vatRate: _vatRate,
        amountPaid: amountPaid,
        paymentMethod: amountPaid > 0 ? _paymentMethod : null,
        paymentDate: amountPaid > 0 ? (_paymentDate ?? DateTime.now()) : null,
        notes: _notesCtrl.text.trim(),
        items: _items,
      );

      if (_isEdit) {
        await invoiceProvider.update(invoice);
      } else {
        await invoiceProvider.add(invoice);
      }
      await productProvider.load();
      await customerProvider.load();
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save invoice: $error')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<CustomerProvider>().customers;
    // If the linked customer was deleted since this invoice was saved,
    // fall back to walk-in so the dropdown value is always a valid option.
    if (_customerChoice != -1 &&
        !customers.any((c) => c.id == _customerChoice)) {
      _customerChoice = -1;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit ${widget.existing!.number}' : 'New Invoice'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _sectionLabel(context, 'Customer'),
            DropdownButtonFormField<int>(
              initialValue: _customerChoice,
              items: [
                const DropdownMenuItem(
                  value: -1,
                  child: Text('Walk-in / one-time customer'),
                ),
                ...customers.map(
                  (customer) => DropdownMenuItem(
                    value: customer.id,
                    child: Text(customer.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _customerChoice = value ?? -1;
                  if (value != null && value != -1) {
                    final customer = customers
                        .where((c) => c.id == value)
                        .toList();
                    if (customer.isNotEmpty) {
                      _nameCtrl.text = customer.first.name;
                      _phoneCtrl.text = customer.first.phone;
                    }
                  }
                });
              },
              decoration: const InputDecoration(labelText: 'Saved customer'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Customer name *'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Customer name is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'Phone (e.g. 024 XXX XXXX)'),
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, 'Dates'),
            Row(
              children: [
                Expanded(
                  child: _dateField(
                    context,
                    label: 'Invoice date',
                    value: _date,
                    onTap: () => _pickDate(isDueDate: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dateField(
                    context,
                    label: 'Due date',
                    value: _dueDate,
                    onTap: () => _pickDate(isDueDate: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, 'Items'),
            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.shopping_basket_outlined,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 8),
                    const Text(
                      'No items yet — add products from your catalog or custom items.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onTap: () => _addOrEditItem(existing: item, index: index),
                      title: Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${item.qty} × ${money(item.unitPrice)}'
                        '${item.discountPercent > 0 ? ' · ${fmtPercent(item.discountPercent)} off' : ''}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            money(item.netAmount),
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () =>
                                setState(() => _items.removeAt(index)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _addOrEditItem(),
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _totalsCard(context),
            const SizedBox(height: 20),
            _sectionLabel(context, 'Payment (optional)'),
            TextFormField(
              controller: _amountPaidCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount paid so far (GHS)',
                hintText: '0.00',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                final parsed = double.tryParse(value.trim());
                if (parsed == null || parsed < 0) return 'Enter a valid amount';
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _paymentMethod,
              items: AppConst.paymentMethods
                  .map((method) => DropdownMenuItem(
                        value: method,
                        child: Text(method),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _paymentMethod = value),
              decoration: const InputDecoration(labelText: 'Payment method'),
            ),
            const SizedBox(height: 12),
            _dateField(
              context,
              label: 'Payment date',
              value: _paymentDate,
              onTap: _pickPaymentDate,
            ),
            const SizedBox(height: 20),
            _sectionLabel(context, 'Notes'),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'e.g. Balance due end of month',
              ),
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
                  : Text(_isEdit ? 'Save Changes' : 'Create Invoice'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _totalRow('Subtotal', money(_subtotal)),
            if (_discount > 0) _totalRow('Discount', '- ${money(_discount)}'),
            _totalRow('Net amount', money(_net)),
            _totalRow('VAT (${fmtPercent(_vatRate)})', money(_vat)),
            const Divider(height: 20),
            _totalRow('Total', money(_total), bold: true),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 13.5,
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

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _dateField(
    BuildContext context, {
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          value == null ? 'Select date' : fmtDate(value),
          style: const TextStyle(fontSize: 14.5),
        ),
      ),
    );
  }
}
