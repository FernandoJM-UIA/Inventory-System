import '../../../../../core/errors/failures.dart';
import '../../domain/entities/role_permission.dart';
import '../../domain/entities/user_override.dart';
import '../../domain/repositories/role_repository.dart';
import '../datasources/role_remote_data_source.dart';

class RoleRepositoryImpl implements RoleRepository {
  final RoleRemoteDataSource dataSource;

  RoleRepositoryImpl(this.dataSource);

  @override
  Future<List<RoleSummary>> getRoles() async {
    try {
      return await dataSource.getRoles();
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<RoleDetail> getRoleById(String id) async {
    try {
      return await dataSource.getRoleById(id);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<List<Permission>> getAllPermissions() async {
    try {
      return await dataSource.getAllPermissions();
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<RoleSummary> createRole(String name, List<String> permissions) async {
    try {
      return await dataSource.createRole(name, permissions);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<RoleSummary> updateRole(String id, {String? name, List<String>? permissions}) async {
    try {
      return await dataSource.updateRole(id, name: name, permissions: permissions);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> deleteRole(String id) async {
    try {
      await dataSource.deleteRole(id);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserPermissions> getUserPermissions(String userId) async {
    try {
      return await dataSource.getUserPermissions(userId);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
