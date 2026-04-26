import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import 'storage_providers.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(tokenStorage);
});
