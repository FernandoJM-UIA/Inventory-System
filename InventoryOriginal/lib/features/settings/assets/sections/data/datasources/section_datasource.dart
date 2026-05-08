import '../models/section_model.dart';

abstract class SectionDatasource {
  Future<List<SectionModel>> getSections();
  Future<SectionModel?> getSectionById(String id);
  Future<void> createSection(SectionModel section);
  Future<void> updateSection(SectionModel section);
  Future<void> deleteSection(String id);
}
