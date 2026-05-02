import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response_handler.dart';
import '../models/user_model.dart';
import 'dart:developer' as dev;

abstract class UserDataSource {
  Future<List<UserModel>> getUsers({String? search});
}

class UserApiDataSource implements UserDataSource {
  final ApiClient _apiClient;

  UserApiDataSource(this._apiClient);

  @override
  Future<List<UserModel>> getUsers({String? search}) async {
    final response = await _apiClient.dio.get(
      '/users',
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );

    dev.log('API CALL → /users?search=${search ?? ''}');

    final unwrapped = ApiResponseHandler.unwrap(response.data);

    List items;
    if (unwrapped is Map && unwrapped.containsKey('data') && unwrapped['data'] is List) {
      items = unwrapped['data'];
    } else if (unwrapped is List) {
      items = unwrapped;
    } else {
      items = [];
    }

    return items.map((json) => UserModel.fromJson(json)).toList();
  }
}
