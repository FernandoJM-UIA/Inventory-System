import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../domain/entities/asset.dart';
import '../../data/models/asset_model.dart';
import '../../../../core/network/exceptions/api_exception.dart';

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
      await loadAssets(); 
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> updateAsset(Asset asset) async {
    try {
      await _repository.updateAsset(asset);
      await loadAssets(); 
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteAsset(String id) async {
    try {
      await _repository.deleteAsset(id);
      await loadAssets();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteAssets(List<String> ids) async {
    try {
      await _repository.deleteAssets(ids);
      await loadAssets();
    } catch (e) {
      _handleError(e);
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
      _handleError(e);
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
      _handleError(e);
      rethrow;
    }
  }

  void _handleError(Object e) {
    String message = e.toString();

    // 1. Unwrap DioException to get the inner domain exception (ApiException)
    if (e is DioException) {
      if (e.error != null) {
        return _handleError(e.error!); // Recurse with the actual error
      }
      message = e.message ?? "A network error occurred.";
    }

    // 2. Handle ValidationException (422) with field-specific details
    if (e is ValidationException) {
      final buffer = StringBuffer();
      e.errors.forEach((field, errors) {
        for (var error in errors) {
          buffer.writeln(error);
        }
      });
      message = buffer.toString().trim();
      if (message.isEmpty) message = e.message;
    } 
    else if (e is ForbiddenException) {
      message = "You do not have permission to perform this action.";
    } else if (e is NotFoundException) {
      message = "The requested resource was not found.";
    }
    // 3. Handle generic ApiException or other domain exceptions
    else if (e is ApiException) {
      message = e.message;
    }

    // 4. Final Cleanup
    if (message.contains('DioException') && message.contains('null')) {
      message = "A network error occurred. Please check your connection.";
    }

    if (message.startsWith('Exception: ')) {
      message = message.replaceFirst('Exception: ', '');
    }
    if (message.startsWith('ApiException: ')) {
      message = message.replaceFirst('ApiException: ', '');
    }

    state = AssetError(message);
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
