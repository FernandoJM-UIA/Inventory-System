import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_list_screen.dart';
import 'package:inventory_ibero/features/user_management/presentation/screens/user_list_screen.dart';
import '../../../../features/auth/presentation/screens/login_screen.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../../features/auth/domain/entities/user.dart';

import 'package:inventory_ibero/features/assets/presentation/screens/asset_assignment_screen.dart';

import 'package:inventory_ibero/features/settings/presentation/screens/settings_screen.dart';
import 'dashboard_home_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  List<Widget> get _allScreens => [
    const DashboardHomeScreen(),
    const AssetListScreen(), // Removed ValueKey/SearchQuery dependency for now to simplify
    const UserListScreen(),
    const AssetAssignmentScreen(),
    const SettingsScreen(),
  ];

  Future<void> _onItemTapped(int index, bool isGuest) async {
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

    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    final isGuest = authState is! AuthAuthenticated;
    
    // Define dynamic screens based on permissions
    final List<Widget> currentScreens = [
      const DashboardHomeScreen(),
      const AssetListScreen(),
    ];
    
    final List<BottomNavigationBarItem> navItems = [
      const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
      const BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Assets'),
    ];

    if (!isGuest && user != null) {
      if (user.effectivePermissions.contains('user.view')) {
        currentScreens.add(const UserListScreen());
        navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Users'));
      }
      if (user.effectivePermissions.contains('assign_asset')) {
        currentScreens.add(const AssetAssignmentScreen());
        navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.playlist_add_check), label: 'Assign'));
      }
      if (user.effectivePermissions.contains('settings.view')) {
        currentScreens.add(const SettingsScreen());
        navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'));
      }
    }

    // Safeguard selectedIndex
    final safeIndex = _selectedIndex < currentScreens.length ? _selectedIndex : 0;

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
          onTap: (index) {
             if (index != _selectedIndex && index < currentScreens.length) {
               setState(() {
                 _selectedIndex = index;
               });
             }
          },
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
