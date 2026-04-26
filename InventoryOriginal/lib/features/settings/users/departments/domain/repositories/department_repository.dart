import '../entities/department.dart';

abstract class DepartmentRepository {
  Future<List<Department>> getDepartments();
  Future<Department?> getDepartmentById(String id);
  Future<void> createDepartment(Department department);
  Future<void> updateDepartment(Department department);
  Future<void> deleteDepartment(String id);
}
