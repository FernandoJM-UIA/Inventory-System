import '../../domain/entities/department.dart';
import '../../domain/repositories/department_repository.dart';
import '../datasources/department_datasource.dart';
import '../models/department_model.dart';

class DepartmentRepositoryImpl implements DepartmentRepository {
  final DepartmentDataSource dataSource;

  DepartmentRepositoryImpl(this.dataSource);

  @override
  Future<List<Department>> getDepartments() async {
    return await dataSource.getDepartments();
  }

  @override
  Future<Department?> getDepartmentById(String id) async {
    return await dataSource.getDepartmentById(id);
  }

  @override
  Future<void> createDepartment(Department department) async {
    final model = DepartmentModel.fromEntity(department);
    await dataSource.createDepartment(model);
  }

  @override
  Future<void> updateDepartment(Department department) async {
    final model = DepartmentModel.fromEntity(department);
    await dataSource.updateDepartment(model);
  }

  @override
  Future<void> deleteDepartment(String id) async {
    await dataSource.deleteDepartment(id);
  }
}
