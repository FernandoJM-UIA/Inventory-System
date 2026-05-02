import 'dart:async';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/repositories/asset_repository.dart';

class AssetRepositoryMock implements AssetRepository {
  @override
  Future<void> batchAssignAssets(List<String> assetIds, String userId, DateTime? deadline, String notes) async {
    await Future.delayed(const Duration(milliseconds: 500));
    for (final id in assetIds) {
      final index = _assets.indexWhere((a) => a.id == id);
      if (index != -1) {
        final asset = _assets[index];
        _assets[index] = Asset(
          id: asset.id,
          name: asset.name,
          serialNumber: asset.serialNumber,
          uiaNumber: asset.uiaNumber,
          sectionId: asset.sectionId,
          locationId: asset.locationId,
          unitOfMeasureId: asset.unitOfMeasureId,
          status: AssetStatus.assigned,
          assignedUserId: userId,
          authorizerName: asset.authorizerName,
          assignedDate: DateTime.now(),
          deadlineDate: deadline,
          imageUrl: asset.imageUrl,
          createdAt: asset.createdAt,
          customNotes: notes.isNotEmpty ? notes : asset.customNotes,
        );
        
        _history.add(AssetHistoryLog(
          id: 'log-${DateTime.now().millisecondsSinceEpoch}-$id',
          assetId: id,
          action: AssetAction.assigned,
          timestamp: DateTime.now(),
          performedByUserId: 'admin',
          targetUserId: userId,
          notes: notes,
        ));
      }
    }
    _emit();
  }

  @override
  Future<void> returnAsset(String assetId, String notes) async {
    await updateAssetStatus(assetId, AssetStatus.available, notes);
  }

