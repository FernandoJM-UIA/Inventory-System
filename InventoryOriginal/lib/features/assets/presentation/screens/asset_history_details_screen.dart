import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/asset_history_log.dart';
import '../../../user_management/presentation/providers/user_providers.dart';
import '../../../auth/domain/entities/user.dart';

class AssetHistoryDetailsScreen extends ConsumerWidget {
  final AssetHistoryLog log;

  const AssetHistoryDetailsScreen({super.key, required this.log});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final performedByUserAsync = ref.watch(userProvider(log.performedByUserId));
    final targetUserAsync = log.targetUserId != null 
        ? ref.watch(userProvider(log.targetUserId!)) 
        : null;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Log Details',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Date & Time Header
            Column(
              children: [
                Text(
                  DateFormat('MMM d, yyyy').format(log.timestamp),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('h:mm a').format(log.timestamp),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Main Event Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _getActionColor(log.action).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getActionIcon(log.action),
                      size: 32,
                      color: _getActionColor(log.action),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _getActionTitle(log.action),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Text(
                    log.notes.isNotEmpty ? log.notes : 'No additional notes provided.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Performed By Section
            _buildUserSection(
              context,
              label: 'PERFORMED BY',
              userAsync: performedByUserAsync,
              userId: log.performedByUserId,
              icon: Icons.person,
              iconColor: Colors.blue,
            ),

            // Affected User Section (if applicable)
            if (log.targetUserId != null) ...[
              const SizedBox(height: 24),
              _buildUserSection(
                context,
                label: 'AFFECTED USER',
                userAsync: targetUserAsync!,
                userId: log.targetUserId!,
                icon: Icons.person_outline,
                iconColor: Colors.orange,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUserSection(
    BuildContext context, {
    required String label,
    required AsyncValue<User?> userAsync,
    required String userId,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: Colors.grey[600],
            ),
          ),
        ),
        Container(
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
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: iconColor.withValues(alpha: 0.1),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: userAsync.when(
                  data: (user) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user != null ? '${user.firstName} ${user.lastName}' : 'Unknown User',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? userId,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  loading: () => const Text('Loading...'),
                  error: (_, __) => Text('Error loading user: $userId'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getActionColor(AssetAction action) {
    switch (action) {
      case AssetAction.created:
        return Colors.green;
      case AssetAction.assigned:
        return Colors.blue;
      case AssetAction.returned:
        return Colors.orange;
      case AssetAction.maintenance:
        return const Color(0xFFE53935);
      case AssetAction.audit:
        return Colors.purple;
      case AssetAction.updated:
        return Colors.teal;
    }
  }

  IconData _getActionIcon(AssetAction action) {
    switch (action) {
      case AssetAction.created:
        return Icons.add_circle_outline;
      case AssetAction.assigned:
        return Icons.person_add_outlined;
      case AssetAction.returned:
        return Icons.assignment_return_outlined;
      case AssetAction.maintenance:
        return Icons.build_circle_outlined;
      case AssetAction.audit:
        return Icons.fact_check_outlined;
      case AssetAction.updated:
        return Icons.edit_outlined;
    }
  }

  String _getActionTitle(AssetAction action) {
    switch (action) {
      case AssetAction.created:
        return 'Asset Created';
      case AssetAction.assigned:
        return 'Assigned to User';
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
}
