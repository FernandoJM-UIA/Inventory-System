import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Helper class for persists JSON Web Tokens using Keychain/Keystore.
class TokenStorage {
  final FlutterSecureStorage _storage;
  static const String _tokenKey = 'auth_token';

  TokenStorage(this._storage);

  /// Saves the Bearer token to secure storage.
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  /// Retrieves the stored Bearer token.
  Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  /// Deletes the stored Bearer token (Logout).
  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }
}
