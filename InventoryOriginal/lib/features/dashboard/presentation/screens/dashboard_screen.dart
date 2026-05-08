import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_list_screen.dart';
import 'package:inventory_ibero/features/user_management/presentation/screens/user_list_screen.dart';
import '../../../../features/auth/presentation/screens/login_screen.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_action_screen.dart';

import 'package:inventory_ibero/features/settings/presentation/screens/settings_screen.dart';
import 'package:inventory_ibero/core/auth/authorization_service.dart';
import 'package:inventory_ibero/core/auth/app_permissions.dart';
import 'dashboard_home_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Listen for logout
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next is AuthInitial) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    final authService = ref.watch(authorizationServiceProvider);
    
    final List<Widget> currentScreens = [];
    final List<BottomNavigationBarItem> navItems = [];

    // Home is always available
    currentScreens.add(const DashboardHomeScreen());
    navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'));

    // Assets
    if (authService.canAny([AppPermissions.assetView, AppPermissions.assetViewOwn, AppPermissions.assetViewTeam])) {
      currentScreens.add(const AssetListScreen());
      navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Assets'));
    }

    // Users
    if (authService.canAny([AppPermissions.userView, AppPermissions.userViewOwn, AppPermissions.userViewTeam])) {
      currentScreens.add(const UserListScreen());
      navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Users'));
    }

    // Assign (Asset Actions)
    if (authService.can(AppPermissions.assetChangeStatus)) {
      currentScreens.add(const AssetActionScreen());
      navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.playlist_add_check), label: 'Actions'));
    }

    // Settings
    final canViewSettings = authService.canAny([
      AppPermissions.categoryView, AppPermissions.unitView, AppPermissions.locationView,
      AppPermissions.buildingView, AppPermissions.levelView, AppPermissions.departmentView,
      AppPermissions.roleAssign, AppPermissions.userViewPermissions,
    ]) || authService.canAll([AppPermissions.assetCreate, AppPermissions.userCreate]);

    if (canViewSettings) {
      currentScreens.add(const SettingsScreen());
      navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'));
    }

    final safeIndex = _selectedIndex >= currentScreens.length ? 0 : _selectedIndex;

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: currentScreens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFFE53935), // Red accent
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
          elevation: 0,
          items: navItems,
        ),
      ),
    );
  }
}
