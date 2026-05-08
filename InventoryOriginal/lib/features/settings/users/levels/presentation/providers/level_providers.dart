import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/level.dart';
import '../../domain/repositories/level_repository.dart';
import '../../data/datasources/level_datasource.dart';
import '../../data/repositories/level_repository_impl.dart';

import '../../../../../../core/providers/network_providers.dart';
import '../../data/datasources/level_api_datasource.dart';

final levelDataSourceProvider = Provider<LevelDataSource>((ref) {
  return LevelApiDataSource(ref.watch(apiClientProvider));
});

final levelRepositoryProvider = Provider<LevelRepository>((ref) {
  return LevelRepositoryImpl(ref.watch(levelDataSourceProvider));
});

final levelListControllerProvider = StateNotifierProvider<LevelListController, AsyncValue<List<Level>>>((ref) {
  return LevelListController(ref.watch(levelRepositoryProvider));
});

class LevelListController extends StateNotifier<AsyncValue<List<Level>>> {
  final LevelRepository _repository;

  LevelListController(this._repository) : super(const AsyncValue.loading()) {
    loadLevels();
  }

  Future<void> loadLevels() async {
    state = const AsyncValue.loading();
    try {
      final levels = await _repository.getLevels();
      state = AsyncValue.data(levels);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createLevel(Level level) async {
    try {
      await _repository.createLevel(level);
      await loadLevels();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateLevel(Level level) async {
    try {
      await _repository.updateLevel(level);
      await loadLevels();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteLevel(String id) async {
    try {
      await _repository.deleteLevel(id);
      await loadLevels();
    } catch (e) {
      rethrow;
    }
  }
}
