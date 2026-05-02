import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';
import '../../domain/repositories/user_history_repository.dart';
import '../datasources/user_history_api_datasource.dart';

class UserHistoryRepositoryImpl implements UserHistoryRepository {
  final UserHistoryDataSource _dataSource;

  UserHistoryRepositoryImpl(this._dataSource);

  @override
  Future<List<AssetHistoryLog>> getUserHistory(String userId) async {
    return await _dataSource.getUserHistory(userId);
  }
}
