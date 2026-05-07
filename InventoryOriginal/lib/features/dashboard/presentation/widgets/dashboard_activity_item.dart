import 'package:flutter/material.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/presentation/utils/history_visual_mapper.dart';
import 'package:intl/intl.dart';

class DashboardActivityItem extends StatelessWidget {
  final AssetHistoryLog log;

  const DashboardActivityItem({
    super.key,
    required this.log,
  });

  @override
  Widget build(BuildContext context) {
    final color = HistoryVisualMapper.getColor(log);
    final icon = HistoryVisualMapper.getIcon(log);
    final title = HistoryVisualMapper.getTitle(log);
    final timeStr = _formatRelativeTime(log.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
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
      child: Row(
        children: [
          // LEFT: Compact Icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          
          // CENTER: Title & Description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    if (log.assetName != null) ...[
                      const SizedBox(width: 6),
                      const Text(
                        "•",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          log.assetName!,
                          style: TextStyle(
                            color: Colors.blueGrey.shade700,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  log.description ?? log.notes,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          // RIGHT: Time
          const SizedBox(width: 8),
          Text(
            timeStr,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
    if (date == today) {
      return DateFormat('h:mm a').format(dateTime);
    }
    
    if (date == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }
    
    return DateFormat('MMM d').format(dateTime);
  }
}
