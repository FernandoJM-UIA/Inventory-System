import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/asset_repository.dart';
import 'asset_details_controller.dart';
import 'asset_controller.dart';
import '../providers/asset_providers.dart';

abstract class AssetActionState {
  const AssetActionState();
}

class AssetActionInitial extends AssetActionState {
  const AssetActionInitial();
}

class AssetActionLoading extends AssetActionState {
  const AssetActionLoading();
}

class AssetActionSuccess extends AssetActionState {
  final String message;
  const AssetActionSuccess(this.message);
}

class AssetActionError extends AssetActionState {
  final String message;
  const AssetActionError(this.message);
}

class AssetActionController extends StateNotifier<AssetActionState> {
  final AssetRepository _repository;
  final Ref _ref;

  AssetActionController(this._repository, this._ref) : super(const AssetActionInitial());

  Future<void> assignAsset({
    required String assetId,
    required String userId,
    String? notes,
  }) async {
    await _performAction(
      assetId: assetId,
      status: 'assigned',
      assignedTo: userId,
      notes: notes,
      successMessage: 'Asset assigned successfully',
    );
  }

  Future<void> returnAsset({
    required String assetId,
    String? notes,
  }) async {
    await _performAction(
      assetId: assetId,
      status: 'available',
      notes: notes,
      successMessage: 'Asset returned to stock',
    );
  }

  Future<void> setMaintenance({
    required String assetId,
    String? notes,
  }) async {
    await _performAction(
      assetId: assetId,
      status: 'maintenance',
      notes: notes,
      successMessage: 'Asset sent to maintenance',
    );
  }

  Future<void> generalStatusUpdate({
    required String assetId,
    required String status,
    String? notes,
  }) async {
    await _performAction(
      assetId: assetId,
      status: status,
      notes: notes,
      successMessage: 'Asset status updated successfully',
    );
  }

  Future<void> _performAction({
    required String assetId,
    required String status,
    String? assignedTo,
    String? notes,
    required String successMessage,
  }) async {
    state = const AssetActionLoading();

    try {
      await _repository.changeAssetStatus(
        assetId: assetId,
        status: status,
        assignedTo: assignedTo,
        notes: notes,
      );

      state = AssetActionSuccess(successMessage);

      // Refresh data
      _ref.read(assetDetailsControllerProvider.notifier).loadAssetDetails(assetId);
      _ref.read(assetControllerProvider.notifier).loadAssets();
      
    } catch (e) {
      state = AssetActionError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  void reset() {
    state = const AssetActionInitial();
  }
}
