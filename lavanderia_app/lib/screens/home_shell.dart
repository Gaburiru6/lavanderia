import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_settings_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/customers_provider.dart';
import '../../state/dashboard_provider.dart';
import '../../state/garments_provider.dart';
import '../../state/orders_provider.dart';
import '../../widgets/brand_logo.dart';
import 'customers/customers_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'garments/garments_screen.dart';
import 'orders/orders_list_screen.dart';
import 'orders/select_customer_screen.dart';
import 'settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _goToSettings() {
    setState(() => _selectedIndex = 4);
  }

  Future<void> _openNewOrderFlow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SelectCustomerScreen()),
    );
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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final auth = context.watch<AuthProvider>();

    final pages = [
      DashboardScreen(onOpenSettings: _goToSettings),
      CustomersScreen(onOpenSettings: _goToSettings),
      GarmentsScreen(onOpenSettings: _goToSettings),
      OrdersListScreen(onOpenSettings: _goToSettings),
      const SettingsScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 860;
        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                _buildDesktopRail(settings, auth),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: BrandLogo(
              size: 36,
              title: settings.laundryName,
              subtitle: auth.currentUser != null
                  ? '${auth.currentUser!.name} (${auth.currentUser!.roleLabel})'
                  : 'Gestão de Lavanderia',
            ),
            actions: [
              IconButton(
                tooltip: 'Configurar URL da API',
                onPressed: _goToSettings,
                icon: Icon(
                  Icons.settings_ethernet_rounded,
                  color: _selectedIndex == 4 ? AppTheme.primaryTeal : AppTheme.textSecondary,
                ),
              ),
              IconButton(
                tooltip: 'Sair da conta',
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: AppTheme.textSecondary),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline_rounded),
                selectedIcon: Icon(Icons.people_rounded),
                label: 'Clientes',
              ),
              NavigationDestination(
                icon: Icon(Icons.checkroom_outlined),
                selectedIcon: Icon(Icons.checkroom_rounded),
                label: 'Peças',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Notas',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Conta',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDesktopRail(AppSettingsProvider settings, AuthProvider auth) {
    final user = auth.currentUser;

    return Container(
      width: 248,
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: BrandLogo(
                size: 44,
                title: settings.laundryName,
                subtitle: 'Painel Web & Mobile',
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilledButton.icon(
                onPressed: _openNewOrderFlow,
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('Nova Nota'),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: NavigationRail(
                extended: true,
                minExtendedWidth: 248,
                selectedIndex: _selectedIndex,
                onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: Text('Dashboard'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.people_outline_rounded),
                    selectedIcon: Icon(Icons.people_rounded),
                    label: Text('Clientes'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.checkroom_outlined),
                    selectedIcon: Icon(Icons.checkroom_rounded),
                    label: Text('Peças e Preços'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: Text('Notas / Relatórios'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: Text('Conta e API'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.iceCyanSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.iceCyan,
                      foregroundColor: AppTheme.primaryDark,
                      child: Text(
                        user != null && user.name.isNotEmpty
                            ? user.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: _goToSettings,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'Usuário',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                            Text(
                              user?.roleLabel ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sair da conta',
                      visualDensity: VisualDensity.compact,
                      onPressed: _logout,
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppTheme.dangerRed,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
