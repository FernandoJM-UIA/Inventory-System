import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/domain/entities/user.dart';
import '../../../assets/domain/entities/asset.dart';
import '../../../assets/domain/entities/asset_history_log.dart';
import '../../../assets/presentation/providers/asset_providers.dart';
import '../../../assets/presentation/controllers/history_controller.dart';
import '../../../assets/presentation/widgets/asset_action_dialog.dart';

class UserDetailsScreen extends ConsumerStatefulWidget {
  final User user;

  const UserDetailsScreen({super.key, required this.user});

  @override
  ConsumerState<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends ConsumerState<UserDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userHistoryControllerProvider.notifier).loadUserHistory(widget.user.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final assetsAsync = ref.watch(userAssetsProvider(widget.user.id));
    final historyState = ref.watch(userHistoryControllerProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: const Text('User Details'),
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          bottom: const TabBar(
            labelColor: Color(0xFFE53935),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFFE53935),
            tabs: [
              Tab(text: 'Current Assignments'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildProfileHeader(widget.user),
            Expanded(
              child: TabBarView(
                children: [
                  // Tab 1: Current Assignments
                  assetsAsync.when(
                    data: (assets) {
                      if (assets.isEmpty) {
                        return _buildEmptyState('No assets currently assigned.');
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: assets.length,
                        itemBuilder: (context, index) {
                          final asset = assets[index];
                          return _UserAssetCard(
                            asset: asset,
                            onReturn: () {
                              showDialog(
                                context: context,
                                builder: (_) => AssetActionDialog(asset: asset),
                              ).then((_) {
                                ref.invalidate(userAssetsProvider(widget.user.id));
                                ref.read(userHistoryControllerProvider.notifier).loadUserHistory(widget.user.id);
                              });
                            },
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(child: Text('Error: $err')),
                  ),

                  // Tab 2: History
                  Builder(
                    builder: (context) {
                      if (historyState is HistoryLoading) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (historyState is HistoryError) {
                        return Center(child: Text('Error: ${historyState.message}'));
                      } else if (historyState is HistoryLoaded) {
                        if (historyState.logs.isEmpty) {
                          return _buildEmptyState('No history found.');
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: historyState.logs.length,
                          itemBuilder: (context, index) {
                            final log = historyState.logs[index];
                            return _UserHistoryItem(log: log);
                          },
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(User user) {
    return Container(
      padding: const EdgeInsets.all(24),
      color: Colors.white,
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.grey[200],
            backgroundImage: user.photoUrl != null
                ? (user.photoUrl!.startsWith('http')
                    ? NetworkImage(user.photoUrl!)
                    : FileImage(File(user.photoUrl!)) as ImageProvider)
                : null,
            child: user.photoUrl == null
                ? const Icon(Icons.person, size: 32, color: Colors.grey)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${user.firstName} ${user.lastName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  user.email,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Badge(
                text: user.role.toString().split('.').last.toUpperCase(),
                color: Colors.blue,
              ),
              const SizedBox(height: 4),
              _Badge(
                text: user.isActive ? 'ACTIVE' : 'INACTIVE',
                color: user.isActive ? Colors.green : Colors.grey,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _UserAssetCard extends StatelessWidget {
  final Asset asset;
  final VoidCallback onReturn;

  const _UserAssetCard({required this.asset, required this.onReturn});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: asset.imageUrl.isNotEmpty
                  ? (asset.imageUrl.startsWith('http')
                      ? Image.network(asset.imageUrl, fit: BoxFit.cover)
                      : Image.file(File(asset.imageUrl), fit: BoxFit.cover))
                  : const Icon(Icons.inventory_2_outlined, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  asset.uiaNumber,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
                if (asset.assignedDate != null)
                  Text(
                    'Assigned: ${DateFormat('MMM d, yyyy').format(asset.assignedDate!)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onReturn,
            icon: const Icon(Icons.published_with_changes, color: Colors.orange),
            tooltip: 'Update Status / Return',
          ),
        ],
      ),
    );
  }
}

class _UserHistoryItem extends StatelessWidget {
  final AssetHistoryLog log;

  const _UserHistoryItem({required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _getActionColor(log.action).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getActionIcon(log.action),
              color: _getActionColor(log.action),
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getActionTitle(log.action),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  log.notes.isNotEmpty ? log.notes : 'No notes',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                DateFormat('MMM d').format(log.timestamp),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              Text(
                DateFormat('h:mm a').format(log.timestamp),
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ],
          ),
        ],
      ),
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
      case AssetAction.assigned: return 'Assigned to User';
      case AssetAction.returned: return 'Returned';
      case AssetAction.maintenance: return 'Maintenance';
      case AssetAction.audit: return 'Audit';
      case AssetAction.updated: return 'Updated';
    }
  }
}

