import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';
import 'services/api_client.dart';
import 'services/settings_storage.dart';
import 'state/app_settings_provider.dart';
import 'state/auth_provider.dart';
import 'state/customers_provider.dart';
import 'state/dashboard_provider.dart';
import 'state/garments_provider.dart';
import 'state/orders_provider.dart';
import 'widgets/brand_logo.dart';

class LavanderiaApp extends StatelessWidget {
  final SettingsStorage storage;
  final ApiClient apiClient;

  const LavanderiaApp({
    super.key,
    required this.storage,
    required this.apiClient,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppSettingsProvider(storage: storage, apiClient: apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(storage: storage, apiClient: apiClient)..initialize(),
        ),
        ChangeNotifierProvider(create: (_) => CustomersProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => GarmentsProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => OrdersProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => DashboardProvider(apiClient)),
      ],
      child: Consumer2<AppSettingsProvider, AuthProvider>(
        builder: (context, settings, auth, _) {
          return MaterialApp(
            title: settings.laundryName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildLightTheme(),
            home: switch (auth.state) {
              AuthLifecycleState.initializing => _SplashLoadingScreen(
                  laundryName: settings.laundryName,
                ),
              AuthLifecycleState.unauthenticated => const LoginScreen(),
              AuthLifecycleState.authenticated => const HomeShell(),
            },
          );
        },
      ),
    );
  }
}

class _SplashLoadingScreen extends StatelessWidget {
  final String laundryName;

  const _SplashLoadingScreen({required this.laundryName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.iceCyanSoft,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(
              size: 72,
              title: laundryName,
              subtitle: 'Verificando sessão...',
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: AppTheme.primaryTeal),
          ],
        ),
      ),
    );
  }
}
