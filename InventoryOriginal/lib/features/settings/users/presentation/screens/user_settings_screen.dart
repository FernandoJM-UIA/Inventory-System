import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../settings/presentation/widgets/configuration_card.dart';
import '../../departments/presentation/screens/department_list_screen.dart';
import '../../buildings/presentation/screens/building_list_screen.dart';
import '../../levels/presentation/screens/level_list_screen.dart';
import '../../../../../core/auth/authorization_service.dart';
import '../../../../../core/auth/app_permissions.dart';

class UserSettingsScreen extends ConsumerWidget {
  const UserSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);

    final List<Widget> cards = [];

    if (authService.can(AppPermissions.departmentView)) {
      cards.add(
        ConfigurationCard(
          title: 'Departments',
          subtitle: 'Manage organizational departments',
          icon: Icons.business,
          iconColor: Colors.blue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DepartmentListScreen()),
          ),
        ),
      );
      cards.add(const SizedBox(height: 12));
    }

    if (authService.can(AppPermissions.buildingView)) {
      cards.add(
        ConfigurationCard(
          title: 'Buildings',
          subtitle: 'Manage physical locations/offices',
          icon: Icons.location_city,
          iconColor: Colors.orange,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BuildingListScreen()),
          ),
        ),
      );
      cards.add(const SizedBox(height: 12));
    }

    if (authService.can(AppPermissions.levelView)) {
      cards.add(
        ConfigurationCard(
          title: 'Levels',
          subtitle: 'Manage employee seniority/ranks',
          icon: Icons.layers,
          iconColor: Colors.teal,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LevelListScreen()),
          ),
        ),
      );
    }

    // Clean up trailing SizedBox
    if (cards.isNotEmpty && cards.last is SizedBox) {
      cards.removeLast();
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('User Configuration'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: cards.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    "No configuration access.",
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: cards,
            ),
    );
  }
}

