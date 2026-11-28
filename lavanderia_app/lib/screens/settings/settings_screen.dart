import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/auth.dart';
import '../../services/settings_storage.dart';
import '../../state/app_settings_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/customers_provider.dart';
import '../../state/dashboard_provider.dart';
import '../../state/garments_provider.dart';
import '../../state/orders_provider.dart';
import '../../widgets/brand_logo.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettingsProvider>();
    _urlController = TextEditingController(text: settings.apiUrl);
    _nameController = TextEditingController(text: settings.laundryName);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.currentUser?.isAdmin == true) {
        auth.fetchUsers();
      }
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _testOnly() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AppSettingsProvider>();
    final ok = await provider.testConnection(
      SettingsStorage.normalizeBaseUrl(_urlController.text),
    );
    if (!mounted) return;
    _showSnack(
      ok
          ? 'Conexão bem-sucedida com a API (${provider.lastHealth?.latencyMs ?? 0} ms)!'
          : provider.lastConnectionError ?? 'Falha ao conectar à API.',
      color: ok ? AppTheme.whatsappGreen : AppTheme.dangerRed,
    );
  }

  Future<void> _saveAndRefresh() async {
    if (!_formKey.currentState!.validate()) return;
    final settings = context.read<AppSettingsProvider>();
    final normalized = SettingsStorage.normalizeBaseUrl(_urlController.text);
    _urlController.text = normalized;

    await settings.saveSettings(
      apiUrl: normalized,
      laundryName: _nameController.text,
    );
    final ok = await settings.testConnection();
    if (!mounted) return;

    if (ok) {
      context.read<DashboardProvider>().fetchDashboard();
      context.read<CustomersProvider>().fetchCustomers();
      context.read<GarmentsProvider>().fetchGarments();
      context.read<OrdersProvider>().fetchOrders();
    }

    _showSnack(
      ok
          ? 'Configurações salvas e API conectada!'
          : 'URL salva, mas não foi possível conectar agora.',
      color: ok ? AppTheme.primaryDark : AppTheme.warningAmber,
    );
  }

  Future<void> _resetDefaults() async {
    final settings = context.read<AppSettingsProvider>();
    await settings.resetDefaults();
    setState(() {
      _urlController.text = AppConstants.defaultApiUrl;
      _nameController.text = AppConstants.defaultLaundryName;
    });
    await settings.testConnection();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text('Deseja encerrar sua sessão neste dispositivo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    context.read<CustomersProvider>().clear();
    context.read<GarmentsProvider>().clear();
    context.read<OrdersProvider>().clear();
    context.read<DashboardProvider>().clear();
    await context.read<AuthProvider>().logout();
  }

  Future<void> _showChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar Senha'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Senha atual *',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Informe sua senha atual.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nova senha *',
                    prefixIcon: Icon(Icons.key_rounded),
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Mínimo de 6 caracteres.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar nova senha *',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                  validator: (v) =>
                      v != newCtrl.text ? 'As senhas não coincidem.' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Atualizar Senha'),
          ),
        ],
      ),
    );

    if (submitted == true && mounted) {
      try {
        await context.read<AuthProvider>().changePassword(
              currentPassword: currentCtrl.text,
              newPassword: newCtrl.text,
            );
        if (mounted) _showSnack('Senha alterada com sucesso!');
      } catch (e) {
        if (mounted) _showSnack(e.toString(), color: AppTheme.dangerRed);
      }
    }

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _showCreateUserDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    var role = 'operator';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Novo Usuário da Equipe'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome completo *',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Informe o nome completo.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Usuário *',
                      hintText: 'ex: maria.atendimento',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) {
                      final cleaned = (v ?? '').trim().toLowerCase();
                      if (!RegExp(r'^[a-z0-9._-]{3,60}$').hasMatch(cleaned)) {
                        return 'Use 3+ caracteres (letras, números, ., _, -).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Senha inicial *',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Mínimo de 6 caracteres.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: const InputDecoration(
                      labelText: 'Perfil de acesso',
                      prefixIcon: Icon(Icons.security_rounded),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'operator', child: Text('Operador / Atendente')),
                      DropdownMenuItem(value: 'admin', child: Text('Administrador')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => role = val);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.of(ctx).pop(true);
              },
              child: const Text('Cadastrar Usuário'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      try {
        await context.read<AuthProvider>().createUser(
              name: nameCtrl.text.trim(),
              username: usernameCtrl.text.trim().toLowerCase(),
              password: passwordCtrl.text,
              role: role,
            );
        if (mounted) _showSnack('Usuário "${usernameCtrl.text.trim()}" cadastrado!');
      } catch (e) {
        if (mounted) _showSnack(e.toString(), color: AppTheme.dangerRed);
      }
    }

    nameCtrl.dispose();
    usernameCtrl.dispose();
    passwordCtrl.dispose();
  }

  Future<void> _toggleUserActive(AuthUser target) async {
    try {
      await context.read<AuthProvider>().updateUser(
            target.id,
            isActive: !target.isActive,
          );
      if (mounted) {
        _showSnack(
          target.isActive ? 'Usuário desativado.' : 'Usuário reativado.',
        );
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString(), color: AppTheme.dangerRed);
    }
  }

  Future<void> _deleteUser(AuthUser target) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Usuário'),
        content: Text('Deseja excluir permanentemente "${target.name}" (@${target.username})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AuthProvider>().deleteUser(target.id);
      if (mounted) _showSnack('Usuário removido.');
    } catch (e) {
      if (mounted) _showSnack(e.toString(), color: AppTheme.dangerRed);
    }
  }

  void _showSnack(String message, {Color color = AppTheme.primaryDark}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final currentUser = auth.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Configurações e Segurança',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gerencie sua conta, usuários autorizados, URL do servidor FastAPI e identidade das notas',
                  style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 20),

                // Account & Security Card
                if (currentUser != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppTheme.iceCyan,
                                foregroundColor: AppTheme.primaryDark,
                                child: Text(
                                  currentUser.name.isNotEmpty
                                      ? currentUser.name[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      currentUser.name,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '@${currentUser.username} • ${currentUser.roleLabel}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _showChangePasswordDialog,
                                icon: const Icon(Icons.key_rounded),
                                label: const Text('Alterar Senha'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.dangerRed,
                                  side: const BorderSide(color: AppTheme.dangerRed),
                                ),
                                onPressed: _logout,
                                icon: const Icon(Icons.logout_rounded),
                                label: const Text('Sair da Conta'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Admin Team Users Card
                if (currentUser?.isAdmin == true) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.admin_panel_settings_rounded,
                                    color: AppTheme.primaryTeal,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Usuários e Permissões',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _showCreateUserDialog,
                                icon: const Icon(Icons.person_add_rounded, size: 18),
                                label: const Text('Novo'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (auth.isLoadingUsers && auth.users.isEmpty)
                            const Center(child: CircularProgressIndicator())
                          else
                            ...auth.users.map((user) {
                              final isSelf = user.id == currentUser?.id;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  user.isAdmin
                                      ? Icons.verified_user_rounded
                                      : Icons.person_outline_rounded,
                                  color: user.isActive
                                      ? AppTheme.primaryTeal
                                      : AppTheme.textSecondary,
                                ),
                                title: Text(
                                  '${user.name}${isSelf ? ' (você)' : ''}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: user.isActive
                                        ? AppTheme.textPrimary
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                                subtitle: Text(
                                  '@${user.username} • ${user.roleLabel} • ${user.isActive ? 'Ativo' : 'Desativado'}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: isSelf
                                    ? null
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Switch(
                                            value: user.isActive,
                                            onChanged: (_) => _toggleUserActive(user),
                                          ),
                                          IconButton(
                                            tooltip: 'Excluir usuário',
                                            onPressed: () => _deleteUser(user),
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: AppTheme.dangerRed,
                                            ),
                                          ),
                                        ],
                                      ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Brand Identity Card
                Card(
                  color: AppTheme.iceCyanSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: BrandLogo(
                      size: 56,
                      title: settings.laundryName,
                      subtitle: 'Identidade visual integrada ao sistema',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // API URL Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.dns_rounded, color: AppTheme.primaryTeal),
                            SizedBox(width: 8),
                            Text(
                              'Conexão com a API (FastAPI)',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _urlController,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'URL Base da API *',
                            hintText: 'http://10.0.2.2:8000',
                            prefixIcon: Icon(Icons.link_rounded),
                          ),
                          validator: (value) {
                            final text = (value ?? '').trim();
                            if (text.isEmpty) {
                              return 'Informe a URL da API.';
                            }
                            final uri = Uri.tryParse(SettingsStorage.normalizeBaseUrl(text));
                            if (uri == null || !uri.hasAuthority) {
                              return 'URL inválida. Ex: https://api.minhalavanderia.com';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Atalhos rápidos:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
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
                              label: const Text('Emulador Android (10.0.2.2:8000)'),
                              onPressed: () =>
                                  setState(() => _urlController.text = 'http://10.0.2.2:8000'),
                            ),
                            ActionChip(
                              label: const Text('Localhost (localhost:8000)'),
                              onPressed: () =>
                                  setState(() => _urlController.text = 'http://localhost:8000'),
                            ),
                            ActionChip(
                              label: const Text('Modelo LAN (192.168.1.100:8000)'),
                              onPressed: () => setState(
                                () => _urlController.text = 'http://192.168.1.100:8000',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (settings.lastHealth != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.whatsappGreen.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.whatsappGreen.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.whatsappGreen,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Online: ${settings.lastHealth!.appName} v${settings.lastHealth!.version} • Banco: ${settings.lastHealth!.database} (${settings.lastHealth!.latencyMs} ms)',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (settings.lastConnectionError != null)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerRed.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.dangerRed.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppTheme.dangerRed,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    settings.lastConnectionError!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textPrimary,
                                    ),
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

                // Laundry Profile Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.storefront_rounded, color: AppTheme.primaryTeal),
                            SizedBox(width: 8),
                            Text(
                              'Nome da Lavanderia nas Notas',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nome exibido no cabeçalho e WhatsApp',
                            hintText: 'Ex: Lavanderia AquaClean',
                            prefixIcon: Icon(Icons.local_laundry_service_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: settings.isTesting ? null : _resetDefaults,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Restaurar Padrão'),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: settings.isTesting ? null : _testOnly,
                          icon: settings.isTesting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.network_check_rounded),
                          label: const Text('Testar Conexão'),
                        ),
                        FilledButton.icon(
                          onPressed: settings.isTesting ? null : _saveAndRefresh,
                          icon: const Icon(Icons.save_rounded),
                          label: const Text('Salvar Configurações'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
