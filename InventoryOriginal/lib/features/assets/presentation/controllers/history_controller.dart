import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/asset_history_log.dart';
import '../../domain/repositories/asset_repository.dart';

abstract class HistoryState {
  const HistoryState();
}

class HistoryInitial extends HistoryState {
  const HistoryInitial();
}

class HistoryLoading extends HistoryState {
  const HistoryLoading();
}

class HistoryLoaded extends HistoryState {
  final List<AssetHistoryLog> logs;
  const HistoryLoaded(this.logs);
}

class HistoryError extends HistoryState {
  final String message;
  const HistoryError(this.message);
}

class HistoryController extends StateNotifier<HistoryState> {
  final AssetRepository _repository;

  HistoryController(this._repository) : super(const HistoryInitial());

  Future<void> loadHistory(String assetId) async {
    state = const HistoryLoading();
    try {
      final logs = await _repository.getAssetHistory(assetId);
      // Sort by timestamp descending
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      state = HistoryLoaded(logs);
    } catch (e) {
      state = HistoryError(e.toString());
    }
  }

  Future<void> loadUserHistory(String userId) async {
    state = const HistoryLoading();
    try {
      final logs = await _repository.getHistoryByUserId(userId);
      // Sort by timestamp descending
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      state = HistoryLoaded(logs);
    } catch (e) {
      state = HistoryError(e.toString());
    }
  }

  Future<void> addLog(AssetHistoryLog log) async {
    try {
      await _repository.logHistory(log);
      await loadHistory(log.assetId);
    } catch (e) {
      state = HistoryError(e.toString());
    }
  }
}
