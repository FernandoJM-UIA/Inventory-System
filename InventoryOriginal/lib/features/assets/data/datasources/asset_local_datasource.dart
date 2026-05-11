import 'dart:convert';

import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/asset.dart';

import '../models/asset_model.dart';
import '../models/asset_history_log_model.dart';
import '../models/bulk_status_result_model.dart';
import 'asset_datasource.dart';

class AssetLocalDataSource implements AssetDataSource {
  final LocalStorageService _storage;
  static const String _assetsKey = 'assets_data';
  static const String _historyKey = 'history_data';

  AssetLocalDataSource(this._storage);

  Future<void> _ensureInitialized() async {
    final assetsString = await _storage.getString(_assetsKey);
    if (assetsString == null) {
      // Populate with mock data
      final mockAssets = [
        AssetModel(
          id: '1',
          name: 'MacBook Pro 16" M3 Max',
          serialNumber: 'C02XYZ123',
          uiaNumber: 'UIA-2024-001',
          categoryId: 'SEC-IT',
          locationId: 'LOC-HQ-01',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.assigned,
          assignedUserId: 'USER-001',
          authorizerName: 'System Admin',
          assignedDate: DateTime.now().subtract(const Duration(days: 45)),
          imageUrl: 'https://store.storeimages.cdn-apple.com/4982/as-images.apple.com/is/mbp16-spaceblack-select-202310?wid=904&hei=840&fmt=jpeg&qlt=90&.v=1697311054290',
          createdAt: DateTime.now().subtract(const Duration(days: 60)),
        ),
        AssetModel(
          id: '2',
          name: 'Dell XPS 15 9530',
          serialNumber: 'DELL-456-ABC',
          uiaNumber: 'UIA-2024-002',
          categoryId: 'SEC-ENG',
          locationId: 'LOC-HQ-02',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.available,
          imageUrl: 'https://i.dell.com/is/image/DellContent/content/dam/ss2/product-images/dell-client-products/notebooks/xps-notebooks/xps-15-9530/media-gallery/gray/notebook-xps-15-9530-gray-gallery-1.psd?fmt=png-alpha&pscan=auto&scl=1&hei=402&wid=536&qlt=100,1&resMode=sharp2&size=536,402&chrss=full',
          createdAt: DateTime.now().subtract(const Duration(days: 50)),
        ),
        AssetModel(
          id: '3',
          name: 'LG UltraFine 5K Display',
          serialNumber: 'LG-5K-789',
          uiaNumber: 'UIA-2024-003',
          categoryId: 'SEC-DES',
          locationId: 'LOC-HQ-01',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.assigned,
          assignedUserId: 'USER-002',
          authorizerName: 'System Admin',
          assignedDate: DateTime.now().subtract(const Duration(days: 10)),
          imageUrl: 'https://www.apple.com/v/displays/a/images/overview/compare/pro_display_xdr__co043514006u_large.jpg',
          createdAt: DateTime.now().subtract(const Duration(days: 40)),
        ),
        AssetModel(
          id: '4',
          name: 'iPhone 15 Pro Max',
          serialNumber: 'IPH-15-001',
          uiaNumber: 'UIA-2024-004',
          categoryId: 'SEC-MOB',
          locationId: 'LOC-REMOTE',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.maintenance,
          imageUrl: 'https://store.storeimages.cdn-apple.com/4982/as-images.apple.com/is/iphone-15-pro-finish-select-202309-6-7inch-naturaltitanium?wid=5120&hei=2880&fmt=p-jpg&qlt=80&.v=1692845761595',
          createdAt: DateTime.now().subtract(const Duration(days: 90)),
          customNotes: 'Screen cracked, sent for repair',
        ),
        AssetModel(
          id: '5',
          name: 'Herman Miller Aeron Chair',
          serialNumber: 'HM-AER-001',
          uiaNumber: 'UIA-2024-005',
          categoryId: 'SEC-OPS',
          locationId: 'LOC-HQ-03',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.available,
          imageUrl: 'https://s7d2.scene7.com/is/image/hermanmiller/200127_A_B_C_Size_Comparison?wid=800&hei=600&qlt=90,0',
          createdAt: DateTime.now().subtract(const Duration(days: 120)),
        ),
        AssetModel(
          id: '6',
          name: 'iPad Pro 12.9" M2',
          serialNumber: 'IPAD-PRO-001',
          uiaNumber: 'UIA-2024-006',
          categoryId: 'SEC-DES',
          locationId: 'LOC-HQ-01',
          unitOfMeasureId: 'UNIT-PCS',
          status: AssetStatus.available,
          imageUrl: 'https://store.storeimages.cdn-apple.com/4982/as-images.apple.com/is/ipad-pro-finish-select-202212-12-9inch-space-gray-wifi?wid=5120&hei=2880&fmt=p-jpg&qlt=80&.v=1670865950535',
          createdAt: DateTime.now().subtract(const Duration(days: 15)),
        ),
      ];
      await _saveAssets(mockAssets);
    }
  }

  Future<void> _saveAssets(List<AssetModel> assets) async {
    final jsonList = assets.map((a) => a.toJson()).toList();
    await _storage.saveString(_assetsKey, jsonEncode(jsonList));
  }

  Future<void> _saveHistory(List<AssetHistoryLogModel> logs) async {
    final jsonList = logs.map((l) => l.toJson()).toList();
    await _storage.saveString(_historyKey, jsonEncode(jsonList));
  }

