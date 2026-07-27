import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _tinCtrl;
  late final TextEditingController _vatCtrl;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _nameCtrl =
        TextEditingController(text: settings.get(AppConst.kBusinessName));
    _ownerCtrl =
        TextEditingController(text: settings.get(AppConst.kOwnerName));
    _locationCtrl =
        TextEditingController(text: settings.get(AppConst.kLocation));
    _phoneCtrl = TextEditingController(text: settings.get(AppConst.kPhone));
    _emailCtrl = TextEditingController(text: settings.get(AppConst.kEmail));
    _tinCtrl = TextEditingController(text: settings.get(AppConst.kTin));
    _vatCtrl =
        TextEditingController(text: settings.vatRate.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ownerCtrl.dispose();
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _tinCtrl.dispose();
    _vatCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final settings = context.read<SettingsProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await settings.save({
        AppConst.kBusinessName: _nameCtrl.text.trim(),
        AppConst.kOwnerName: _ownerCtrl.text.trim(),
        AppConst.kLocation: _locationCtrl.text.trim(),
        AppConst.kPhone: _phoneCtrl.text.trim(),
        AppConst.kEmail: _emailCtrl.text.trim(),
        AppConst.kTin: _tinCtrl.text.trim(),
        AppConst.kVatRate: _vatCtrl.text.trim(),
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Settings saved.')),
      );
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save settings: $error')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Business Settings')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'Business name *'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Business name is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ownerCtrl,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'Owner / Proprietor'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Location (e.g. Circle, Accra)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tinCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'GRA TIN',
                helperText: 'Tax Identification Number from Ghana Revenue Authority',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vatCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'VAT rate (%)',
                helperText:
                    'Applied to new invoices and quotes. Existing documents keep their rate.',
              ),
              validator: (value) {
                final parsed = double.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed < 0 || parsed > 100) {
                  return 'Enter a rate between 0 and 100';
                }
                return null;
              },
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
                  : const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
