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

  const AssetHistoryLog({
    required this.id,
    required this.assetId,
    required this.action,
    required this.performedByUserId,
    this.targetUserId,
    required this.timestamp,
    required this.notes,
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
      ];
}
