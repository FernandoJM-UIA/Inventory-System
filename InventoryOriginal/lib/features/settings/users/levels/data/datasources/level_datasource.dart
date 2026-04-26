
import '../models/level_model.dart';

abstract class LevelDataSource {
  Future<List<LevelModel>> getLevels();
  Future<LevelModel?> getLevelById(String id);
  Future<void> createLevel(LevelModel level);
  Future<void> updateLevel(LevelModel level);
  Future<void> deleteLevel(String id);
}

class LevelInMemoryDataSource implements LevelDataSource {
  final List<LevelModel> _levels = [
    const LevelModel(id: 'lvl-1', name: 'Junior', rank: 1, description: 'Entry level'),
    const LevelModel(id: 'lvl-2', name: 'Mid-Senior', rank: 2, description: 'Experienced'),
    const LevelModel(id: 'lvl-3', name: 'Senior', rank: 3, description: 'Lead / Expert'),
    const LevelModel(id: 'lvl-4', name: 'Manager', rank: 4, description: 'Team Lead'),
  ];

  @override
  Future<List<LevelModel>> getLevels() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return List.from(_levels);
  }

  @override
  Future<LevelModel?> getLevelById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    try {
      return _levels.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createLevel(LevelModel level) async {
     await Future.delayed(const Duration(milliseconds: 500));
     _levels.add(level);
  }

  @override
  Future<void> updateLevel(LevelModel level) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _levels.indexWhere((l) => l.id == level.id);
    if (index >= 0) {
      _levels[index] = level;
    } else {
      throw Exception('Level not found');
    }
  }

  @override
  Future<void> deleteLevel(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _levels.removeWhere((l) => l.id == id);
  }
}
