import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset.dart';
import '../providers/asset_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import 'package:inventory_ibero/core/presentation/services/notification_service.dart';
import '../widgets/asset_card.dart';
import 'asset_details_screen.dart';

class EmployeePortalScreen extends ConsumerStatefulWidget {
  const EmployeePortalScreen({super.key});

  @override
  ConsumerState<EmployeePortalScreen> createState() => _EmployeePortalScreenState();
}

class _EmployeePortalScreenState extends ConsumerState<EmployeePortalScreen> {
  Future<List<Asset>>? _myAssetsFuture;

  @override
  void initState() {
    super.initState();
    _loadMyAssets();
  }

  void _loadMyAssets() {
    final authState = ref.read(authControllerProvider);
    if (authState is AuthAuthenticated) {
      setState(() {
        _myAssetsFuture = ref.read(assetRepositoryProvider).getAssetsByUserId(authState.user.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Equipment'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMyAssets,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authControllerProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Please log in'))
          : FutureBuilder<List<Asset>>(
              future: _myAssetsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No assets assigned to you.',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                final assets = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: assets.length,
                  itemBuilder: (context, index) {
                    final asset = assets[index];
                    return AssetCard(
                      asset: asset,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AssetDetailsScreen(asset: asset),
                          ),
                        );
                      },
                      onEdit: () {
                         // Employees can't edit, but we need to pass the callback.
                         // Maybe show a snackbar or just do nothing.
                         ref.read(notificationServiceProvider).info('Editing is restricted to Admins');
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}
