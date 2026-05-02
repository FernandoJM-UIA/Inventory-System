import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/domain/entities/user.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/assets/presentation/screens/asset_list_screen.dart';
import 'features/user_management/presentation/screens/user_list_screen.dart';
import 'features/master_data/presentation/screens/master_data_screen.dart';
import 'features/settings/presentation/screens/settings_screen.dart';

class InventoryIberoApp extends ConsumerWidget {
  const InventoryIberoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: "Inventory Ibero",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.red,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
      ),
      home: _getHome(authState),
      onGenerateRoute: (settings) => _generateRoute(settings, authState),
    );
  }

  Widget _getHome(AuthState state) {
    if (state is AuthAuthenticated) {
      return const DashboardScreen();
    }
    return const LoginScreen();
  }

  Route<dynamic>? _generateRoute(RouteSettings settings, AuthState authState) {
    // 1. Check Authentication
    if (authState is! AuthAuthenticated) {
      return MaterialPageRoute(builder: (_) => const LoginScreen());
    }

    final user = authState.user;

    // 2. Define Routes & Check Roles
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const DashboardScreen());
      
      case '/assets':
        return MaterialPageRoute(builder: (_) => const AssetListScreen());

      case '/users':
        if (!user.effectivePermissions.contains('user.view')) {
          return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const UserListScreen());

      case '/master-data':
        if (!user.effectivePermissions.contains('master_data.view')) {
          return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const MasterDataScreen());

      case '/settings':
        if (!user.effectivePermissions.contains('settings.view')) {
          return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const SettingsScreen());

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }

  Route<dynamic> _accessDeniedRoute() {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text("Access Denied")),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text("You do not have permission to view this page."),
            ],
          ),
        ),
      ),
    );
  }
}
