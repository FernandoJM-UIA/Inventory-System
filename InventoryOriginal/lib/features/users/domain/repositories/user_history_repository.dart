import 'package:inventory_ibero/features/assets/domain/entities/asset_history_log.dart';

abstract class UserHistoryRepository {
  Future<List<AssetHistoryLog>> getUserHistory(String userId);
}
