import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/orders_provider.dart';
import '../../widgets/empty_error_state.dart';
import '../../widgets/status_badge.dart';
import 'receipt_screen.dart';
import 'select_customer_screen.dart';

class OrdersListScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const OrdersListScreen({super.key, required this.onOpenSettings});

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  String _selectedStatus = '';

  static const List<(String, String)> _filters = [
    ('', 'Todas'),
    ('pending', 'Pendentes'),
    ('washing', 'Lavando'),
    ('ready', 'Prontas'),
    ('delivered', 'Entregues'),
    ('cancelled', 'Canceladas'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<OrdersProvider>();
      if (provider.orders.isEmpty && !provider.isLoading) {
        provider.fetchOrders();
      }
    });
  }

  Future<void> _startNewOrder() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SelectCustomerScreen()),
    );
    if (mounted) {
      context.read<OrdersProvider>().fetchOrders(
            status: _selectedStatus.isEmpty ? null : _selectedStatus,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_orders',
        onPressed: _startNewOrder,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova Nota'),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchOrders(
          status: _selectedStatus.isEmpty ? null : _selectedStatus,
        ),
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
                        'Notas e Pedidos',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Histórico de notas geradas, status de pagamento e reenvio por WhatsApp',
                        style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _filters.map((entry) {
                            final (key, label) = entry;
                            final selected = _selectedStatus == key;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(label),
                                selected: selected,
                                onSelected: (_) {
                                  setState(() => _selectedStatus = key);
                                  provider.fetchOrders(status: key.isEmpty ? null : key);
                                },
                              ),
                            );
                          }).toList(),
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

  Widget _buildBody(OrdersProvider provider) {
    if (provider.isLoading && provider.orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.orders.isEmpty) {
      return EmptyErrorState(
        icon: Icons.cloud_off_rounded,
        title: 'Erro ao carregar notas',
        message: provider.error!,
        onRetry: () => provider.fetchOrders(),
        onOpenSettings: widget.onOpenSettings,
      );
    }

    if (provider.orders.isEmpty) {
      return EmptyErrorState(
        icon: Icons.receipt_long_outlined,
        title: 'Nenhuma nota encontrada',
        message: 'Crie uma nova nota selecionando um cliente e digitando as quantidades.',
        actionLabel: 'Nova Nota',
        onAction: _startNewOrder,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
      itemCount: provider.orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final order = provider.orders[idx];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: order.id)),
              );
              if (mounted) {
                provider.fetchOrders(
                  status: _selectedStatus.isEmpty ? null : _selectedStatus,
                );
              }
            },
            leading: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.iceCyan,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                order.code,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            title: Text(
              order.customerName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${order.totalPieces} peça(s) • ${Formatters.dateTime(order.createdAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  StatusBadge.orderStatus(order.status),
                  StatusBadge.paymentStatus(order.paymentStatus),
                ],
              ),
            ),
            trailing: Text(
              Formatters.currency(order.totalAmount),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppTheme.primaryDark,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );
      },
    );
  }
}
