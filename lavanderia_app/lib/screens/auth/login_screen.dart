import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_settings_provider.dart';
import '../../state/auth_provider.dart';
import '../../widgets/api_url_dialog.dart';
import '../../widgets/brand_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider auth) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);

    try {
      if (auth.needsSetup) {
        await auth.setupInitialAdmin(
          name: _nameController.text.trim(),
          username: _usernameController.text.trim().toLowerCase(),
          password: _passwordController.text,
        );
      } else {
        await auth.login(
          username: _usernameController.text.trim().toLowerCase(),
          password: _passwordController.text,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<AppSettingsProvider>();
    final isSetup = auth.needsSetup;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.iceCyanSoft,
              AppTheme.canvas,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: BrandLogo(
                                  size: 64,
                                  title: settings.laundryName,
                                  subtitle: isSetup
                                      ? 'Configuração Inicial'
                                      : 'Acesso Protegido',
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                isSetup
                                    ? 'Criar Conta Administradora'
                                    : 'Entrar no Sistema',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isSetup
                                    ? 'Primeiro acesso ao servidor: defina o administrador principal para proteger clientes, peças e receitas.'
                                    : 'Autentique-se para gerenciar clientes, notas WhatsApp e receitas.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppTheme.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 18),
                              if (auth.statusError != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.warningAmber.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.warningAmber.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        auth.statusError!,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          TextButton.icon(
                                            onPressed: auth.isCheckingServer
                                                ? null
                                                : () => auth.checkServerStatus(),
                                            icon: const Icon(Icons.refresh_rounded, size: 16),
                                            label: const Text('Tentar novamente'),
                                          ),
                                          TextButton.icon(
                                            onPressed: () => showApiUrlDialog(context),
                                            icon: const Icon(
                                              Icons.settings_ethernet_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Alterar API'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (_errorMessage != null) ...[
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
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (isSetup) ...[
                                TextFormField(
                                  controller: _nameController,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Nome completo *',
                                    hintText: 'Ex: Gabriel Santos',
                                    prefixIcon: Icon(Icons.badge_outlined),
                                  ),
                                  validator: (val) {
                                    if (!isSetup) return null;
                                    if (val == null || val.trim().length < 2) {
                                      return 'Informe o nome completo.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],
                              TextFormField(
                                controller: _usernameController,
                                autocorrect: false,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: 'Usuário *',
                                  hintText: isSetup ? 'Ex: admin' : 'Digite seu usuário',
                                  prefixIcon: const Icon(Icons.person_outline_rounded),
                                ),
                                validator: (val) {
                                  final cleaned = (val ?? '').trim().toLowerCase();
                                  if (cleaned.isEmpty) return 'Informe o usuário.';
                                  if (isSetup &&
                                      !RegExp(r'^[a-z0-9._-]{3,60}$').hasMatch(cleaned)) {
                                    return 'Use 3+ caracteres (letras, números, ., _, -).';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction:
                                    isSetup ? TextInputAction.next : TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  if (!isSetup && !auth.isSubmitting) _submit(auth);
                                },
                                decoration: InputDecoration(
                                  labelText: 'Senha *',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Mostrar senha'
                                        : 'Ocultar senha',
                                    onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (val) {
                                  if (val == null || val.isEmpty) return 'Informe a senha.';
                                  if (isSetup && val.length < 6) {
                                    return 'A senha deve ter no mínimo 6 caracteres.';
                                  }
                                  return null;
                                },
                              ),
                              if (isSetup) ...[
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!auth.isSubmitting) _submit(auth);
                                  },
                                  decoration: const InputDecoration(
                                    labelText: 'Confirmar senha *',
                                    prefixIcon: Icon(Icons.lock_reset_rounded),
                                  ),
                                  validator: (val) {
                                    if (!isSetup) return null;
                                    if (val != _passwordController.text) {
                                      return 'As senhas não coincidem.';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed:
                                    auth.isSubmitting ? null : () => _submit(auth),
                                icon: auth.isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        isSetup
                                            ? Icons.admin_panel_settings_rounded
                                            : Icons.login_rounded,
                                      ),
                                label: Text(
                                  auth.isSubmitting
                                      ? 'Autenticando...'
                                      : (isSetup
                                          ? 'Criar Administrador e Entrar'
                                          : 'Entrar'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => showApiUrlDialog(context),
                      icon: const Icon(Icons.dns_outlined, size: 18),
                      label: Text(
                        'Servidor API: ${settings.apiUrl}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
