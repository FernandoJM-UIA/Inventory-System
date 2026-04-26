import '../entities/level.dart';

abstract class LevelRepository {
  Future<List<Level>> getLevels();
  Future<Level?> getLevelById(String id);
  Future<void> createLevel(Level level);
  Future<void> updateLevel(Level level);
  Future<void> deleteLevel(String id);
}
