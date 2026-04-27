import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/core/utils/date_formatter.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_history_log.dart';
import '../providers/asset_providers.dart';
import '../controllers/history_controller.dart';
import 'asset_history_details_screen.dart';
import 'add_asset_history_screen.dart';
import 'package:inventory_ibero/features/assets/presentation/utils/history_visual_mapper.dart';
import 'package:inventory_ibero/features/user_management/presentation/providers/user_providers.dart';
import 'package:inventory_ibero/features/user_management/presentation/controllers/user_controller.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

class AssetHistoryListScreen extends ConsumerStatefulWidget {
  final Asset asset;

  const AssetHistoryListScreen({super.key, required this.asset});

  @override
  ConsumerState<AssetHistoryListScreen> createState() => _AssetHistoryListScreenState();
}

class _AssetHistoryListScreenState extends ConsumerState<AssetHistoryListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(historyControllerProvider.notifier).loadHistory(widget.asset.id);
      ref.read(userControllerProvider.notifier).loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(historyControllerProvider);
    final userState = ref.watch(userControllerProvider);
    final users = userState is UserLoaded ? userState.users : <User>[];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Asset History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Premium Summary Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: widget.asset.imageUrl.isNotEmpty
                          ? (widget.asset.imageUrl.startsWith('http')
                              ? Image.network(
                                  widget.asset.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                )
                              : Image.file(
                                  File(widget.asset.imageUrl),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                ))
                          : const Icon(Icons.inventory_2, color: Colors.grey),
                    ),
                  ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.asset.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'UIA: ${widget.asset.uiaNumber}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(widget.asset.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _getStatusColor(widget.asset.status).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    widget.asset.status.toString().split('.').last.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(widget.asset.status),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Timeline
          Expanded(
            child: Builder(
              builder: (context) {
                if (historyState is HistoryLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (historyState is HistoryError) {
                  return Center(child: Text('Error: ${historyState.message}'));
                } else if (historyState is HistoryLoaded) {
                  if (historyState.logs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          Text(
                            'No history found',
                            style: TextStyle(color: Colors.grey[500], fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: historyState.logs.length,
                    itemBuilder: (context, index) {
                      final log = historyState.logs[index];
                      return _TimelineItem(
                        log: log,
                        users: users,
                        isFirst: index == 0,
                        isLast: index == historyState.logs.length - 1,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AssetHistoryDetailsScreen(log: log),
                            ),
                          );
                        },
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddAssetHistoryScreen(assetId: widget.asset.id),
            ),
          );
        },
        backgroundColor: const Color(0xFFE53935),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Color _getStatusColor(AssetStatus status) {
    switch (status) {
      case AssetStatus.available:
        return Colors.green;
      case AssetStatus.assigned:
        return Colors.blue;
      case AssetStatus.maintenance:
        return Colors.orange;
      case AssetStatus.lost:
        return Colors.deepOrange;
      case AssetStatus.writtenOff:
        return Colors.red;
    }
  }
}

class _TimelineItem extends StatelessWidget {
  final AssetHistoryLog log;
  final List<User> users;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  const _TimelineItem({
    required this.log,
    required this.users,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Date Column
          SizedBox(
            width: 70,
            child: Padding(
              padding: const EdgeInsets.only(top: 0, right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    DateFormatter.formatShortDate(log.timestamp),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    DateFormatter.formatYear(log.timestamp),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormatter.formatTime(log.timestamp),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Timeline Line & Node
          Column(
            children: [
              Container(
                width: 2,
                height: 20,
                color: isFirst ? Colors.transparent : Colors.grey[300],
              ),
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _getActionColor(log),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _getActionColor(log).withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : Colors.grey[300],
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          
          // Event Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.all(16),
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
                    border: Border.all(color: Colors.grey[100]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getActionIcon(log),
                            size: 18,
                            color: _getActionColor(log),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getActionTitle(log),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.grey[800],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (log.description ?? log.notes).isNotEmpty ? (log.description ?? log.notes) : 'Activity recorded',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          height: 1.4,
                          fontWeight: log.description != null ? FontWeight.w500 : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (log.headerTitle != null && log.notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          log.notes,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.grey[200],
                            child: Icon(Icons.person, size: 12, color: Colors.grey[500]),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getUserName(log.performedByUserId, log.authorName),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (_getUserEmail(log.performedByUserId).isNotEmpty) ...[
                             const SizedBox(width: 4),
                             Text(
                              '(${_getUserEmail(log.performedByUserId)})',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getActionColor(AssetHistoryLog log) {
    return HistoryVisualMapper.getColor(log);
  }

  IconData _getActionIcon(AssetHistoryLog log) {
    return HistoryVisualMapper.getIcon(log);
  }

  String _getActionTitle(AssetHistoryLog log) {
    if (log.headerTitle != null) return log.headerTitle!;
    
    switch (log.action) {
      case AssetAction.created:
        return 'Asset Created';
      case AssetAction.assigned:
        final targetUser = users.where((u) => u.id == log.targetUserId).firstOrNull;
        return targetUser != null ? 'Assigned to ${targetUser.firstName} ${targetUser.lastName}' : 'Assigned to User';
      case AssetAction.returned:
        return 'Returned to Inventory';
      case AssetAction.maintenance:
        return 'Maintenance';
      case AssetAction.audit:
        return 'Audit Completed';
      case AssetAction.updated:
        return 'Asset Updated';
    }
  }

  String _getUserName(String userId, String? authorName) {
    if (authorName != null && authorName.isNotEmpty) return authorName;
    final user = users.where((u) => u.id == userId).firstOrNull;
    return user != null ? '${user.firstName} ${user.lastName}' : userId;
  }

  String _getUserEmail(String userId) {
    final user = users.where((u) => u.id == userId).firstOrNull;
    return user?.email ?? '';
  }
}
