import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/auth/presentation/controllers/auth_controller.dart';
import 'package:inventory_ibero/features/auth/presentation/providers/auth_providers.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';

import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/entities/scan_result.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_details_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_form_screen.dart';
import 'package:inventory_ibero/features/dashboard/presentation/widgets/dashboard_activity_item.dart';

import 'package:inventory_ibero/core/auth/authorization_service.dart';
import 'package:inventory_ibero/core/auth/app_permissions.dart';

import '../controllers/dashboard_controller_provider.dart';
import '../controllers/dashboard_state.dart';

class DashboardHomeScreen extends ConsumerStatefulWidget {
  const DashboardHomeScreen({super.key});

  @override
  ConsumerState<DashboardHomeScreen> createState() => _DashboardHomeScreenState();
}

class _DashboardHomeScreenState extends ConsumerState<DashboardHomeScreen> {
  List<AssetHistoryLog> _recentHistory = [];
  bool _historyLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRecentHistory());
  }

  Future<void> _loadRecentHistory() async {
    try {
      final dataSource = ref.read(dashboardApiDataSourceProvider);
      final history = await dataSource.getRecentActivity(limit: 8);
      if (mounted) {
        setState(() {
          _recentHistory = history;
          _historyLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _historyLoading = false);
    }
  }

  Future<void> _refresh() async {
    setState(() => _historyLoading = true);
    await ref.read(authorizationServiceProvider).refreshPermissions();
    await ref.read(dashboardControllerProvider.notifier).loadOverview();
    await _loadRecentHistory();
  }

  void _showSettingsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_outline, color: Colors.black87),
              ),
              title: const Text('Edit Profile'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edit Profile coming soon')),
                );
              },
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.logout, color: Color(0xFFE53935)),
              ),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Color(0xFFE53935),
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _showLogoutDialog();
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authControllerProvider.notifier).logout();
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleScan() async {
    final scanner = ref.read(scannerServiceProvider);
    final code = await scanner.scanBarcode(context);

    if (code == null || !mounted) return;

    // Show a brief loading indicator while the backend resolves the asset
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 18, height: 18,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Looking up asset...'),
          ],
        ),
        duration: Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );

    final result = await ref.read(assetControllerProvider.notifier).scanAsset(code);

    if (!mounted) return;

    // Dismiss the loading snackbar
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    switch (result.status) {
      case ScanStatus.authorized:
        // Navigate directly to the full Asset Details screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssetDetailsScreen(asset: result.asset!),
          ),
        );
        break;

      case ScanStatus.restricted:
        _showRestrictedAccessDialog(result.message);
        break;

      case ScanStatus.notFound:
        _showAssetNotFoundDialog(code, result.message);
        break;
    }
  }

  Future<void> _showRestrictedAccessDialog(String message) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Colors.grey),
              SizedBox(width: 8),
              Text('Restricted Access'),
            ],
          ),
          content: Text('$message\n\nYou do not have permission to view this asset.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Scan Another'),
              onPressed: () {
                Navigator.of(context).pop();
                _handleScan();
              },
            ),
            TextButton(
              child: const Text('Close'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAssetNotFoundDialog(String code, String message) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: Color(0xFFE53935)),
              SizedBox(width: 8),
              Text('Asset Not Found'),
            ],
          ),
          content: Text('$message\n\nCode: $code'),
          actions: <Widget>[
            TextButton(
              child: const Text('Scan Again'),
              onPressed: () {
                Navigator.of(context).pop();
                _handleScan();
              },
            ),
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            if (ref.read(authorizationServiceProvider).can(AppPermissions.assetCreate))
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935)),
                child: const Text('Add Asset'),
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AssetFormScreen(initialUiaNumber: code),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── Backend-driven metrics ─────────────────────────────────────────────
    final dashState = ref.watch(dashboardControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(user),
                const SizedBox(height: 24),
                Text(
                  "Overview",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                ),
                const SizedBox(height: 16),
                _buildStatsGrid(dashState),
                const SizedBox(height: 24),
                _buildQuickScanCard(),
                const SizedBox(height: 24),
                Text(
                  "Recent Activity",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                ),
                const SizedBox(height: 16),
                _buildRecentActivityList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(user) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Hello, ${user?.firstName ?? 'Admin'}",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              "Welcome back to Inventory",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () => _showSettingsModal(context),
          child: Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey[200],
                backgroundImage: user?.photoUrl != null
                    ? NetworkImage(user!.photoUrl!)
                    : null,
                child: user?.photoUrl == null
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(DashboardState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return Center(
        child: Text(state.errorMessage!, style: const TextStyle(color: Colors.red)),
      );
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: [
        _StatCard(
          title: "Total Assets",
          value: "${state.totalAssets}",
          icon: Icons.inventory_2,
          color: Colors.blue,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Assigned",
          value: "${state.assignedAssets}",
          icon: Icons.person,
          color: Colors.green,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Available",
          value: "${state.availableAssets}",
          icon: Icons.check_circle,
          color: Colors.orange,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Maintenance",
          value: "${state.maintenanceAssets}",
          icon: Icons.build,
          color: const Color(0xFFE53935),
          backgroundColor: Colors.white,
          isAlert: state.maintenanceAssets > 0,
          onTap: () {},
        ),
        _StatCard(
          title: "Total Users",
          value: "${state.totalUsers}",
          icon: Icons.people,
          color: Colors.purple,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Ops Today",
          value: "${state.operationsToday}",
          icon: Icons.flash_on,
          color: Colors.teal,
          backgroundColor: Colors.white,
        ),
      ],
    );
  }

  Widget _buildQuickScanCard() {
    return GestureDetector(
      onTap: _handleScan,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE53935), Color(0xFFFF5252)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE53935).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Quick Scan",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Scan asset QR code for details",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityList() {
    if (_historyLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recentHistory.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'No recent activity.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      children: _recentHistory.map((log) {
        return DashboardActivityItem(log: log);
      }).toList(),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final bool isAlert;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.backgroundColor,
    this.isAlert = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: isAlert
              ? Border.all(color: color.withValues(alpha: 0.3), width: 1)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isAlert ? color : Colors.black87,
                          ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
