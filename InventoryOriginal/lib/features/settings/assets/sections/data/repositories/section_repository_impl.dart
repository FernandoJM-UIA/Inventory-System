import '../models/section_model.dart';
import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';

// Datasource
abstract class SectionDatasource {
  Future<List<SectionModel>> getSections();
  Future<SectionModel?> getSectionById(String id);
  Future<void> createSection(SectionModel section);
  Future<void> updateSection(SectionModel section);
  Future<void> deleteSection(String id);
}

class SectionInMemoryDatasource implements SectionDatasource {
  final List<SectionModel> _sections = [
    const SectionModel(id: '1', name: 'Aisle 1', description: 'Electronics', isActive: true),
    const SectionModel(id: '2', name: 'Rack B', description: 'Heavy Machinery', isActive: true),
    const SectionModel(id: '3', name: 'Cold Storage', description: 'Perishables', isActive: true),
  ];

  @override
  Future<List<SectionModel>> getSections() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_sections);
  }

  @override
  Future<SectionModel?> getSectionById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _sections.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createSection(SectionModel section) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _sections.add(section);
  }

  @override
  Future<void> updateSection(SectionModel section) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _sections.indexWhere((s) => s.id == section.id);
    if (index != -1) {
      _sections[index] = section;
    }
  }

  @override
  Future<void> deleteSection(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _sections.removeWhere((s) => s.id == id);
  }
}

// Repository Implementation
class SectionRepositoryImpl implements SectionRepository {
  final SectionDatasource datasource;

  SectionRepositoryImpl(this.datasource);

  @override
  Future<List<Section>> getSections({bool onlyActive = false}) async {
    final models = await datasource.getSections();
    if (onlyActive) {
      return models.where((s) => s.isActive).toList();
    }
    return models;
  }

  @override
  Future<Section?> getSectionById(String id) async {
    return await datasource.getSectionById(id);
  }

  @override
  Future<void> createSection(Section section) async {
    await datasource.createSection(SectionModel.fromEntity(section));
  }

  @override
  Future<void> updateSection(Section section) async {
    await datasource.updateSection(SectionModel.fromEntity(section));
  }

  @override
  Future<void> deleteSection(String id) async {
    await datasource.deleteSection(id);
  }
}
