import '../entities/role_permission.dart';
import '../entities/user_override.dart';

abstract class RoleRepository {
  Future<List<RoleSummary>> getRoles();
  Future<RoleDetail> getRoleById(String id);
  Future<List<Permission>> getAllPermissions();
  Future<RoleSummary> createRole(String name, List<String> permissions);
  Future<RoleSummary> updateRole(String id, {String? name, List<String>? permissions});
  Future<void> deleteRole(String id);
  Future<UserPermissions> getUserPermissions(String userId);
}
