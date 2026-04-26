import '../entities/section.dart';

abstract class SectionRepository {
  Future<List<Section>> getSections({bool onlyActive = false});
  Future<Section?> getSectionById(String id);
  Future<void> createSection(Section section);
  Future<void> updateSection(Section section);
  Future<void> deleteSection(String id);
}
