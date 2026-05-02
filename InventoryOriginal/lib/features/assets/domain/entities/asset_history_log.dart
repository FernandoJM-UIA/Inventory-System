import 'package:equatable/equatable.dart';

enum AssetAction { created, assigned, returned, maintenance, audit, updated }

class AssetHistoryLog extends Equatable {
  final String id;
  final String assetId;
  final AssetAction action;
  final String performedByUserId;
  final String? targetUserId;
  final DateTime timestamp;
  final String notes;
  final String? headerTitle;
  final String? description;
  final String? authorName;
  final String? type;
  final Map<String, dynamic>? metadata;
  final String? assignedToName;
  final String? assetName;

  const AssetHistoryLog({
    required this.id,
    required this.assetId,
    required this.action,
    required this.performedByUserId,
    this.targetUserId,
    required this.timestamp,
    required this.notes,
    this.headerTitle,
    this.description,
    this.authorName,
    this.type,
    this.metadata,
    this.assignedToName,
    this.assetName,
  });

  @override
  List<Object?> get props => [
        id,
        assetId,
        action,
        performedByUserId,
        targetUserId,
        timestamp,
        notes,
        headerTitle,
        description,
        authorName,
        type,
        metadata,
        assignedToName,
        assetName,
      ];
}
