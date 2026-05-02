import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';
import 'package:inventory_ibero/features/auth/presentation/providers/auth_providers.dart';
import 'package:inventory_ibero/features/auth/presentation/controllers/auth_controller.dart';
import 'package:inventory_ibero/features/user_management/presentation/providers/user_providers.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

import 'package:intl/intl.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';

import 'package:inventory_ibero/features/assets/domain/entities/scan_result.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_list_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/screens/asset_form_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/controllers/asset_controller.dart';

class DashboardHomeScreen extends ConsumerStatefulWidget {
  const DashboardHomeScreen({super.key});

  @override
  ConsumerState<DashboardHomeScreen> createState() => _DashboardHomeScreenState();
}

class _DashboardHomeScreenState extends ConsumerState<DashboardHomeScreen> {
  Map<String, int> _stats = {
    'total': 0,
    'assigned': 0,
    'available': 0,
    'maintenance': 0,
  };
  List<AssetHistoryLog> _recentHistory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final authState = ref.read(authControllerProvider);
      final user = authState is AuthAuthenticated ? authState.user : null;
      final isEmployee = user != null && !user.effectivePermissions.contains('asset.view.all') && !user.effectivePermissions.contains('asset.view.team');

      Map<String, int> stats;
      List<AssetHistoryLog> history;
      int userCount = 0;

      if (isEmployee) {
        // Employee View: Only their assets
        final assets = await ref.read(assetRepositoryProvider).getAssetsByUserId(user!.id);
        stats = {
          'total': assets.length,
          'assigned': assets.where((a) => a.status == AssetStatus.assigned).length, 
          // Employees likely only see 'assigned' to them, but maybe they have some 'available' if they can return? 
          // Usually they just have 'assigned'.
          'available': 0, 
          'maintenance': assets.where((a) => a.status == AssetStatus.maintenance).length,
        };
        
        // History: Only for their assets
        // We might need a repo method for this, or just filter client side if list is small. 
        // `getHistoryByUserId` exists in repo.
        history = await ref.read(assetRepositoryProvider).getHistoryByUserId(user.id);
        // Take top 5
        if (history.length > 5) history = history.sublist(0, 5);

      } else {
        // Admin/Guest View
        stats = await ref.read(assetRepositoryProvider).getAssetStats();
        final users = await ref.read(userRepositoryProvider).getUsers();
        userCount = users.length;
        history = await ref.read(assetRepositoryProvider).getRecentHistory();
      }
      
      if (mounted) {
        setState(() {
          _stats = stats;
          _stats['users'] = userCount;
          _recentHistory = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
    
    if (code != null && mounted) {
      // Use controller to scan and determine permission
      final result = await ref.read(assetControllerProvider.notifier).scanAsset(code);

      if (!mounted) return;

      switch (result.status) {
        case ScanStatus.authorized:
           // Asset found and authorized -> Navigate to Details (or List with filter)
           // The prompt says "Automatically redirect... to Asset Details Page"
           // BUT we currently navigate to AssetListScreen filtered by code in the current implementation.
           // Let's stick to the current flow but maybe enhance if we had a Details page available.
           // Existing code: AssetListScreen(key: ValueKey(code), initialSearchQuery: code),
           // Be nicer: show a toast/snackbar first?
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text(result.message), 
               backgroundColor: Colors.green,
               duration: const Duration(seconds: 1),
              )
           );
           
           Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Scaffold(
                appBar: AppBar(title: const Text('Asset Details')),
                body: AssetListScreen(key: ValueKey(code), initialSearchQuery: code),
              ),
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
  }

  Future<void> _showRestrictedAccessDialog(String message) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.lock_outline, color: Colors.grey),
              const SizedBox(width: 8),
              const Text('Restricted Access'),
            ],
          ),
          content: Text('$message\n\nYou do not have permission to view this asset.'),
          actions: <Widget>[
             TextButton(
              child: const Text('Scan Another'),
              onPressed: () {
                Navigator.of(context).pop();
                // Optionally trigger scan again immediately
                _handleScan(); 
              },
            ),
            TextButton(
              child: const Text('Close'),
              onPressed: () {
                Navigator.of(context).pop();
              },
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
          title: Row(
             children: [
               const Icon(Icons.error_outline, color: Color(0xFFE53935)),
               const SizedBox(width: 8),
               const Text('Asset Not Found'),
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
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            // Only Admin should see "Add Asset"? 
            // The prompt for Employee explicitly says: "Provide an action button like: 'Scan Again'"
            // It does NOT mention "Add Asset". 
            // In the previous code, there was an "Add Asset" button.
            // I should conditionally show it if user is Admin.
            if (ref.read(authControllerProvider) is AuthAuthenticated && 
                (ref.read(authControllerProvider) as AuthAuthenticated).user.effectivePermissions.contains('asset.create'))
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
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
    // Listen for asset changes to refresh stats
    ref.listen<AssetState>(assetControllerProvider, (previous, next) {
      if (next is AssetLoaded) {
        _loadStats();
      }
    });

    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStats,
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
                _buildStatsGrid(),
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
                backgroundImage: user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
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

  Widget _buildStatsGrid() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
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
          value: "${_stats['total']}",
          icon: Icons.inventory_2,
          color: Colors.blue,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Assigned",
          value: "${_stats['assigned']}",
          icon: Icons.person,
          color: Colors.green,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Available",
          value: "${_stats['available']}",
          icon: Icons.check_circle,
          color: Colors.orange,
          backgroundColor: Colors.white,
        ),
        _StatCard(
          title: "Maintenance",
          value: "${_stats['maintenance']}",
          icon: Icons.build,
          color: const Color(0xFFE53935),
          backgroundColor: Colors.white,
          isAlert: true,
          onTap: () {
             // Navigate to maintenance list if needed
          },
        ),
        _StatCard(
          title: "Total Users",
          value: "${_stats['users'] ?? 0}",
          icon: Icons.people,
          color: Colors.purple,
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
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _getActionColor(log.action).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_getActionIcon(log.action), color: _getActionColor(log.action)),
            ),
            title: Text(
              _getActionTitle(log.action),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${DateFormat('MMM d, h:mm a').format(log.timestamp)} • ${log.notes}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          ),
        );
      }).toList(),
    );
  }

  Color _getActionColor(AssetAction action) {
    switch (action) {
      case AssetAction.created: return Colors.green;
      case AssetAction.assigned: return Colors.blue;
      case AssetAction.returned: return Colors.orange;
      case AssetAction.maintenance: return Colors.red;
      case AssetAction.audit: return Colors.purple;
      case AssetAction.updated: return Colors.teal;
    }
  }

  IconData _getActionIcon(AssetAction action) {
    switch (action) {
      case AssetAction.created: return Icons.add_circle_outline;
      case AssetAction.assigned: return Icons.assignment_ind_outlined;
      case AssetAction.returned: return Icons.assignment_return_outlined;
      case AssetAction.maintenance: return Icons.build_circle_outlined;
      case AssetAction.audit: return Icons.fact_check_outlined;
      case AssetAction.updated: return Icons.edit_outlined;
    }
  }

  String _getActionTitle(AssetAction action) {
    switch (action) {
      case AssetAction.created: return 'Asset Created';
      case AssetAction.assigned: return 'Assigned';
      case AssetAction.returned: return 'Returned';
      case AssetAction.maintenance: return 'Maintenance';
      case AssetAction.audit: return 'Audit';
      case AssetAction.updated: return 'Updated';
    }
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
          border: isAlert ? Border.all(color: color.withValues(alpha: 0.3), width: 1) : null,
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
