import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'core/auth/authorization_service.dart';
import 'core/auth/app_permissions.dart';
import 'core/providers/navigator_provider.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/assets/presentation/screens/asset_list_screen.dart';
import 'features/user_management/presentation/screens/user_list_screen.dart';
import 'features/master_data/presentation/screens/master_data_screen.dart';
import 'features/settings/presentation/screens/settings_screen.dart';

class InventoryIberoApp extends ConsumerWidget {
  const InventoryIberoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);

    return MaterialApp(
      navigatorKey: ref.watch(navigatorKeyProvider),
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
      home: _getHome(authService),
      onGenerateRoute: (settings) => _generateRoute(settings, authService),
    );
  }

  Widget _getHome(AuthorizationService authService) {
    if (authService.isAuthenticated) {
      return const DashboardScreen();
    }
    return const LoginScreen();
  }

  Route<dynamic>? _generateRoute(RouteSettings settings, AuthorizationService authService) {
    // 1. Check Authentication
    if (!authService.isAuthenticated) {
      return MaterialPageRoute(builder: (_) => const LoginScreen());
    }

    // 2. Define Routes & Check Permissions
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const DashboardScreen());
      
      case '/assets':
        if (!authService.canAny([AppPermissions.assetView, AppPermissions.assetViewOwn, AppPermissions.assetViewTeam])) {
           return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const AssetListScreen());

      case '/users':
        if (!authService.canAny([AppPermissions.userView, AppPermissions.userViewOwn, AppPermissions.userViewTeam])) {
          return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const UserListScreen());

      case '/master-data':
        if (!authService.canAny([
          AppPermissions.categoryView, AppPermissions.unitView, AppPermissions.locationView,
          AppPermissions.buildingView, AppPermissions.levelView, AppPermissions.departmentView,
        ])) {
          return _accessDeniedRoute();
        }
        return MaterialPageRoute(builder: (_) => const MasterDataScreen());

      case '/settings':
        final canViewSettings = authService.canAny([
          AppPermissions.categoryView, AppPermissions.unitView, AppPermissions.locationView,
          AppPermissions.buildingView, AppPermissions.levelView, AppPermissions.departmentView,
          AppPermissions.roleAssign, AppPermissions.userViewPermissions,
        ]) || authService.canAll([AppPermissions.assetCreate, AppPermissions.userCreate]);
        
        if (!canViewSettings) {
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
