import 'dart:developer' as dev;
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response_handler.dart';
import '../../domain/entities/asset.dart';
import '../models/asset_model.dart';
import '../models/asset_history_log_model.dart';
import '../models/bulk_status_result_model.dart';
import 'asset_datasource.dart';

class AssetApiDataSource implements AssetDataSource {
  final ApiClient _apiClient;

  AssetApiDataSource(this._apiClient);

  @override
  Future<List<AssetModel>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
    String? assignedTo,
  }) async {
    final response = await _apiClient.dio.get(
      '/assets',
      queryParameters: {
        if (page != null) 'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
        if (status != null) 'status': status.name,
        if (locationId != null && locationId.isNotEmpty) 'location_id': locationId,
        if (assignedTo != null && assignedTo.isNotEmpty) 'assigned_to': assignedTo,
      },
    );
    dev.log('API CALL → /assets?search=${search ?? ''}&status=${status?.name ?? ''}');

    final unwrapped = ApiResponseHandler.unwrap(response.data);
    
    // Support both paginated (unwrapped['data']) and non-paginated (unwrapped is List) responses
    List items;
    if (unwrapped is Map && unwrapped.containsKey('data') && unwrapped['data'] is List) {
      items = unwrapped['data'];
    } else if (unwrapped is List) {
      items = unwrapped;
    } else {
      items = [];
      dev.log('AssetApiDataSource: Unexpected data structure received: $unwrapped');
    }
    
    dev.log('AssetApiDataSource: Fetched ${items.length} items from API');
    
    try {
      return items.map((json) {
        try {
          return AssetModel.fromJson(json);
        } catch (e) {
          dev.log('AssetApiDataSource: Error parsing asset JSON: $e\nJSON: $json');
          rethrow;
        }
      }).toList();
    } catch (e) {
      dev.log('AssetApiDataSource: Batch parsing failed: $e');
      rethrow;
    }
  }

  @override
  Future<AssetModel> getAssetById(String id) async {
    final response = await _apiClient.dio.get('/assets/$id');
    final unwrapped = ApiResponseHandler.unwrap(response.data);
    return AssetModel.fromJson(unwrapped);
  }

  @override
  Future<AssetModel?> lookupAssetByUia(String uiaNumber) async {
    // 403 → DioException (restricted), 404 → DioException (not found).
    // Both are intentionally allowed to propagate so the controller can
    // map them to the correct ScanStatus without an extra round-trip.
    final response = await _apiClient.dio.get(
      '/assets/lookup',
      queryParameters: {'uia_number': uiaNumber},
    );
    final unwrapped = ApiResponseHandler.unwrap(response.data);
    return AssetModel.fromJson(unwrapped);
  }

  @override
  Future<void> addAsset(AssetModel asset) async {
    if (asset.isLocalImage) {
      final data = asset.toRequestJson();
      final filename = asset.imageUrl.split('/').last;

      final formData = FormData.fromMap({
        ...data,
        'image': await MultipartFile.fromFile(
          asset.imageUrl,
          filename: filename.contains('.') ? filename : '$filename.jpg',
        ),
      });

      await _apiClient.dio.post('/assets', data: formData);
    } else {
      await _apiClient.dio.post('/assets', data: asset.toRequestJson());
    }
  }

  @override
  Future<void> addAssets(List<AssetModel> assets) async {
    for (final asset in assets) {
      await addAsset(asset);
    }
  }

  @override
  Future<void> updateAsset(AssetModel asset) async {
    if (asset.isLocalImage) {
      final data = asset.toRequestJson();
      final filename = asset.imageUrl.split('/').last;

      final formData = FormData.fromMap({
        ...data,
        '_method': 'PUT', // Spoofing for Laravel multipart PUT
        'image': await MultipartFile.fromFile(
          asset.imageUrl,
          filename: filename.contains('.') ? filename : '$filename.jpg',
        ),
      });

      // NOTE: We MUST use POST when sending FormData with _method=PUT
      await _apiClient.dio.post('/assets/${asset.id}', data: formData);
    } else {
      await _apiClient.dio.put('/assets/${asset.id}', data: asset.toRequestJson());
    }
  }

  @override
  Future<void> deleteAsset(String id) async {
    final response = await _apiClient.dio.delete('/assets/$id');
    ApiResponseHandler.unwrap(response.data);
  }

  @override
  Future<void> deleteAssets(List<String> ids) async {
    for (final id in ids) {
      await deleteAsset(id);
    }
  }

  @override
  Future<List<AssetHistoryLogModel>> getAssetHistory(String assetId) async {
    final response = await _apiClient.dio.get('/assets/$assetId/history');
    final List data = ApiResponseHandler.unwrap(response.data);
    return data.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
  }

  @override
  Future<List<AssetHistoryLogModel>> getHistoryByUserId(String userId) async {
    final response = await _apiClient.dio.get('/users/$userId/history');
    final unwrapped = ApiResponseHandler.unwrap(response.data);
    // Backend returns paginated response with 'data' key
    final List items = (unwrapped is Map && unwrapped.containsKey('data') && unwrapped['data'] is List)
        ? unwrapped['data'] as List
        : (unwrapped is List ? unwrapped : []);
    return items.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
  }

  @override
  Future<List<AssetHistoryLogModel>> getRecentHistory({int limit = 5}) async {
    // Delegates to getHistoryByUserId — caller supplies userId from auth state.
    // Screen passes current user ID directly, so we return empty here (unused path).
    return [];
  }

  @override
  Future<void> logHistory(AssetHistoryLogModel log) async {
    // History logs are usually created automatically by backend services
  }

  @override
  Future<void> logHistoryBatch(List<AssetHistoryLogModel> logs) async {
    // History logs are usually created automatically by backend services
  }

  @override
  Future<void> changeStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {
    final response = await _apiClient.dio.put(
      '/assets/$assetId/status',
      data: {
        'status': status,
        if (assignedTo != null) 'assigned_to': assignedTo,
        if (notes != null) 'notes': notes,
      },
    );
    ApiResponseHandler.unwrap(response.data);
  }

  @override
  Future<BulkStatusResultModel> bulkChangeStatus({
    required List<String> assetIds,
    required String status,
    String? assignedTo,
    String? returnDeadline,
    String? notes,
  }) async {
    final response = await _apiClient.dio.post(
      '/assets/bulk-status',
      data: {
        'asset_ids': assetIds,
        'status': status,
        if (assignedTo != null) 'assigned_to_id': assignedTo,
        if (returnDeadline != null) 'return_deadline': returnDeadline,
        if (notes != null) 'notes': notes,
      },
    );
    final data = ApiResponseHandler.unwrap(response.data);
    return BulkStatusResultModel.fromJson(data);
  }

  @override
  Future<AssetModel> uploadImage(String assetId, String filePath) async {
    String filename = filePath.split('/').last;
    if (!filename.contains('.')) {
      filename += '.jpg';
    }

    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(filePath, filename: filename),
    });

    final response = await _apiClient.dio.post(
      '/assets/$assetId/image',
      data: formData,
    );
    final data = ApiResponseHandler.unwrap(response.data);
    return AssetModel.fromJson(data);
  }
}
