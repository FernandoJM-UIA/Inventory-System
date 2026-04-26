
import '../models/department_model.dart';

abstract class DepartmentDataSource {
  Future<List<DepartmentModel>> getDepartments();
  Future<DepartmentModel?> getDepartmentById(String id);
  Future<void> createDepartment(DepartmentModel department);
  Future<void> updateDepartment(DepartmentModel department);
  Future<void> deleteDepartment(String id);
}

class DepartmentInMemoryDataSource implements DepartmentDataSource {
  final List<DepartmentModel> _departments = [
    const DepartmentModel(id: 'dep-1', name: 'IT', description: 'Information Technology'),
    const DepartmentModel(id: 'dep-2', name: 'HR', description: 'Human Resources'),
    const DepartmentModel(id: 'dep-3', name: 'Sales', description: 'Sales & Marketing'),
    const DepartmentModel(id: 'dep-4', name: 'Operations', description: 'Logistics & Ops'),
  ];

  @override
  Future<List<DepartmentModel>> getDepartments() async {
    await Future.delayed(const Duration(milliseconds: 500)); // Sim network
    return List.from(_departments);
  }

  @override
  Future<DepartmentModel?> getDepartmentById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    try {
      return _departments.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createDepartment(DepartmentModel department) async {
     await Future.delayed(const Duration(milliseconds: 500));
     _departments.add(department);
  }

  @override
  Future<void> updateDepartment(DepartmentModel department) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _departments.indexWhere((d) => d.id == department.id);
    if (index >= 0) {
      _departments[index] = department;
    } else {
      throw Exception('Department not found');
    }
  }

  @override
  Future<void> deleteDepartment(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _departments.removeWhere((d) => d.id == id);
  }
}
