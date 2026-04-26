import 'package:flutter/material.dart';
import '../../../../settings/presentation/widgets/configuration_card.dart';
import '../../departments/presentation/screens/department_list_screen.dart';
import '../../buildings/presentation/screens/building_list_screen.dart';
import '../../levels/presentation/screens/level_list_screen.dart';

class UserSettingsScreen extends StatelessWidget {
  const UserSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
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
        ],
      ),
    );
  }
}
