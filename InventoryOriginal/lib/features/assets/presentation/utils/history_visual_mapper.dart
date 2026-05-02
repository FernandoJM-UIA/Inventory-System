import 'package:flutter/material.dart';
import '../../domain/entities/asset_history_log.dart';

class HistoryVisualMapper {
  static String getTitle(AssetHistoryLog log) {
    final type = log.type ?? '';
    final metadata = log.metadata ?? {};

    switch (type) {
      case 'creation':
        return 'Created';
      case 'assignment':
        return 'Assigned';
      case 'returned':
      case 'return':
        return 'Returned';
      case 'maintenance':
        return 'Maintenance';
      case 'status':
        final status = metadata['new_status']?.toString() ?? 'Updated';
        return status.isNotEmpty 
            ? status[0].toUpperCase() + status.substring(1)
            : 'Status Updated';
      case 'update':
        return 'Asset Updated';
      default:
        if (log.headerTitle != null && log.headerTitle!.isNotEmpty) {
           if (log.headerTitle!.toUpperCase() == 'AUDIT') return 'System Log';
           return log.headerTitle!;
        }
        final actionStr = log.action.toString().split('.').last;
        if (actionStr.toLowerCase() == 'audit') return 'System Log';
        return actionStr[0].toUpperCase() + actionStr.substring(1);
    }
  }

  static Color getColor(AssetHistoryLog log) {
    final type = log.type ?? '';
    final metadata = log.metadata ?? {};

    switch (type) {
      case 'creation':
        return Colors.blue;
      case 'assignment':
        return Colors.purple;
      case 'returned':
      case 'return':
        return Colors.teal;
      case 'maintenance':
        return Colors.orange;
      case 'status':
        final status = metadata['new_status'];
        switch (status) {
          case 'available': return Colors.teal;
          case 'assigned': return Colors.purple;
          case 'maintenance': return Colors.orange;
          case 'lost': return Colors.red;
          case 'writtenOff': return Colors.grey;
          default: return Colors.blueGrey;
        }
      case 'update':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  static IconData getIcon(AssetHistoryLog log) {
    final type = log.type ?? '';

    switch (type) {
      case 'creation':
        return Icons.add_box_outlined;
      case 'assignment':
        return Icons.person_add_alt_1_outlined;
      case 'returned':
      case 'return':
        return Icons.assignment_return_outlined;
      case 'maintenance':
        return Icons.build_circle_outlined;
      case 'status':
        return Icons.published_with_changes_outlined;
      case 'update':
        return Icons.edit_note_outlined;
      default:
        return Icons.history_outlined;
    }
  }
}
