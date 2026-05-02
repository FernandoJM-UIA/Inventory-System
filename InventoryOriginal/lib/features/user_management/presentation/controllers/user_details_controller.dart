import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset.dart';
import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import 'package:inventory_ibero/features/assets/domain/repositories/asset_repository.dart';
import 'package:inventory_ibero/features/users/domain/repositories/user_history_repository.dart';

class UserDetailsState {
  final List<Asset> currentAssignments;
  final List<AssetHistoryLog> history;
  final bool isLoading;
  final String? error;

  UserDetailsState({
    this.currentAssignments = const [],
    this.history = const [],
    this.isLoading = false,
    this.error,
  });

  UserDetailsState copyWith({
    List<Asset>? currentAssignments,
    List<AssetHistoryLog>? history,
    bool? isLoading,
    String? error,
  }) {
    return UserDetailsState(
      currentAssignments: currentAssignments ?? this.currentAssignments,
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class UserDetailsController extends StateNotifier<UserDetailsState> {
  final AssetRepository _assetRepository;
  final UserHistoryRepository _historyRepository;

  UserDetailsController(this._assetRepository, this._historyRepository) : super(UserDetailsState());

  Future<void> loadDetails(String userId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final results = await Future.wait([
        _assetRepository.getAssetsByUserId(userId),
        _historyRepository.getUserHistory(userId),
      ]);

      state = state.copyWith(
        isLoading: false,
        currentAssignments: results[0] as List<Asset>,
        history: results[1] as List<AssetHistoryLog>,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}
