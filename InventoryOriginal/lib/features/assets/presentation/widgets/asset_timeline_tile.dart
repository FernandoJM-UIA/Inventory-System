import 'package:flutter/material.dart';
import '../utils/history_visual_mapper.dart';
import 'package:inventory_ibero/core/utils/date_formatter.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_history_log.dart';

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
                    DateFormatter.formatShortDate(log.timestamp),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    DateFormatter.formatYear(log.timestamp),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormatter.formatTime(log.timestamp),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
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
                  color: _getActionColor(log),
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
                          Icon(_getActionIcon(log), size: 16, color: _getActionColor(log)),
                          const SizedBox(width: 8),
                          Text(
                            HistoryVisualMapper.getTitle(log).toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                   color: _getActionColor(log),
                                   fontWeight: FontWeight.bold,
                                 ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (log.assetName != null) ...[
                        Text(
                          log.assetName!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        log.description ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (log.notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          log.notes,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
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
                            'By: ${log.authorName ?? log.performedByUserId}',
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

  Color _getActionColor(AssetHistoryLog log) {
    return HistoryVisualMapper.getColor(log);
  }

  IconData _getActionIcon(AssetHistoryLog log) {
    return HistoryVisualMapper.getIcon(log);
  }
}
