import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset.dart';

import '../../domain/entities/bulk_status_result.dart';
import '../../domain/entities/scan_result.dart';
import '../../domain/repositories/asset_repository.dart';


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

  AssetController(this._repository) : super(const AssetInitial()) {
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
      // First get basic filtered list from repo (search & status are handled by backend)
      var assets = await _repository.getAssets(
        status: status, 
        locationId: locationId,
        search: searchQuery,
      );

      // The backend handles data scoping (Admin vs Team vs Own) via the API endpoint.
      // We no longer filter by role in the frontend to avoid data flow issues.
      dev.log('AssetController: Received ${assets.length} assets from repository');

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



  Future<void> addAsset(Asset asset) async {
    try {
      await _repository.addAsset(asset);
      // Repository handles history logging
      await loadAssets(); // Reload to reflect changes
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }

  Future<void> updateAsset(Asset asset) async {
    try {
      await _repository.updateAsset(asset);
      await loadAssets(); 
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }

  Future<void> deleteAsset(String id) async {
    try {
      await _repository.deleteAsset(id);
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }

  Future<void> deleteAssets(List<String> ids) async {
    try {
      await _repository.deleteAssets(ids);
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }

  Future<BulkStatusResult> bulkUpdateStatus({
    required List<String> assetIds,
    required String status,
    String? assignedTo,
    String? returnDeadline,
    String? notes,
  }) async {
    try {
      final result = await _repository.bulkUpdateStatus(
        assetIds: assetIds,
        status: status,
        assignedTo: assignedTo,
        returnDeadline: returnDeadline,
        notes: notes,
      );
      await loadAssets();
      return result;
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }

  Future<void> returnAsset(String assetId, String notes) async {
    await updateAssetStatus(assetId, AssetStatus.available, notes);
  }

  Future<void> updateAssetStatus(String assetId, AssetStatus newStatus, String notes) async {
    try {
      await _repository.updateAssetStatus(assetId, newStatus, notes);
      await loadAssets();
    } catch (e) {
      state = AssetError(e.toString());
      rethrow;
    }
  }
  Future<ScanResult> scanAsset(String code) async {
    try {
      final asset = await _repository.lookupAssetByUia(code);

      if (asset == null) {
        return const ScanResult(
          status: ScanStatus.notFound,
          message: 'No asset registered with this code.',
        );
      }

      return ScanResult(
        status: ScanStatus.authorized,
        message: 'Asset found.',
        asset: asset,
      );
    } catch (e) {
      // The ErrorInterceptor converts HTTP 403 → ForbiddenException
      // and HTTP 404 → NotFoundException. We match by runtime type.
      final errorMsg = e.toString().toLowerCase();
      if (errorMsg.contains('forbidden') || errorMsg.contains('403') ||
          errorMsg.contains('permission')) {
        return const ScanResult(
          status: ScanStatus.restricted,
          message: 'This asset is restricted. You do not have permission to view it.',
        );
      }
      if (errorMsg.contains('not found') || errorMsg.contains('404')) {
        return const ScanResult(
          status: ScanStatus.notFound,
          message: 'No asset registered with this code.',
        );
      }
      // Network/server error
      return ScanResult(
        status: ScanStatus.notFound,
        message: 'Could not reach the server. Please try again.',
      );
    }
  }
}
