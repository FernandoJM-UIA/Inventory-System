import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../units/presentation/screens/unit_list_screen.dart';
import '../../locations/presentation/screens/location_list_screen.dart';
import '../../sections/presentation/screens/section_list_screen.dart';
import '../../categories/presentation/screens/asset_category_list_screen.dart';
import '../../../presentation/widgets/configuration_card.dart';
import '../../../../../core/auth/authorization_service.dart';
import '../../../../../core/auth/app_permissions.dart';

class AssetSettingsScreen extends ConsumerWidget {
  const AssetSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authorizationServiceProvider);

    final List<Widget> cards = [];

    if (authService.can(AppPermissions.unitView)) {
      cards.add(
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
      );
      cards.add(const SizedBox(height: 12));
    }

    if (authService.can(AppPermissions.locationView)) {
      cards.add(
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
      );
      cards.add(const SizedBox(height: 12));
    }

    if (authService.can(AppPermissions.sectionView)) {
      cards.add(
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
      );
      cards.add(const SizedBox(height: 12));
    }

    if (authService.can(AppPermissions.categoryView)) {
      cards.add(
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
      );
    }

    // Clean up trailing SizedBox
    if (cards.isNotEmpty && cards.last is SizedBox) {
      cards.removeLast();
    }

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

