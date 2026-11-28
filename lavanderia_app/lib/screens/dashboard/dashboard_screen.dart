import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/dashboard.dart';
import '../../state/dashboard_provider.dart';
import '../../widgets/empty_error_state.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/revenue_chart.dart';
import '../../widgets/status_badge.dart';
import '../orders/receipt_screen.dart';
import '../orders/select_customer_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const DashboardScreen({super.key, required this.onOpenSettings});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const List<(String, String)> _periods = [
    ('today', 'Hoje'),
    ('7d', '7 dias'),
    ('30d', '30 dias'),
    ('month', 'Este mês'),
    ('all', 'Tudo'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<DashboardProvider>();
      if (provider.data == null && !provider.isLoading) {
        provider.fetchDashboard();
      }
    });
  }

  Future<void> _startNewOrder() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SelectCustomerScreen()),
    );
    if (mounted) {
      context.read<DashboardProvider>().fetchDashboard();
    }
  }

  Future<void> _openReceipt(int orderId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: orderId)),
    );
    if (mounted) {
      context.read<DashboardProvider>().fetchDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final data = provider.data;

    if (provider.isLoading && data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && data == null) {
      return EmptyErrorState(
        icon: Icons.cloud_off_rounded,
        title: 'Sem conexão com a API',
        message: provider.error!,
        onRetry: () => provider.fetchDashboard(),
        onOpenSettings: widget.onOpenSettings,
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchDashboard(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(provider),
                const SizedBox(height: 16),
                _buildPeriodSelector(provider),
                const SizedBox(height: 20),
                if (data != null) ...[
                  _buildKpiGrid(context, data),
                  const SizedBox(height: 20),
                  _buildChartCard(data),
                  const SizedBox(height: 20),
                  _buildBreakdownSection(context, data),
                  const SizedBox(height: 20),
                  _buildRecentOrdersCard(data),
                ],
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(DashboardProvider provider) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard de Receitas',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Acompanhe faturamento, peças lavadas e notas enviadas',
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.outlined(
              tooltip: 'Atualizar dashboard',
              onPressed: provider.isLoading ? null : () => provider.fetchDashboard(),
              icon: provider.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 10),
            FilledButton.icon(
              onPressed: _startNewOrder,
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Nova Nota'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodSelector(DashboardProvider provider) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _periods.map((entry) {
          final (key, label) = entry;
          final selected = provider.period == key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              onSelected: (_) => provider.fetchDashboard(period: key),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, DashboardData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 920 ? 4 : (width >= 540 ? 2 : 1);
        const spacing = 14.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;

        final cards = [
          KpiCard(
            title: 'Receita Total',
            value: Formatters.currency(data.totalRevenue),
            subtitle:
                'Pago: ${Formatters.currency(data.paidRevenue)} • Em aberto: ${Formatters.currency(data.pendingRevenue)}',
            icon: Icons.payments_rounded,
          ),
          KpiCard(
            title: 'Notas Emitidas',
            value: '${data.ordersCount}',
            subtitle: '${data.activeCustomersCount} cliente(s) cadastrado(s)',
            icon: Icons.receipt_long_rounded,
            accentColor: AppTheme.primaryDark,
          ),
          KpiCard(
            title: 'Peças Lavadas',
            value: '${data.totalPieces}',
            subtitle: '${data.activeGarmentsCount} tipos de peça no catálogo',
            icon: Icons.local_laundry_service_rounded,
            accentColor: AppTheme.aquaMid,
          ),
          KpiCard(
            title: 'Ticket Médio',
            value: Formatters.currency(data.averageTicket),
            subtitle: data.cancelledOrdersCount > 0
                ? '${data.cancelledOrdersCount} nota(s) cancelada(s)'
                : 'Média por nota ativa',
            icon: Icons.trending_up_rounded,
            accentColor: AppTheme.whatsappGreen,
            badgeBgColor: AppTheme.whatsappGreen.withValues(alpha: 0.14),
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildChartCard(DashboardData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: AppTheme.primaryTeal),
                SizedBox(width: 8),
                Text(
                  'Receita por Dia',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RevenueChart(points: data.dailyRevenue),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownSection(BuildContext context, DashboardData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 780;
        final garmentsCard = _buildTopGarmentsCard(data);
        final customersCard = _buildTopCustomersCard(data);

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: garmentsCard),
              const SizedBox(width: 16),
              Expanded(child: customersCard),
            ],
          );
        }

        return Column(
          children: [
            garmentsCard,
            const SizedBox(height: 16),
            customersCard,
          ],
        );
      },
    );
  }

  Widget _buildTopGarmentsCard(DashboardData data) {
    final maxRev = data.topGarments.fold<double>(
      0.0,
      (prev, item) => item.totalRevenue > prev ? item.totalRevenue : prev,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.checkroom_rounded, color: AppTheme.primaryTeal),
                SizedBox(width: 8),
                Text(
                  'Peças Mais Rentáveis',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (data.topGarments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Nenhuma peça registrada neste período.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            else
              ...data.topGarments.map((item) {
                final ratio = maxRev > 0 ? (item.totalRevenue / maxRev) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item.garmentName} (${item.totalQuantity}x)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            Formatters.currency(item.totalRevenue),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryDark,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: AppTheme.iceCyanSoft,
                          valueColor: const AlwaysStoppedAnimation(AppTheme.primaryTeal),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCustomersCard(DashboardData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.people_alt_rounded, color: AppTheme.primaryTeal),
                SizedBox(width: 8),
                Text(
                  'Top Clientes',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (data.topCustomers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Nenhum atendimento registrado neste período.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            else
              ...data.topCustomers.map((cust) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.iceCyan,
                    foregroundColor: AppTheme.primaryDark,
                    child: Text(
                      cust.customerName.isNotEmpty
                          ? cust.customerName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Text(
                    cust.customerName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${cust.ordersCount} nota(s)'),
                  trailing: Text(
                    Formatters.currency(cust.totalSpent),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryDark,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentOrdersCard(DashboardData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.history_rounded, color: AppTheme.primaryTeal),
                SizedBox(width: 8),
                Text(
                  'Últimas Notas Salvas',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (data.recentOrders.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Nenhuma nota criada ainda. Clique em "Nova Nota" para começar.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: data.recentOrders.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, idx) {
                  final order = data.recentOrders[idx];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    onTap: () => _openReceipt(order.id),
                    leading: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.iceCyanSoft,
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
                    subtitle: Wrap(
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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Formatters.currency(order.totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppTheme.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
