import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/settings_storage.dart';
import '../state/app_settings_provider.dart';
import '../state/auth_provider.dart';

Future<bool?> showApiUrlDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (_) => const _ApiUrlDialog(),
  );
}

class _ApiUrlDialog extends StatefulWidget {
  const _ApiUrlDialog();

  @override
  State<_ApiUrlDialog> createState() => _ApiUrlDialogState();
}

class _ApiUrlDialogState extends State<_ApiUrlDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: context.read<AppSettingsProvider>().apiUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final settings = context.read<AppSettingsProvider>();
    final auth = context.read<AuthProvider>();
    final normalized = SettingsStorage.normalizeBaseUrl(_urlController.text);
    await settings.saveSettings(
      apiUrl: normalized,
      laundryName: settings.laundryName,
    );
    await settings.testConnection(normalized);
    await auth.checkServerStatus();
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.settings_ethernet_rounded, color: AppTheme.primaryTeal),
          SizedBox(width: 10),
          Text('URL do Servidor API'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL Base da API *',
                  hintText: 'https://api.sualavanderia.com',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return 'Informe a URL da API.';
                  final uri = Uri.tryParse(SettingsStorage.normalizeBaseUrl(text));
                  if (uri == null || !uri.hasAuthority) {
                    return 'URL inválida.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (kIsWeb && Uri.base.hasAuthority)
                    ActionChip(
                      label: const Text('Mesma origem (Proxy Web)'),
                      onPressed: () =>
                          setState(() => _urlController.text = Uri.base.origin),
                    ),
                  ActionChip(
                    label: const Text('Emulador (10.0.2.2:8000)'),
                    onPressed: () =>
                        setState(() => _urlController.text = 'http://10.0.2.2:8000'),
                  ),
                  ActionChip(
                    label: const Text('Localhost (8000)'),
                    onPressed: () =>
                        setState(() => _urlController.text = 'http://localhost:8000'),
                  ),
                ],
              ),
              if (settings.lastConnectionError != null) ...[
                const SizedBox(height: 12),
                Text(
                  settings.lastConnectionError!,
                  style: const TextStyle(color: AppTheme.dangerRed, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_isSaving ? 'Testando...' : 'Salvar e Conectar'),
        ),
      ],
    );
  }
}
