import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';
import '../../data/repositories/section_repository_impl.dart';

// Datasource Provider 
// (We could separate datasource file like Locations, but I combined it in repo impl file for brevity in previous step. 
// Let's check where I put SectionDatasource. It was in `section_repository_impl.dart` or separate? 
// I put it in `data/repositories/section_repository_impl.dart` in the `write_to_file` call 305.
// Wait, Step 305 says `SectionRepositoryImpl` but the code content had `SectionDatasource` abstract class AND `SectionInMemoryDatasource` implementation AND `SectionRepositoryImpl` in one file?
// Let me double check Step 305 content.
// Yes: `// Datasource`, `abstract class SectionDatasource`, `class SectionInMemoryDatasource`, `class SectionRepositoryImpl` ALL in `lib/features/settings/asset_configuration/sections/data/repositories/section_repository_impl.dart`.
// This is slightly messy but works. Ideally I should have separated them. 
// However, I can just import that file.


final sectionDatasourceProvider = Provider<SectionDatasource>((ref) {
  return SectionInMemoryDatasource();
});

final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  final datasource = ref.watch(sectionDatasourceProvider);
  return SectionRepositoryImpl(datasource);
});

class SectionListController extends StateNotifier<AsyncValue<List<Section>>> {
  final SectionRepository _repository;

  SectionListController(this._repository) : super(const AsyncValue.loading()) {
    loadSections();
  }

  Future<void> loadSections() async {
    try {
      state = const AsyncValue.loading();
      final sections = await _repository.getSections();
      state = AsyncValue.data(sections);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addSection(String name, String? description) async {
    try {
      final newSection = Section(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        description: description,
        isActive: true,
      );
      await _repository.createSection(newSection);
      await loadSections();
    } catch (e) {
      await loadSections();
      rethrow;
    }
  }

   Future<void> updateSection(Section section) async {
    try {
      await _repository.updateSection(section);
      await loadSections();
    } catch (e) {
      await loadSections();
      rethrow;
    }
  }

  Future<void> deleteSection(String id) async {
    try {
      await _repository.deleteSection(id);
      await loadSections();
    } catch (e) {
      await loadSections();
      rethrow;
    }
  }
}

final sectionListControllerProvider = StateNotifierProvider.autoDispose<SectionListController, AsyncValue<List<Section>>>((ref) {
  final repository = ref.watch(sectionRepositoryProvider);
  return SectionListController(repository);
});
