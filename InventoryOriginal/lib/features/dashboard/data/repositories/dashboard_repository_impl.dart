import '../../domain/entities/dashboard_overview.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_api_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardApiDataSource _dataSource;

  DashboardRepositoryImpl(this._dataSource);

  @override
  Future<DashboardOverview> getOverview() async {
    return await _dataSource.getOverview();
  }
}
