import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/local_storage_service.dart';
import '../services/shared_prefs_storage_service.dart';
import '../storage/token_storage.dart';

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return SharedPrefsStorageService();
});

final localStorageInitProvider = FutureProvider<void>((ref) async {
  final service = ref.read(localStorageServiceProvider);
  await service.init();
});

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage(ref.watch(secureStorageProvider));
});
