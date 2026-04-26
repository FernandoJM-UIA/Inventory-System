import 'package:flutter/material.dart';
import '../../units/presentation/screens/unit_list_screen.dart';
import '../../locations/presentation/screens/location_list_screen.dart';
import '../../sections/presentation/screens/section_list_screen.dart';
import '../../categories/presentation/screens/asset_category_list_screen.dart';
import '../../../presentation/widgets/configuration_card.dart';

class AssetSettingsScreen extends StatelessWidget {
  const AssetSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50], 
      appBar: AppBar(
        title: const Text('Assets Configuration'),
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
            title: 'Units of Measure',
            subtitle: 'Manage measurement units',
            icon: Icons.scale,
            iconColor: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UnitListScreen()),
            ),
          ),
          const SizedBox(height: 1),
          ConfigurationCard(
            title: 'Locations',
            subtitle: 'Manage warehouse locations',
            icon: Icons.location_on,
            iconColor: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LocationListScreen()),
            ),
          ),
          const SizedBox(height: 1),
          ConfigurationCard(
            title: 'Sections',
            subtitle: 'Manage inventory sections',
            icon: Icons.grid_view,
            iconColor: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SectionListScreen()),
            ),
          ),
          const SizedBox(height: 1),
          ConfigurationCard(
            title: 'Asset Categories',
            subtitle: 'Manage asset types',
            icon: Icons.category,
            iconColor: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AssetCategoryListScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
