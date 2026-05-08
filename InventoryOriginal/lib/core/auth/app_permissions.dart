/// Centralized permission constants to avoid magic strings throughout the application.
/// These should match the backend permission codes exactly.
class AppPermissions {
  // Asset permissions
  static const String assetCreate = 'asset.create';
  static const String assetUpdate = 'asset.update';
  static const String assetDelete = 'asset.delete';
  static const String assetView = 'asset.view';
  static const String assetViewTeam = 'asset.view.team';
  static const String assetViewOwn = 'asset.view.own';
  static const String assetChangeStatus = 'asset.change_status';
  static const String assetHistoryView = 'asset.history.view';
  static const String assetHistoryViewOwn = 'asset.history.view.own';

  // User permissions
  static const String userCreate = 'user.create';
  static const String userUpdate = 'user.update';
  static const String userUpdateTeam = 'user.update.team';
  static const String userView = 'user.view';
  static const String userViewTeam = 'user.view.team';
  static const String userViewOwn = 'user.view.own';
  static const String userDelete = 'user.delete';
  static const String userViewPermissions = 'user.view.permissions';
  static const String userPermissionGrant = 'user.permission.grant';
  static const String userPermissionRevoke = 'user.permission.revoke';
  static const String userAssign = 'user.assign';

  // Lookup / Settings permissions
  static const String categoryView = 'category.view';
  static const String categoryCreate = 'category.create';
  static const String categoryUpdate = 'category.update';
  static const String categoryDelete = 'category.delete';

  static const String unitView = 'unit.view';
  static const String unitCreate = 'unit.create';
  static const String unitUpdate = 'unit.update';
  static const String unitDelete = 'unit.delete';

  static const String locationView = 'location.view';
  static const String locationCreate = 'location.create';
  static const String locationUpdate = 'location.update';
  static const String locationDelete = 'location.delete';

  static const String buildingView = 'building.view';
  static const String buildingCreate = 'building.create';
  static const String buildingUpdate = 'building.update';
  static const String buildingDelete = 'building.delete';

  static const String levelView = 'level.view';
  static const String levelCreate = 'level.create';
  static const String levelUpdate = 'level.update';
  static const String levelDelete = 'level.delete';

  static const String sectionView = 'section.view';
  static const String sectionCreate = 'section.create';
  static const String sectionUpdate = 'section.update';
  static const String sectionDelete = 'section.delete';

  static const String departmentView = 'department.view';
  static const String departmentCreate = 'department.create';
  static const String departmentUpdate = 'department.update';
  static const String departmentDelete = 'department.delete';

  // Report permissions
  static const String reportView = 'report.view';
  static const String reportViewTeam = 'report.view.team';
  static const String reportViewOwn = 'report.view.own';
  static const String reportExport = 'report.export';

  // Role permissions
  static const String roleAssign = 'role.assign';
}