  @override
  Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _assets.indexWhere((a) => a.id == assetId);
    if (index != -1) {
      final asset = _assets[index];
      _assets[index] = Asset(
        id: asset.id,
        name: asset.name,
        serialNumber: asset.serialNumber,
        uiaNumber: asset.uiaNumber,
        sectionId: asset.sectionId,
        locationId: asset.locationId,
        unitOfMeasureId: asset.unitOfMeasureId,
        status: newStatus,
        assignedUserId: newStatus == AssetStatus.assigned ? asset.assignedUserId : null,
        authorizerName: asset.authorizerName,
        assignedDate: newStatus == AssetStatus.assigned ? asset.assignedDate : null,
        deadlineDate: newStatus == AssetStatus.assigned ? asset.deadlineDate : null,
        imageUrl: asset.imageUrl,
        createdAt: asset.createdAt,
        customNotes: notes.isNotEmpty ? notes : asset.customNotes,
      );
      
      _history.add(AssetHistoryLog(
          id: 'log-${DateTime.now().millisecondsSinceEpoch}',
          assetId: assetId,
          action: newStatus == AssetStatus.maintenance 
              ? AssetAction.maintenance 
              : (newStatus == AssetStatus.assigned ? AssetAction.assigned : AssetAction.returned),
          timestamp: DateTime.now(),
          performedByUserId: 'current-user',
          notes: notes,
        ));
      _emit();
    }
  }

  @override
  Future<List<Asset>> getAssetsByUserId(String userId) async {
    return _assets.where((a) => a.assignedUserId == userId).toList();
  }

  @override
  Future<Map<String, int>> getAssetStats() async {
    return {
      'total': 0,
      'assigned': 0,
      'available': 0,
      'maintenance': 0,
    };
  }
  final _controller = StreamController<List<Asset>>.broadcast();
  final List<Asset> _assets = [];
  final List<AssetHistoryLog> _history = [];

  AssetRepositoryMock() {
    _seedMockData();
  }

  void _seedMockData() {
    _assets.addAll([
      Asset(
        id: '1',
        name: 'MacBook Pro M4 Pro',
        serialNumber: 'C02G123456',
        uiaNumber: 'UIA-1001',
        sectionId: 'computers',
        locationId: 'lab_1',
        unitOfMeasureId: 'Piece',
        status: AssetStatus.assigned,
        assignedUserId: 'user_123',
        assignedDate: DateTime.now().subtract(const Duration(days: 30)),
        createdAt: DateTime.now().subtract(const Duration(days: 365)),
        imageUrl: 'https://placehold.co/600x400/png',
        customNotes: 'Assigned to John Doe',
      ),
      Asset(
        id: '2',
        name: 'Dell Latitude 5420',
        serialNumber: 'DL-987654',
        uiaNumber: 'UIA-1002',
        sectionId: 'computers',
        locationId: 'storage_room',
        unitOfMeasureId: 'Piece',
        status: AssetStatus.available,
        createdAt: DateTime.now().subtract(const Duration(days: 100)),
        imageUrl: 'https://placehold.co/600x400/png',
        customNotes: 'Freshly imaged',
      ),
      Asset(
        id: '3',
        name: 'Epson Projector',
        serialNumber: 'EP-456789',
        uiaNumber: 'UIA-2001',
        sectionId: 'av_equipment',
        locationId: 'conference_room_a',
        unitOfMeasureId: 'Piece',
        status: AssetStatus.maintenance,
        createdAt: DateTime.now().subtract(const Duration(days: 500)),
        imageUrl: 'https://placehold.co/600x400/png',
        customNotes: 'Bulb needs replacement',
      ),
      Asset(
        id: '4',
        name: 'Cisco Switch 2960',
        serialNumber: 'CS-112233',
        uiaNumber: 'UIA-3001',
        sectionId: 'networking',
        locationId: 'server_room',
        unitOfMeasureId: 'Piece',
        status: AssetStatus.available,
        createdAt: DateTime.now().subtract(const Duration(days: 200)),
        imageUrl: 'https://placehold.co/600x400/png',
        customNotes: '',
      ),
      Asset(
        id: '5',
        name: 'Herman Miller Chair',
        serialNumber: 'HM-998877',
        uiaNumber: 'UIA-4001',
        sectionId: 'furniture',
        locationId: 'office_101',
        unitOfMeasureId: 'Piece',
        status: AssetStatus.maintenance, 
        createdAt: DateTime.now().subtract(const Duration(days: 600)),
        imageUrl: 'https://placehold.co/600x400/png',
        customNotes: 'Armrest broken',
      ),
    ]);
  }

  void _emit() {
    _controller.add(List.unmodifiable(_assets));
  }

  @override
  Future<List<Asset>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
  }) async {
    var assets = _assets.where((asset) {
      if (status != null && asset.status != status) return false;
      if (locationId != null && asset.locationId != locationId) return false;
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
  Future<Asset> getAssetById(String id) async {
    return _assets.firstWhere((a) => a.id == id);
  }

  @override
  Future<void> addAsset(Asset asset) async {
    _assets.add(asset);
    _emit();
  }

  @override
  Future<void> addAssets(List<Asset> assets) async {
    _assets.addAll(assets);
    _emit();
  }

  @override
  Future<void> updateAsset(Asset asset) async {
    final index = _assets.indexWhere((a) => a.id == asset.id);
    if (index != -1) {
      _assets[index] = asset;
      _emit();
    } else {
      throw Exception("Asset not found");
    }
  }

  @override
  Future<void> deleteAsset(String id) async {
    final index = _assets.indexWhere((a) => a.id == id);
    if (index != -1) {
      final asset = _assets[index];
      _assets[index] = Asset(
        id: asset.id,
        name: asset.name,
        serialNumber: asset.serialNumber,
        uiaNumber: asset.uiaNumber,
        sectionId: asset.sectionId,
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
      _emit();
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
             _assets[i] = Asset(
                id: asset.id,
                name: asset.name,
                serialNumber: asset.serialNumber,
                uiaNumber: asset.uiaNumber,
                sectionId: asset.sectionId,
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
    _emit();
  }

  @override
  Future<List<AssetHistoryLog>> getAssetHistory(String assetId) async {
    return _history.where((log) => log.assetId == assetId).toList();
  }

  @override
  Future<void> logHistory(AssetHistoryLog log) async {
    _history.add(log);
  }

  @override
  Future<void> logHistoryBatch(List<AssetHistoryLog> logs) async {
    _history.addAll(logs);
  }

  @override
  Future<List<AssetHistoryLog>> getHistoryByUserId(String userId) async {
    return _history.where((log) => log.performedByUserId == userId || log.targetUserId == userId).toList();
  }
  
  @override
  Future<List<AssetHistoryLog>> getRecentHistory({int limit = 5}) async {
    final sortedLogs = List<AssetHistoryLog>.from(_history)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sortedLogs.take(limit).toList();
  }

  @override
  Future<void> changeAssetStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {
    AssetStatus newStatus;
    switch (status) {
      case 'available': newStatus = AssetStatus.available; break;
      case 'assigned': newStatus = AssetStatus.assigned; break;
      case 'maintenance': newStatus = AssetStatus.maintenance; break;
      case 'lost': newStatus = AssetStatus.lost; break;
      case 'writtenOff': newStatus = AssetStatus.writtenOff; break;
      default: newStatus = AssetStatus.available;
    }
    await updateAssetStatus(assetId, newStatus, notes ?? '');
  }
}
