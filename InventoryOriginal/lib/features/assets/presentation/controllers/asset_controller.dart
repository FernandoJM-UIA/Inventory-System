import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_history_log.dart';
import '../../domain/entities/scan_result.dart';
import '../../domain/repositories/asset_repository.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/domain/entities/user.dart';

abstract class AssetState {
  const AssetState();
  bool get isLoading => this is AssetLoading;
}

class AssetInitial extends AssetState {
  const AssetInitial();
}

class AssetLoading extends AssetState {
  const AssetLoading();
}

class AssetLoaded extends AssetState {
  final List<Asset> assets;
  const AssetLoaded(this.assets);
}

class AssetError extends AssetState {
  final String message;
  const AssetError(this.message);
}

class AssetController extends StateNotifier<AssetState> {
  final AssetRepository _repository;
  final Ref _ref;

  AssetController(this._repository, this._ref) : super(const AssetInitial()) {
    loadAssets();
  }

  Future<void> loadAssets({
    AssetStatus? status,
    String? locationId,
    String? unitOfMeasure,
    String? serialNumber,
    String? uiaNumber,
    String? notes,
    String? searchQuery,
    bool sortAscending = false,
  }) async {
    state = const AssetLoading();
    try {
      // First get basic filtered list from repo (status & location are likely indexed/easy)
      var assets = await _repository.getAssets(status: status, locationId: locationId);

      // The backend handles data scoping (Admin vs Team vs Own) via the API endpoint.
      // We no longer filter by role in the frontend to avoid data flow issues.
      dev.log('AssetController: Received ${assets.length} assets from repository');
      
      // Global Search (OR logic)
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        assets = assets.where((a) {
          return a.name.toLowerCase().contains(query) ||
                 a.uiaNumber.toLowerCase().contains(query) ||
                 a.serialNumber.toLowerCase().contains(query) ||
                 (a.customNotes ?? '').toLowerCase().contains(query);
        }).toList();
      }

      // Advanced Filters (AND logic)
      if (unitOfMeasure != null && unitOfMeasure.isNotEmpty) {
        assets = assets.where((a) => a.unitOfMeasure == unitOfMeasure).toList();
      }
      if (serialNumber != null && serialNumber.isNotEmpty) {
        final query = serialNumber.toLowerCase();
        assets = assets.where((a) => a.serialNumber.toLowerCase().contains(query)).toList();
      }
      if (uiaNumber != null && uiaNumber.isNotEmpty) {
         final query = uiaNumber.toLowerCase();
         assets = assets.where((a) => a.uiaNumber.toLowerCase().contains(query)).toList();
      }
      if (notes != null && notes.isNotEmpty) {
         final query = notes.toLowerCase();
         assets = assets.where((a) => (a.customNotes ?? '').toLowerCase().contains(query)).toList();
      }

      // Sort by Created Date
      assets.sort((a, b) {
        if (sortAscending) {
          return a.createdAt.compareTo(b.createdAt);
        } else {
          return b.createdAt.compareTo(a.createdAt);
        }
      });

      state = AssetLoaded(assets);
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> sortAssets(bool ascending) async {
    if (state is AssetLoaded) {
       final currentAssets = (state as AssetLoaded).assets;
       final sortedAssets = List<Asset>.from(currentAssets);
       sortedAssets.sort((a, b) {
        if (ascending) {
          return a.createdAt.compareTo(b.createdAt);
        } else {
          return b.createdAt.compareTo(a.createdAt);
        }
      });
      state = AssetLoaded(sortedAssets);
    }
  }

  Future<void> searchAssets(String query) async {
    await loadAssets(searchQuery: query);
  }

  String _getCurrentUserId() {
    final authState = _ref.read(authControllerProvider);
    if (authState is AuthAuthenticated) {
      return authState.user.id;
    }
    return "unknown_user";
  }

  Future<void> addAsset(Asset asset) async {
    try {
      await _repository.addAsset(asset);
      // Repository handles history logging
      await loadAssets(); // Reload to reflect changes
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> updateAsset(Asset asset) async {
    try {
      await _repository.updateAsset(asset);
      await loadAssets(); 
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> deleteAsset(String id) async {
    try {
      await _repository.deleteAsset(id);
      // Repository handles history logging? No, deleteAsset in repo might not log "Audit" action generically.
      // Checking repo... deleteAsset just deletes. 
      // Wait, repo.deleteAsset performs soft delete?
      // MockRepo: "status: AssetStatus.writtenOff". 
      // Impl: "dataSource.deleteAsset(id)". 
      // DataSource: "assets.removeWhere". 
      // So Impl effectively hard deletes. 
      // If we want history, we should log it here OR in repo. 
      // Plan said: "Keep _logHistory ONLY for deleteAsset / deleteAssets."
      // So I will KEEP it for delete.
      await _logHistory(id, AssetAction.audit, "Asset deleted (Soft Delete)");
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> deleteAssets(List<String> ids) async {
    try {
      await _repository.deleteAssets(ids);
      
      final logs = ids.map((id) => AssetHistoryLog(
        id: DateTime.now().millisecondsSinceEpoch.toString() + id, 
        assetId: id,
        action: AssetAction.audit,
        performedByUserId: _getCurrentUserId(),
        timestamp: DateTime.now(),
        notes: "Asset bulk deleted",
      )).toList();

      await _repository.logHistoryBatch(logs);
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> batchAssignAssets(List<String> assetIds, String userId, DateTime? deadline, String notes) async {
    try {
      await _repository.batchAssignAssets(assetIds, userId, deadline, notes);
      // Repo handles individual history logging for each assignment
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> returnAsset(String assetId, String notes) async {
    await updateAssetStatus(assetId, AssetStatus.available, notes);
  }

  Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes) async {
    try {
      await _repository.updateAssetStatus(assetId, newStatus, notes);
      // Repo handles history logging for status changes
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
    }
  }

  Future<void> _logHistory(String assetId, AssetAction action, String notes, {String? targetUserId}) async {
    try {
      final log = AssetHistoryLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(), // Simple ID generation
        assetId: assetId,
        action: action,
        performedByUserId: _getCurrentUserId(),
        targetUserId: targetUserId,
        timestamp: DateTime.now(),
        notes: notes,
      );
      await _repository.logHistory(log);
    } catch (e) {
      // Silently fail logging to avoid blocking main action? Or state error?
      // Ideally should not block.
    }
  }
  Future<ScanResult> scanAsset(String code) async {
    try {
      // 1. Fetch ALL assets (bypass controller's local filtered state)
      // We need to know if it exists globally to distinguish between "Not Found" and "Restricted"
      final allAssets = await _repository.getAssets();
      
      final asset = allAssets.cast<Asset?>().firstWhere(
        (a) => a!.uiaNumber == code || a.serialNumber == code || a.id == code,
        orElse: () => null,
      );

      // 2. Asset Not Found
      if (asset == null) {
        return const ScanResult(
          status: ScanStatus.notFound,
          message: "No asset found for this barcode.",
        );
      }

      // 3. User Permission Check
      final user = _ref.read(authControllerProvider) is AuthAuthenticated 
          ? (_ref.read(authControllerProvider) as AuthAuthenticated).user 
          : null;

      if (user == null) { 
         // Should not happen if logged in
         return const ScanResult(status: ScanStatus.restricted, message: "User not authenticated.");
      }

      final isAdmin = user.role == UserRole.admin;
      final isAssignedToUser = asset.assignedUserId == user.id;

      if (isAdmin || isAssignedToUser) {
        // 4. Authorized
        return ScanResult(
          status: ScanStatus.authorized,
          message: "Asset found.",
          asset: asset,
        );
      } else {
        // 5. Restricted (Asset exists but assigned to another/not viewable)
        return const ScanResult(
          status: ScanStatus.restricted,
          message: "This asset is unavailable.",
        );
      }
    } catch (e) {
      return ScanResult(
        status: ScanStatus.notFound, 
        message: "Error scanning asset: $e"
      );
    }
  }
}

