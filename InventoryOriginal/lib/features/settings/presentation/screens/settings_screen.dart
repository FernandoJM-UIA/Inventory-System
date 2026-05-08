import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assets/presentation/screens/asset_settings_screen.dart';
import '../../users/presentation/screens/user_settings_screen.dart';
import '../../roles_permissions/presentation/screens/roles_permissions_screen.dart';
import '../../data_management/presentation/screens/data_management_screen.dart';
import '../widgets/configuration_card.dart';

import 'package:inventory_ibero/core/auth/authorization_service.dart';
import 'package:inventory_ibero/core/auth/app_permissions.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);

    final canViewAssets = authService.canAny([
      AppPermissions.categoryView,
      AppPermissions.unitView,
      AppPermissions.locationView,
    ]);

    final canViewUsers = authService.canAny([
      AppPermissions.departmentView,
      AppPermissions.buildingView,
      AppPermissions.levelView,
    ]);

    final canManageRoles = authService.canAny([
      AppPermissions.roleAssign,
      AppPermissions.userViewPermissions,
    ]);

    final canManageData = authService.canAll([
      AppPermissions.assetCreate,
      AppPermissions.userCreate,
    ]) || authService.isAdmin;

    final List<Widget> sections = [];

    if (canViewAssets) {
      sections.add(ConfigurationCard(
        title: 'Assets',
        subtitle: 'Units, Locations, Sections, Categories',
        icon: Icons.inventory_2,
        iconColor: Colors.blue,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssetSettingsScreen()),
          );
        },
      ));
      sections.add(const SizedBox(height: 2));
    }

    if (canViewUsers) {
      sections.add(ConfigurationCard(
        title: 'Users',
        subtitle: 'Departments, Buildings, Levels',
        icon: Icons.people,
        iconColor: Colors.indigo,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UserSettingsScreen()),
          );
        },
      ));
      sections.add(const SizedBox(height: 2));
    }

    if (canManageRoles) {
      sections.add(ConfigurationCard(
        title: 'Roles & Permissions',
        subtitle: 'Manage user roles and access',
        icon: Icons.security,
        iconColor: Colors.red,
        onTap: () {
           Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RolesPermissionsScreen()),
          );
        },
      ));
      sections.add(const SizedBox(height: 2));
    }

    if (canManageData) {
      sections.add(ConfigurationCard(
        title: 'Data Management',
        subtitle: 'Import users, assets, assignments',
        icon: Icons.analytics,
        iconColor: Colors.purple,
        onTap: () {
           Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DataManagementScreen()),
          );
        },
      ));
    }

    // Remove the last SizedBox if sections is not empty and ends with a SizedBox
    if (sections.isNotEmpty && sections.last is SizedBox) {
      sections.removeLast();
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        automaticallyImplyLeading: false,
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: sections.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings_outlined, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    "No settings available.",
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => authService.refreshPermissions(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: sections,
              ),
            ),
    );
  }
}
