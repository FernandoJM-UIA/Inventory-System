import 'package:flutter/material.dart';
import '../../domain/entities/asset_history_log.dart';

class HistoryVisualMapper {
  static Color getColor(AssetHistoryLog log) {
    if (log.type == 'status') {
      final status = log.metadata?['new_status'];
      switch (status) {
        case 'available':
          return Colors.green;
        case 'assigned':
          return Colors.blue;
        case 'maintenance':
          return Colors.orange;
        case 'lost':
          return Colors.red;
        case 'writtenOff':
          return Colors.grey;
      }
    }

    switch (log.action) {
      case AssetAction.created:
        return Colors.green;
      case AssetAction.assigned:
        return Colors.blue;
      case AssetAction.returned:
        return Colors.green;
      case AssetAction.maintenance:
        return Colors.orange;
      case AssetAction.updated:
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  static IconData getIcon(AssetHistoryLog log) {
    if (log.type == 'status') {
      final status = log.metadata?['new_status'];
      switch (status) {
        case 'available':
          return Icons.check_circle;
        case 'assigned':
          return Icons.assignment_turned_in;
        case 'maintenance':
          return Icons.build;
        case 'lost':
          return Icons.error;
        case 'writtenOff':
          return Icons.delete_forever;
      }
    }

    switch (log.action) {
      case AssetAction.created:
        return Icons.add_circle_outline;
      case AssetAction.assigned:
        return Icons.assignment_turned_in;
      case AssetAction.returned:
        return Icons.check_circle;
      case AssetAction.maintenance:
        return Icons.build;
      case AssetAction.updated:
        return Icons.edit;
      default:
        return Icons.history;
    }
  }
}
