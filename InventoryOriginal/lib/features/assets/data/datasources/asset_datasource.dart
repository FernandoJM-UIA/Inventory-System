import '../../domain/entities/asset.dart';
import '../models/asset_model.dart';
import '../models/asset_history_log_model.dart';
import '../../domain/entities/bulk_status_result.dart';

abstract class AssetDataSource {
  Future<List<AssetModel>> getAssets({
    AssetStatus? status, 
    String? locationId,
    int? page,
    String? search,
    String? assignedTo,
  });
  Future<AssetModel> getAssetById(String id);

  /// Looks up an asset by UIA number or serial number via the backend.
  /// Throws a [DioException] with status 403 if the asset is out of scope,
  /// or status 404 if the asset does not exist.
  Future<AssetModel?> lookupAssetByUia(String uiaNumber);
  Future<void> addAsset(AssetModel asset); // Single add
  Future<void> addAssets(List<AssetModel> assets); // Batch add
  Future<void> updateAsset(AssetModel asset);
  Future<void> deleteAsset(String id);
  Future<void> deleteAssets(List<String> ids);
  Future<List<AssetHistoryLogModel>> getAssetHistory(String assetId);
  Future<List<AssetHistoryLogModel>> getHistoryByUserId(String userId);
  Future<List<AssetHistoryLogModel>> getRecentHistory({int limit = 5});
  Future<void> logHistory(AssetHistoryLogModel log);
  Future<void> logHistoryBatch(List<AssetHistoryLogModel> logs); // Batch log
  Future<void> changeStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  });
  
  Future<BulkStatusResult> bulkChangeStatus({
    required List<String> assetIds,
    required String status,
    String? assignedTo,
    String? returnDeadline,
    String? notes,
  });

  Future<AssetModel> uploadImage(String assetId, String filePath);
}
