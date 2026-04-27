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
    super.headerTitle,
    super.description,
    super.authorName,
    super.type,
    super.metadata,
  });

  factory AssetHistoryLogModel.fromJson(Map<String, dynamic> json) {
    final String author = json['performed_by'] != null 
        ? json['performed_by']['full_name'] ?? json['performed_by']['name'] ?? ''
        : '';

    return AssetHistoryLogModel(
      id: json['id']?.toString() ?? '',
      assetId: json['asset_id']?.toString() ?? '', 
      action: AssetAction.values.firstWhere(
        (e) => e.name == json['action'],
        orElse: () => AssetAction.audit,
      ),
      performedByUserId: json['performed_by'] != null 
          ? json['performed_by']['id']?.toString() ?? ''
          : (json['performed_by_user_id']?.toString() ?? ''),
      targetUserId: json['target_user_id']?.toString() ?? (json['metadata']?['assigned_to_id']?.toString()),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : (json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now()),
      notes: json['notes'] ?? '',
      headerTitle: json['title'],
      description: json['description'],
      authorName: author.isNotEmpty ? author : null,
      type: json['type'],
      metadata: json['metadata'] is Map<String, dynamic> ? json['metadata'] : null,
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
      'title': headerTitle,
      'description': description,
      'type': type,
      'metadata': metadata,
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
      headerTitle: entity.headerTitle,
      description: entity.description,
      authorName: entity.authorName,
      type: entity.type,
      metadata: entity.metadata,
    );
  }
}
