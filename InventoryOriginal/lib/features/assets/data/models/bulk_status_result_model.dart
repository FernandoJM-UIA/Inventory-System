import '../../domain/entities/bulk_status_result.dart';

class BulkStatusResultModel extends BulkStatusResult {
  const BulkStatusResultModel({
    required int total,
    required int processed,
    required int failed,
    required List<BulkStatusItem> results,
  }) : super(total: total, processed: processed, failed: failed, results: results);

  factory BulkStatusResultModel.fromJson(Map<String, dynamic> json) {
    return BulkStatusResultModel(
      total: json['total'] as int? ?? 0,
      processed: json['processed'] as int? ?? 0,
      failed: json['failed'] as int? ?? 0,
      results: (json['results'] as List<dynamic>?)
              ?.map((e) => BulkStatusItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class BulkStatusItemModel extends BulkStatusItem {
  const BulkStatusItemModel({
    required String assetId,
    required String status,
    String? reason,
  }) : super(assetId: assetId, status: status, reason: reason);

  factory BulkStatusItemModel.fromJson(Map<String, dynamic> json) {
    return BulkStatusItemModel(
      assetId: json['asset_id'] as String,
      status: json['status'] as String,
      reason: json['reason'] as String?,
    );
  }
}
