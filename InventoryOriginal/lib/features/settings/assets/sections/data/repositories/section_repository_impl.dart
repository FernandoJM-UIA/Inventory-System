import '../models/section_model.dart';
import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';
import '../datasources/section_datasource.dart';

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
