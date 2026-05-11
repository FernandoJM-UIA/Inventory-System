import 'dart:async';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/data/models/asset_model.dart';
import 'package:inventory_ibero/features/assets/data/models/asset_history_log_model.dart';
import 'package:inventory_ibero/features/assets/data/models/bulk_status_result_model.dart';
import 'package:inventory_ibero/features/assets/data/datasources/asset_datasource.dart';

class AssetInMemoryDataSource implements AssetDataSource {
  static final AssetInMemoryDataSource _instance = AssetInMemoryDataSource._internal();
  factory AssetInMemoryDataSource() => _instance;
  AssetInMemoryDataSource._internal();

  final List<AssetModel> _assets = [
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

  final List<AssetHistoryLogModel> _historyLogs = [
    AssetHistoryLogModel(
      id: 'LOG-001',
      assetId: '1',
      action: AssetAction.created,
      performedByUserId: 'ADMIN-001',
      timestamp: DateTime.now().subtract(const Duration(days: 30)),
      notes: 'Initial asset creation',
    ),
    AssetHistoryLogModel(
      id: 'LOG-002',
      assetId: '2',
      action: AssetAction.created,
      performedByUserId: 'ADMIN-001',
      timestamp: DateTime.now().subtract(const Duration(days: 20)),
      notes: 'Initial asset creation',
    ),
    AssetHistoryLogModel(
      id: 'LOG-003',
      assetId: '2',
      action: AssetAction.assigned,
      performedByUserId: 'ADMIN-001',
      targetUserId: 'USER-001',
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
      notes: 'Assigned to John Doe',
    ),
  ];

  @override
  Future<List<AssetModel>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
    String? assignedTo,
  }) async {
    var assets = _assets.where((asset) {
      if (status != null && asset.status != status) return false;
      if (locationId != null && asset.locationId != locationId) return false;
      if (assignedTo != null && asset.assignedUserId != assignedTo) return false;
      return true;
    }).toList();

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
    return _assets.firstWhere((a) => a.id == id);
  }

  @override
  Future<AssetModel?> lookupAssetByUia(String uiaNumber) async {
    try {
      return _assets.firstWhere(
        (a) => a.uiaNumber == uiaNumber || a.serialNumber == uiaNumber,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> addAsset(AssetModel asset) async {
    _assets.add(asset);
  }

  @override
  Future<void> addAssets(List<AssetModel> assets) async {
    _assets.addAll(assets);
  }

  @override
  Future<void> updateAsset(AssetModel asset) async {
    final index = _assets.indexWhere((a) => a.id == asset.id);
    if (index != -1) {
      _assets[index] = asset;
    } else {
      throw Exception("Asset not found");
    }
  }

  @override
  Future<void> deleteAsset(String id) async {
    final index = _assets.indexWhere((a) => a.id == id);
    if (index != -1) {
      final asset = _assets[index];
      // Soft delete: set status to writtenOff
      _assets[index] = AssetModel(
        id: asset.id,
        name: asset.name,
        serialNumber: asset.serialNumber,
        uiaNumber: asset.uiaNumber,
        categoryId: asset.categoryId,
        locationId: asset.locationId,
        unitOfMeasureId: asset.unitOfMeasureId,
        status: AssetStatus.writtenOff,
        assignedUserId: null, 
        authorizerName: null,
        assignedDate: null,
        deadlineDate: null,
        imageUrl: asset.imageUrl,
        createdAt: asset.createdAt,
        customNotes: asset.customNotes,
      );
    } else {
      throw Exception("Asset not found");
    }
  }

  @override
  Future<void> deleteAssets(List<String> ids) async {
    final idsSet = ids.toSet();
    for (var i = 0; i < _assets.length; i++) {
        if (idsSet.contains(_assets[i].id)) {
            final asset = _assets[i];
            _assets[i] = AssetModel(
                id: asset.id,
                name: asset.name,
                serialNumber: asset.serialNumber,
                uiaNumber: asset.uiaNumber,
                categoryId: asset.categoryId,
                locationId: asset.locationId,
                unitOfMeasureId: asset.unitOfMeasureId,
                status: AssetStatus.writtenOff,
                assignedUserId: null,
                authorizerName: null,
                assignedDate: null,
                deadlineDate: null,
                imageUrl: asset.imageUrl,
                createdAt: asset.createdAt,
                customNotes: asset.customNotes,
            );
        }
    }
  }

  @override
  Future<List<AssetHistoryLogModel>> getAssetHistory(String assetId) async {
    return _historyLogs.where((log) => log.assetId == assetId).toList();
  }

  @override
  Future<void> logHistory(AssetHistoryLogModel log) async {
    _historyLogs.add(log);
  }

  @override
  Future<void> logHistoryBatch(List<AssetHistoryLogModel> logs) async {
    _historyLogs.addAll(logs);
  }

  @override
  Future<List<AssetHistoryLogModel>> getHistoryByUserId(String userId) async {
    return _historyLogs.where((log) => log.targetUserId == userId).toList();
  }
  
  @override
  Future<List<AssetHistoryLogModel>> getRecentHistory({int limit = 5}) async {
    final sortedLogs = List<AssetHistoryLogModel>.from(_historyLogs)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sortedLogs.take(limit).toList();
  }

  @override
  Future<void> changeStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {
    final index = _assets.indexWhere((a) => a.id == assetId);
    if (index != -1) {
      final asset = _assets[index];
      AssetStatus newStatus;
      switch (status) {
        case 'available':
          newStatus = AssetStatus.available;
          break;
        case 'assigned':
          newStatus = AssetStatus.assigned;
          break;
        case 'maintenance':
          newStatus = AssetStatus.maintenance;
          break;
        case 'lost':
          newStatus = AssetStatus.lost;
          break;
        case 'writtenOff':
          newStatus = AssetStatus.writtenOff;
          break;
        default:
          newStatus = AssetStatus.available;
      }

      _assets[index] = AssetModel(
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

      _historyLogs.add(AssetHistoryLogModel(
        id: 'LOG-${DateTime.now().millisecondsSinceEpoch}',
        assetId: assetId,
        action: newStatus == AssetStatus.assigned ? AssetAction.assigned : (newStatus == AssetStatus.available ? AssetAction.returned : AssetAction.updated),
        performedByUserId: 'CURRENT-USER',
        timestamp: DateTime.now(),
        notes: notes ?? 'Status changed to $status',
      ));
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
    // No-op for in-memory, return existing asset
    return await getAssetById(assetId);
  }
}
