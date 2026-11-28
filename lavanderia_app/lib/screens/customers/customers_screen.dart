import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer.dart';
import '../../state/customers_provider.dart';
import '../../state/dashboard_provider.dart';
import '../../widgets/customer_form_dialog.dart';
import '../../widgets/empty_error_state.dart';
import '../orders/order_create_screen.dart';

class CustomersScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const CustomersScreen({super.key, required this.onOpenSettings});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<CustomersProvider>();
      if (provider.customers.isEmpty && !provider.isLoading) {
        provider.fetchCustomers();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createOrEditCustomer([Customer? existing]) async {
    final result = await showCustomerFormDialog(context, existing: existing);
    if (result == null || !mounted) return;

    final provider = context.read<CustomersProvider>();
    try {
      if (existing == null) {
        await provider.createCustomer(
          name: result.name,
          phone: result.phone,
          email: result.email,
          address: result.address,
          notes: result.notes,
        );
        if (mounted) {
          _showSnack('Cliente "${result.name}" cadastrado com sucesso.');
        }
      } else {
        await provider.updateCustomer(
          existing.id,
          name: result.name,
          phone: result.phone,
          email: result.email,
          address: result.address,
          notes: result.notes,
        );
        if (mounted) {
          _showSnack('Cliente "${result.name}" atualizado.');
        }
      }
      if (mounted) {
        context.read<DashboardProvider>().fetchDashboard();
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _confirmDelete(Customer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover Cliente'),
        content: Text(
          'Deseja remover "${customer.name}" da lista ativa? O histórico financeiro das notas já emitidas será preservado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<CustomersProvider>().deleteCustomer(customer.id);
      if (mounted) {
        context.read<DashboardProvider>().fetchDashboard();
        _showSnack('Cliente removido.');
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _openOrderForCustomer(Customer customer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderCreateScreen(customer: customer),
      ),
    );
    if (mounted) {
      context.read<CustomersProvider>().fetchCustomers();
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.dangerRed : AppTheme.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomersProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_customers',
        onPressed: () => _createOrEditCustomer(),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Novo Cliente'),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchCustomers(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Clientes',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Selecione um cliente para lançar peças e enviar a nota pelo WhatsApp',
                        style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => provider.fetchCustomers(search: value),
                        decoration: InputDecoration(
                          hintText: 'Buscar por nome ou telefone...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    provider.fetchCustomers(search: '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildBody(provider)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(CustomersProvider provider) {
    if (provider.isLoading && provider.customers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.customers.isEmpty) {
      return EmptyErrorState(
        icon: Icons.cloud_off_rounded,
        title: 'Erro ao carregar clientes',
        message: provider.error!,
        onRetry: () => provider.fetchCustomers(),
        onOpenSettings: widget.onOpenSettings,
      );
    }

    if (provider.customers.isEmpty) {
      return EmptyErrorState(
        icon: Icons.people_outline_rounded,
        title: 'Nenhum cliente encontrado',
        message: provider.searchQuery.isEmpty
            ? 'Cadastre seu primeiro cliente para começar a emitir notas.'
            : 'Nenhum cliente corresponde a "${provider.searchQuery}".',
        actionLabel: 'Cadastrar Cliente',
        onAction: () => _createOrEditCustomer(),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
      itemCount: provider.customers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final customer = provider.customers[idx];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openOrderForCustomer(customer),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.iceCyan,
                    foregroundColor: AppTheme.primaryDark,
                    child: Text(
                      customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.formatPhone(customer.phone),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _InfoPill(label: '${customer.ordersCount} nota(s)'),
                            _InfoPill(
                              label: 'Total: ${Formatters.currency(customer.totalSpent)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => _openOrderForCustomer(customer),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('Nota'),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'edit') _createOrEditCustomer(customer);
                          if (action == 'delete') _confirmDelete(customer);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Editar'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, color: AppTheme.dangerRed, size: 18),
                                SizedBox(width: 8),
                                Text('Excluir', style: TextStyle(color: AppTheme.dangerRed)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;

  const _InfoPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.iceCyanSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.primaryDark,
        ),
      ),
    );
  }
}
