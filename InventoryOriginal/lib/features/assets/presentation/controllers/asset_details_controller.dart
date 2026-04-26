import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/repositories/asset_repository.dart';

abstract class AssetDetailsState {
  const AssetDetailsState();
}

class AssetDetailsInitial extends AssetDetailsState {
  const AssetDetailsInitial();
}

class AssetDetailsLoading extends AssetDetailsState {
  const AssetDetailsLoading();
}

class AssetDetailsLoaded extends AssetDetailsState {
  final Asset asset;
  final List<AssetHistoryLog> history;
  const AssetDetailsLoaded(this.asset, this.history);
}

class AssetDetailsError extends AssetDetailsState {
  final String message;
  const AssetDetailsError(this.message);
}

class AssetDetailsController extends StateNotifier<AssetDetailsState> {
  final AssetRepository _repository;

  AssetDetailsController(this._repository) : super(const AssetDetailsInitial());

  Future<void> loadAssetDetails(String assetId) async {
    state = const AssetDetailsLoading();
    try {
      final asset = await _repository.getAssetById(assetId);
      final history = await _repository.getAssetHistory(assetId);
      state = AssetDetailsLoaded(asset, history);
    } catch (e) {
      state = AssetDetailsError(e.toString());
    }
  }
}
