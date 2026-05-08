import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/department.dart';
import '../../domain/repositories/department_repository.dart';
import '../../data/datasources/department_datasource.dart';
import '../../data/repositories/department_repository_impl.dart';
import '../../../../../../core/providers/network_providers.dart';
import '../../data/datasources/department_api_datasource.dart';

// 1. Data Source
final departmentDataSourceProvider = Provider<DepartmentDataSource>((ref) {
  return DepartmentApiDataSource(ref.watch(apiClientProvider));
});

// 2. Repository
final departmentRepositoryProvider = Provider<DepartmentRepository>((ref) {
  return DepartmentRepositoryImpl(ref.watch(departmentDataSourceProvider));
});

// 3. Controller
final departmentListControllerProvider = StateNotifierProvider<DepartmentListController, AsyncValue<List<Department>>>((ref) {
  return DepartmentListController(ref.watch(departmentRepositoryProvider));
});

class DepartmentListController extends StateNotifier<AsyncValue<List<Department>>> {
  final DepartmentRepository _repository;

  DepartmentListController(this._repository) : super(const AsyncValue.loading()) {
    loadDepartments();
  }

  Future<void> loadDepartments() async {
    state = const AsyncValue.loading();
    try {
      final departments = await _repository.getDepartments();
      state = AsyncValue.data(departments);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createDepartment(Department department) async {
    try {
      await _repository.createDepartment(department);
      await loadDepartments();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateDepartment(Department department) async {
    try {
      await _repository.updateDepartment(department);
      await loadDepartments();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteDepartment(String id) async {
    try {
      await _repository.deleteDepartment(id);
      await loadDepartments();
    } catch (e) {
      rethrow;
    }
  }
}
