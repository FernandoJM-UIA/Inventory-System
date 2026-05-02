import '../../../../core/errors/failures.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_history_log.dart';
import '../../domain/repositories/asset_repository.dart';
import '../datasources/asset_datasource.dart';
import '../models/asset_model.dart';
import '../models/asset_history_log_model.dart';

import 'package:uuid/uuid.dart';
import '../../../../features/auth/domain/repositories/auth_repository.dart';

class AssetRepositoryImpl implements AssetRepository {
  final AssetDataSource dataSource;
  final AuthRepository authRepository;

  AssetRepositoryImpl({
    required this.dataSource,
    required this.authRepository,
  });

  @override
  Future<List<Asset>> getAssets({
    AssetStatus? status,
    String? locationId,
    int? page,
    String? search,
  }) async {
    try {
      final models = await dataSource.getAssets(
        status: status,
        locationId: locationId,
        page: page,
        search: search,
      );
      return models;
    } catch (e) {
      throw const ServerFailure('Failed to fetch assets');
    }
  }

  @override
  Future<Asset> getAssetById(String id) async {
    try {
      final model = await dataSource.getAssetById(id);
      return model;
    } catch (e) {
      throw const ServerFailure('Failed to fetch asset detail');
    }
  }

  @override
  Future<void> addAsset(Asset asset) async {
    try {
      final model = AssetModel.fromEntity(asset);
      await dataSource.addAsset(model);

      // Automatic History Log
      final user = await authRepository.getCurrentUser();
      if (user != null) {
        final log = AssetHistoryLog(
          id: const Uuid().v4(),
          assetId: asset.id,
          action: AssetAction.created,
          performedByUserId: user.id,
          timestamp: DateTime.now(),
          notes: 'Asset created via App',
        );
        await logHistory(log);
      }
    } catch (e) {
      throw const ServerFailure('Failed to add asset');
    }
  }

  @override
  Future<void> addAssets(List<Asset> assets) async {
    try {
      final models = assets.map((a) => AssetModel.fromEntity(a)).toList();
      await dataSource.addAssets(models);
    } catch (e) {
      throw const ServerFailure('Failed to batch add assets');
    }
  }

  @override
  Future<void> updateAsset(Asset asset) async {
    try {
      final model = AssetModel.fromEntity(asset);
      await dataSource.updateAsset(model);

      // Automatic History Log
      final user = await authRepository.getCurrentUser();
      if (user != null) {
        final log = AssetHistoryLog(
          id: const Uuid().v4(),
          assetId: asset.id,
          action: AssetAction.updated, // Changed from maintenance
          performedByUserId: user.id,
          timestamp: DateTime.now(),
          notes: 'Asset updated via App',
        );
        await logHistory(log);
      }
    } catch (e) {
      throw const ServerFailure('Failed to update asset');
    }
  }

  @override
  Future<void> deleteAsset(String id) async {
    try {
      await dataSource.deleteAsset(id);
    } catch (e) {
      throw const ServerFailure('Failed to delete asset');
    }
  }

  @override
  Future<void> deleteAssets(List<String> ids) async {
    try {
      await dataSource.deleteAssets(ids);
    } catch (e) {
      throw const ServerFailure('Failed to bulk delete assets');
    }
  }

  @override
  Future<List<AssetHistoryLog>> getAssetHistory(String assetId) async {
    try {
      final models = await dataSource.getAssetHistory(assetId);
      return models;
    } catch (e) {
      throw const ServerFailure('Failed to fetch asset history');
    }
  }

  @override
  Future<void> logHistory(AssetHistoryLog log) async {
    try {
      final model = AssetHistoryLogModel.fromEntity(log);
      await dataSource.logHistory(model);
    } catch (e) {
      throw const ServerFailure('Failed to log history');
    }
  }

  @override
  Future<void> logHistoryBatch(List<AssetHistoryLog> logs) async {
    try {
      final models = logs.map((l) => AssetHistoryLogModel.fromEntity(l)).toList();
      await dataSource.logHistoryBatch(models);
    } catch (e) {
      throw const ServerFailure('Failed to batch log history');
    }
  }

