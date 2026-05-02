import 'package:inventory_ibero/core/network/api_client.dart';
import 'package:inventory_ibero/core/network/api_response_handler.dart';
import 'package:inventory_ibero/features/assets/data/models/asset_history_log_model.dart';

abstract class UserHistoryDataSource {
  Future<List<AssetHistoryLogModel>> getUserHistory(String userId);
}

class UserHistoryApiDataSource implements UserHistoryDataSource {
  final ApiClient _apiClient;

  UserHistoryApiDataSource(this._apiClient);

  @override
  Future<List<AssetHistoryLogModel>> getUserHistory(String userId) async {
    final response = await _apiClient.dio.get('/users/$userId/history');
    final data = ApiResponseHandler.unwrap(response.data);
    
    List items = [];
    if (data is Map && data.containsKey('data') && data['data'] is List) {
      items = data['data'];
    } else if (data is List) {
      items = data;
    }

    return items.map((json) => AssetHistoryLogModel.fromJson(json)).toList();
  }
}
