import '../../domain/entities/asset_history_log.dart';

class AssetHistoryLogModel extends AssetHistoryLog {
  const AssetHistoryLogModel({
    required super.id,
    required super.assetId,
    required super.action,
    required super.performedByUserId,
    super.targetUserId,
    required super.timestamp,
    required super.notes,
  });

  factory AssetHistoryLogModel.fromJson(Map<String, dynamic> json) {
    return AssetHistoryLogModel(
      id: json['id']?.toString() ?? '',
      assetId: json['asset_id']?.toString() ?? '', 
      action: AssetAction.values.firstWhere(
        (e) => e.name == json['action'],
        orElse: () => AssetAction.audit,
      ),
      performedByUserId: json['performed_by'] != null 
          ? json['performed_by']['name'] ?? '' 
          : (json['performed_by_user_id'] ?? ''),
      targetUserId: json['target_user_id'],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : (json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now()),
      notes: json['notes'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'action': action.toString().split('.').last,
      'performedByUserId': performedByUserId,
      'targetUserId': targetUserId,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
    };
  }

  factory AssetHistoryLogModel.fromEntity(AssetHistoryLog entity) {
    return AssetHistoryLogModel(
      id: entity.id,
      assetId: entity.assetId,
      action: entity.action,
      performedByUserId: entity.performedByUserId,
      targetUserId: entity.targetUserId,
      timestamp: entity.timestamp,
      notes: entity.notes,
    );
  }
}
