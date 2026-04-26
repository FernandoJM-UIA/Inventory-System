import 'package:flutter/material.dart';
import '../../domain/entities/asset_history_log.dart';
import 'package:intl/intl.dart';

class AssetTimelineTile extends StatelessWidget {
  final AssetHistoryLog log;
  final bool isFirst;
  final bool isLast;

  const AssetTimelineTile({
    super.key,
    required this.log,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Date Column
          SizedBox(
            width: 80,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              child: Column(
                children: [
                  Text(
                    DateFormat('MMM d').format(log.timestamp),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    DateFormat('yyyy').format(log.timestamp),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          // Timeline Line
          Column(
            children: [
              Expanded(
                child: Container(
                  width: 2,
                  color: isFirst ? Colors.transparent : Colors.grey.shade300,
                ),
              ),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _getActionColor(log.action),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : Colors.grey.shade300,
                ),
              ),
            ],
          ),
          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(_getActionIcon(log.action), size: 16, color: _getActionColor(log.action)),
                          const SizedBox(width: 8),
                          Text(
                            log.action.toString().split('.').last.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: _getActionColor(log.action),
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        log.notes,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.grey.shade300,
                            child: const Icon(Icons.person, size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'By: ${log.performedByUserId}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                          ),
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

  Color _getActionColor(AssetAction action) {
    switch (action) {
      case AssetAction.created:
        return Colors.green;
      case AssetAction.assigned:
        return Colors.blue;
      case AssetAction.returned:
        return Colors.orange;
      case AssetAction.maintenance:
        return Colors.red;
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
        return Icons.person_add_alt_1;
      case AssetAction.returned:
        return Icons.assignment_return;
      case AssetAction.maintenance:
        return Icons.build;
      case AssetAction.audit:
        return Icons.fact_check;
      case AssetAction.updated:
        return Icons.edit;
    }
  }
}
