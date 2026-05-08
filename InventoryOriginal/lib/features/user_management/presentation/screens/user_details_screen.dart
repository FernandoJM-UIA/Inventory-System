import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/domain/entities/user.dart';
import '../../../assets/domain/entities/asset.dart';
import '../../../assets/domain/entities/asset_history_log.dart';
import '../../../assets/presentation/widgets/asset_action_dialog.dart';
import '../../../assets/presentation/utils/history_visual_mapper.dart';
import '../providers/user_providers.dart';
import '../../../../core/auth/app_permissions.dart';
import '../../../../core/presentation/widgets/permission_gate.dart';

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
      ref.read(userDetailsControllerProvider(widget.user.id).notifier).loadDetails(widget.user.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final detailsState = ref.watch(userDetailsControllerProvider(widget.user.id));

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
                  Builder(
                    builder: (context) {
                      if (detailsState.isLoading && detailsState.currentAssignments.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (detailsState.error != null && detailsState.currentAssignments.isEmpty) {
                        return Center(child: Text('Error: ${detailsState.error}'));
                      } else if (detailsState.currentAssignments.isEmpty) {
                        return _buildEmptyState('No assets currently assigned.');
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: detailsState.currentAssignments.length,
                        itemBuilder: (context, index) {
                          final asset = detailsState.currentAssignments[index];
                          return _UserAssetCard(
                            asset: asset,
                            onReturn: () {
                              showDialog(
                                context: context,
                                builder: (_) => AssetActionDialog(asset: asset),
                              ).then((_) {
                                ref.read(userDetailsControllerProvider(widget.user.id).notifier).loadDetails(widget.user.id);
                              });
                            },
                          );
                        },
                      );
                    },
                  ),

                  // Tab 2: History
                  Builder(
                    builder: (context) {
                      if (detailsState.isLoading && detailsState.history.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (detailsState.error != null && detailsState.history.isEmpty) {
                        return Center(child: Text('Error: ${detailsState.error}'));
                      } else if (detailsState.history.isEmpty) {
                        return _buildEmptyState('No history found.');
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: detailsState.history.length,
                        itemBuilder: (context, index) {
                          final log = detailsState.history[index];
                          return _UserHistoryItem(log: log);
                        },
                      );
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
          PermissionGate(
            permissions: const [AppPermissions.assetChangeStatus],
            child: IconButton(
              onPressed: onReturn,
              icon: const Icon(Icons.published_with_changes, color: Colors.orange),
              tooltip: 'Update Status / Return',
            ),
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
    final title = HistoryVisualMapper.getTitle(log);
    final color = HistoryVisualMapper.getColor(log);
    final icon = HistoryVisualMapper.getIcon(log);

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
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  log.assetName ?? 'Inventory Item',
                  style: TextStyle(
                    color: Colors.blueGrey[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  log.description ?? '',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (log.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.notes,
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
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
}