  @override
  Future<List<AssetModel>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
    String? assignedTo,
  }) async {
    await _ensureInitialized();
    final assetsString = await _storage.getString(_assetsKey);
    if (assetsString == null) return [];

    final List<dynamic> jsonList = jsonDecode(assetsString);
    var assets = jsonList.map((json) => AssetModel.fromJson(json)).toList();

    if (status != null) {
      assets = assets.where((a) => a.status == status).toList();
    }
    if (locationId != null) {
      assets = assets.where((a) => a.locationId == locationId).toList();
    }
    if (assignedTo != null) {
      assets = assets.where((a) => a.assignedUserId == assignedTo).toList();
    }
    
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      assets = assets.where((a) => 
        a.name.toLowerCase().contains(query) || 
        a.serialNumber.toLowerCase().contains(query) ||
        a.uiaNumber.toLowerCase().contains(query)
      ).toList();
    }

    return assets;
  }

  @override
  Future<AssetModel> getAssetById(String id) async {
    final assets = await getAssets();
    return assets.firstWhere((a) => a.id == id);
  }

  @override
  Future<AssetModel?> lookupAssetByUia(String uiaNumber) async {
    final assets = await getAssets();
    try {
      return assets.firstWhere(
        (a) => a.uiaNumber == uiaNumber || a.serialNumber == uiaNumber,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> addAsset(AssetModel asset) async {
    final assets = await getAssets();
    assets.add(asset);
    await _saveAssets(assets);
  }

  @override
  Future<void> addAssets(List<AssetModel> newAssets) async {
    final assets = await getAssets();
    assets.addAll(newAssets);
    await _saveAssets(assets);
  }

  @override
  Future<void> updateAsset(AssetModel asset) async {
    final assets = await getAssets();
    final index = assets.indexWhere((a) => a.id == asset.id);
    if (index != -1) {
      assets[index] = asset;
      await _saveAssets(assets);
    }
  }
  @override
  Future<void> deleteAsset(String id) async {
    final assets = await getAssets();
    assets.removeWhere((a) => a.id == id);
    await _saveAssets(assets);
  }

  @override
  Future<void> deleteAssets(List<String> ids) async {
    if (ids.isEmpty) return;
    final assets = await getAssets();
    final idsSet = ids.toSet();
    assets.removeWhere((a) => idsSet.contains(a.id));
    await _saveAssets(assets);
  }

  @override
  Future<List<AssetHistoryLogModel>> getAssetHistory(String assetId) async {
    final historyString = await _storage.getString(_historyKey);
    if (historyString == null) return [];

    final List<dynamic> jsonList = jsonDecode(historyString);
    final logs = jsonList.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
    
    return logs.where((l) => l.assetId == assetId).toList();
  }

  @override
  Future<void> logHistory(AssetHistoryLogModel log) async {
    final historyString = await _storage.getString(_historyKey);
    List<AssetHistoryLogModel> logs = [];
    
    if (historyString != null) {
      final List<dynamic> jsonList = jsonDecode(historyString);
      logs = jsonList.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
    }
    
    logs.add(log);
    await _saveHistory(logs);
  }

  @override
  Future<void> logHistoryBatch(List<AssetHistoryLogModel> newLogs) async {
    final historyString = await _storage.getString(_historyKey);
    List<AssetHistoryLogModel> logs = [];
    
    if (historyString != null) {
      final List<dynamic> jsonList = jsonDecode(historyString);
      logs = jsonList.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
    }
    
    logs.addAll(newLogs);
    await _saveHistory(logs);
  }

  @override
  Future<List<AssetHistoryLogModel>> getHistoryByUserId(String userId) async {
    final historyString = await _storage.getString(_historyKey);
    if (historyString == null) return [];

    final List<dynamic> jsonList = jsonDecode(historyString);
    final logs = jsonList.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
    
    return logs.where((l) => l.targetUserId == userId).toList();
  }

  @override
  Future<List<AssetHistoryLogModel>> getRecentHistory({int limit = 5}) async {
    final historyString = await _storage.getString(_historyKey);
    if (historyString == null) return [];

    final List<dynamic> jsonList = jsonDecode(historyString);
    final logs = jsonList.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
    
    logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return logs.take(limit).toList();
  }

  @override
  Future<void> changeStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {
    final assets = await getAssets();
    final index = assets.indexWhere((a) => a.id == assetId);
    if (index != -1) {
      final asset = assets[index];
      
      AssetStatus newStatus;
      switch (status) {
        case 'available': newStatus = AssetStatus.available; break;
        case 'assigned': newStatus = AssetStatus.assigned; break;
        case 'maintenance': newStatus = AssetStatus.maintenance; break;
        case 'lost': newStatus = AssetStatus.lost; break;
        case 'writtenOff': newStatus = AssetStatus.writtenOff; break;
        default: newStatus = AssetStatus.available;
      }

      assets[index] = AssetModel(
        id: asset.id,
        name: asset.name,
        serialNumber: asset.serialNumber,
        uiaNumber: asset.uiaNumber,
        categoryId: asset.categoryId,
        locationId: asset.locationId,
        unitOfMeasureId: asset.unitOfMeasureId,
        status: newStatus,
        assignedUserId: assignedTo,
        authorizerName: asset.authorizerName,
        assignedDate: newStatus == AssetStatus.assigned ? DateTime.now() : null,
        deadlineDate: asset.deadlineDate,
        imageUrl: asset.imageUrl,
        createdAt: asset.createdAt,
        customNotes: notes ?? asset.customNotes,
      );
      
      await _saveAssets(assets);
    }
  }

  @override
  Future<BulkStatusResultModel> bulkChangeStatus({
    required List<String> assetIds,
    required String status,
    String? assignedTo,
    String? returnDeadline,
    String? notes,
  }) async {
    throw UnimplementedError('Use AssetApiDataSource for bulk operations');
  }

  @override
  Future<AssetModel> uploadImage(String assetId, String filePath) async {
    // No-op for local, return existing asset
    return await getAssetById(assetId);
  }
}
