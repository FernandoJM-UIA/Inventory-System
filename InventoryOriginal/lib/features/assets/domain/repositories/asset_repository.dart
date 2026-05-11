import '../entities/asset.dart';
import '../entities/asset_history_log.dart';
import '../entities/bulk_status_result.dart';

abstract class AssetRepository {
  Future<List<Asset>> getAssets({
    AssetStatus? status, 
    String? locationId,
    int? page,
    String? search,
  });
  Future<Asset> getAssetById(String id);

  /// Looks up a single asset by UIA number.
  /// Returns null if the asset doesn't exist (404).
  /// Throws a [DioException] with status 403 if restricted.
  Future<Asset?> lookupAssetByUia(String uiaNumber);
  Future<void> addAsset(Asset asset);
  Future<void> addAssets(List<Asset> assets); // Batch Add
  Future<void> updateAsset(Asset asset);
  Future<void> deleteAsset(String id); // Added delete support
  Future<void> deleteAssets(List<String> ids); // Bulk delete support
  Future<List<AssetHistoryLog>> getAssetHistory(String assetId);
  Future<void> logHistory(AssetHistoryLog log);
  Future<void> logHistoryBatch(List<AssetHistoryLog> logs); // Batch Log
  Future<BulkStatusResult> bulkUpdateStatus({
    required List<String> assetIds,
    required String status,
    String? assignedTo,
    String? returnDeadline,
    String? notes,
  });
  Future<void> returnAsset(String assetId, String notes);
  Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes);
  Future<List<Asset>> getAssetsByUserId(String userId);
  Future<Map<String, int>> getAssetStats();
  Future<List<AssetHistoryLog>> getHistoryByUserId(String userId);
  Future<List<AssetHistoryLog>> getRecentHistory({int limit = 5});
  Future<void> changeAssetStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  });

  Future<Asset> uploadImage(String assetId, String filePath);
}
