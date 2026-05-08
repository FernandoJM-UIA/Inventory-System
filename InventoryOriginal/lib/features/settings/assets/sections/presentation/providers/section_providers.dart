import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/settings/assets/sections/domain/entities/section.dart';
import 'package:inventory_ibero/features/settings/assets/sections/domain/repositories/section_repository.dart';
import 'package:inventory_ibero/features/settings/assets/sections/data/repositories/section_repository_impl.dart';
import 'package:inventory_ibero/core/providers/network_providers.dart';
import 'package:inventory_ibero/features/settings/assets/sections/data/datasources/section_api_datasource.dart';
import 'package:inventory_ibero/features/settings/assets/sections/data/datasources/section_datasource.dart';

// Datasource Provider 
final sectionDatasourceProvider = Provider<SectionDatasource>((ref) {
  return SectionApiDataSource(ref.watch(apiClientProvider));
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
