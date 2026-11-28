import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/customer.dart';

class CustomerFormResult {
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final String? notes;

  const CustomerFormResult({
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.notes,
  });
}

Future<CustomerFormResult?> showCustomerFormDialog(
  BuildContext context, {
  Customer? existing,
}) {
  return showDialog<CustomerFormResult>(
    context: context,
    builder: (ctx) => _CustomerFormDialog(existing: existing),
  );
}

class _CustomerFormDialog extends StatefulWidget {
  final Customer? existing;

  const _CustomerFormDialog({this.existing});

  @override
  State<_CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<_CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _phoneController = TextEditingController(text: widget.existing?.phone ?? '');
    _emailController = TextEditingController(text: widget.existing?.email ?? '');
    _addressController = TextEditingController(text: widget.existing?.address ?? '');
    _notesController = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    String? cleanOptional(TextEditingController c) {
      final t = c.text.trim();
      return t.isEmpty ? null : t;
    }

    Navigator.of(context).pop(
      CustomerFormResult(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: cleanOptional(_emailController),
        address: cleanOptional(_addressController),
        notes: cleanOptional(_notesController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.iceCyan,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primaryTeal),
          ),
          const SizedBox(width: 12),
          Text(isEdit ? 'Editar Cliente' : 'Novo Cliente'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome do cliente *',
                    hintText: 'Ex: João Silva',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 2) {
                      return 'Informe o nome (mínimo 2 caracteres).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'WhatsApp / Telefone *',
                    hintText: 'Ex: (11) 99999-9999',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (val) {
                    final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.length < 8) {
                      return 'Informe um número válido com DDD (mín. 8 dígitos).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'E-mail (opcional)',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Endereço (opcional)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Observações (opcional)',
                    hintText: 'Preferências de lavagem, entrega...',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_rounded),
          label: Text(isEdit ? 'Salvar Alterações' : 'Cadastrar'),
        ),
      ],
    );
  }
}
