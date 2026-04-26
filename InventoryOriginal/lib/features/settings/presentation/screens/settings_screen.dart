import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../assets/presentation/screens/asset_settings_screen.dart';
import '../../users/presentation/screens/user_settings_screen.dart';
import '../../roles_permissions/presentation/screens/roles_permissions_screen.dart';
import '../../data_management/presentation/screens/data_management_screen.dart';
import '../widgets/configuration_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ConfigurationCard(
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
          ),
          const SizedBox(height: 2),
          ConfigurationCard(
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
          ),
          const SizedBox(height: 2),
          ConfigurationCard(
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
          ),
          const SizedBox(height: 2),
          ConfigurationCard(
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
          ),
        ],
      ),
    );
  }
}