  @override
  Future<void> batchAssignAssets(List<String> assetIds, String userId, DateTime? deadline, String notes) async {
    try {
      final currentUser = await authRepository.getCurrentUser();
      if (currentUser == null) throw const ServerFailure('User not logged in');

      for (final assetId in assetIds) {
        // 1. Get current asset
        final assets = await dataSource.getAssets();
        final assetModel = assets.firstWhere((a) => a.id == assetId);
        final asset = assetModel.toEntity();

        // 2. Update Asset
        final updatedAsset = Asset(
          id: asset.id,
          name: asset.name,
          serialNumber: asset.serialNumber,
          uiaNumber: asset.uiaNumber,
          sectionId: asset.sectionId,
          locationId: asset.locationId,
          unitOfMeasureId: asset.unitOfMeasureId,
          status: AssetStatus.assigned,
          assignedUserId: userId,
          assignedDate: DateTime.now(),
          deadlineDate: deadline,
          imageUrl: asset.imageUrl,
          createdAt: asset.createdAt,
          customNotes: asset.customNotes,
        );
        
        await dataSource.updateAsset(AssetModel.fromEntity(updatedAsset));

        // 3. Log History
        final log = AssetHistoryLog(
          id: const Uuid().v4(),
          assetId: asset.id,
          action: AssetAction.assigned,
          performedByUserId: currentUser.id,
          targetUserId: userId,
          timestamp: DateTime.now(),
          notes: notes.isNotEmpty ? 'Batch Assignment: $notes' : 'Batch Assignment',
        );
        await logHistory(log);
      }
    } catch (e) {
      throw const ServerFailure('Failed to batch assign assets');
    }
  }

  @override
  Future<void> returnAsset(String assetId, String notes) async {
    await updateAssetStatus(assetId, AssetStatus.available, notes);
  }

  @override
  Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes) async {
    try {
      final currentUser = await authRepository.getCurrentUser();
      if (currentUser == null) throw const ServerFailure('User not logged in');

      // 1. Get current asset
      final assets = await dataSource.getAssets();
      final assetModel = assets.firstWhere((a) => a.id == assetId);
      final asset = assetModel.toEntity();

      // 2. Update Asset
      final updatedAsset = Asset(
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

      await dataSource.updateAsset(AssetModel.fromEntity(updatedAsset));

      // 3. Log History
      final log = AssetHistoryLog(
        id: const Uuid().v4(),
        assetId: asset.id,
        action: newStatus == AssetStatus.maintenance 
            ? AssetAction.maintenance 
            : (newStatus == AssetStatus.assigned ? AssetAction.assigned : AssetAction.returned),
        performedByUserId: currentUser.id,
        targetUserId: asset.assignedUserId,
        timestamp: DateTime.now(),
        notes: notes.isNotEmpty ? 'Status Update: $notes' : 'Status Updated to ${newStatus.toString().split('.').last}',
      );
      await logHistory(log);

    } catch (e) {
      throw const ServerFailure('Failed to update asset status');
    }
  }

  @override
  Future<List<Asset>> getAssetsByUserId(String userId) async {
    try {
      final assets = await dataSource.getAssets();
      return assets
          .where((model) => model.assignedUserId == userId)
          .map((model) => model.toEntity())
          .toList();
    } catch (e) {
      throw const ServerFailure('Failed to fetch user assets');
    }
  }

  @override
  Future<Map<String, int>> getAssetStats() async {
    try {
      final assets = await dataSource.getAssets();
      return {
        'total': assets.length,
        'assigned': assets.where((a) => a.status.toString().split('.').last == 'assigned').length,
        'available': assets.where((a) => a.status.toString().split('.').last == 'available').length,
        'maintenance': assets.where((a) => a.status.toString().split('.').last == 'maintenance').length,
      };
    } catch (e) {
      throw const ServerFailure('Failed to fetch stats');
    }
  }

  @override
  Future<List<AssetHistoryLog>> getHistoryByUserId(String userId) async {
    try {
      final models = await dataSource.getHistoryByUserId(userId);
      return models;
    } catch (e) {
      throw const ServerFailure('Failed to fetch user history');
    }
  }

  @override
  Future<List<AssetHistoryLog>> getRecentHistory({int limit = 5}) async {
    try {
      final models = await dataSource.getRecentHistory(limit: limit);
      return models;
    } catch (e) {
      throw const ServerFailure('Failed to fetch recent history');
    }
  }

  @override
  Future<void> changeAssetStatus({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
  }) async {
    try {
      await dataSource.changeStatus(
        assetId: assetId,
        status: status,
        assignedTo: assignedTo,
        notes: notes,
      );
    } catch (e) {
      throw const ServerFailure('Failed to change asset status');
    }
  }
}
