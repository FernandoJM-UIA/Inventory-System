import '../../domain/entities/level.dart';
import '../../domain/repositories/level_repository.dart';
import '../datasources/level_datasource.dart';
import '../models/level_model.dart';

class LevelRepositoryImpl implements LevelRepository {
  final LevelDataSource dataSource;

  LevelRepositoryImpl(this.dataSource);

  @override
  Future<List<Level>> getLevels() async {
    return await dataSource.getLevels();
  }

  @override
  Future<Level?> getLevelById(String id) async {
    return await dataSource.getLevelById(id);
  }

  @override
  Future<void> createLevel(Level level) async {
    final model = LevelModel.fromEntity(level);
    await dataSource.createLevel(model);
  }

  @override
  Future<void> updateLevel(Level level) async {
    final model = LevelModel.fromEntity(level);
    await dataSource.updateLevel(model);
  }

  @override
  Future<void> deleteLevel(String id) async {
    await dataSource.deleteLevel(id);
  }
}
