import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../network/api_client.dart';
import '../network/api_response_handler.dart';
import '../storage/token_storage.dart';

Future<void> runInfrastructureTest() async {
  print('--- STARTING INFRASTRUCTURE TEST ---');

  const secureStorage = FlutterSecureStorage();
  final tokenStorage = TokenStorage(secureStorage);
  final client = ApiClient(tokenStorage);

  try {
    // 🧪 STEP 1 — Unauthorized request (should fail)
    print('STEP 1: CALL /auth/me WITHOUT TOKEN');

    try {
      await client.dio.get('/auth/me');
    } catch (e) {
      print('EXPECTED ERROR (401): $e');
    }

    // 🧪 STEP 2 — REAL LOGIN
    print('STEP 2: REAL LOGIN');

    final loginResponse = await client.dio.post(
      '/login',
      data: {
        "email": "admin@university.edu",
        "password": "ChangeMe123!",
      },
    );

    // IMPORTANT: use response.data
    final loginData = loginResponse.data;
    print('LOGIN RAW DATA: $loginData');

    // 🔥 Extract real token
    final token = loginData['data']?['token'];

    if (token == null) {
      throw Exception('❌ TOKEN NOT FOUND IN RESPONSE');
    }

    // 🔥 Save real token
    await tokenStorage.saveToken(token);

    print('✅ TOKEN SAVED (REAL): $token');

    // verify token persisted
    final storedToken = await tokenStorage.getToken();
    print('🔍 TOKEN FROM STORAGE: $storedToken');

    if (storedToken == null || storedToken != token) {
      throw Exception('❌ TOKEN STORAGE FAILED');
    }

    // 🧪 STEP 3 — Call /auth/me WITH AUTO TOKEN
    print('STEP 3: CALL /auth/me (AUTO HEADER VIA INTERCEPTOR)');

    final meResponse = await client.dio.get('/auth/me');

    print('ME RAW RESPONSE: ${meResponse.data}');

    // 🧪 STEP 4 — Test unwrap logic
    print('STEP 4: TEST UNWRAP');

    final unwrapped = ApiResponseHandler.unwrap(meResponse.data);
    print('UNWRAPPED USER: $unwrapped');

    if (unwrapped is! Map || !unwrapped.containsKey('id')) {
      throw Exception('❌ UNWRAP FAILED');
    }

    print('--- TEST COMPLETE: ✅ ALL GOOD ---');
  } catch (e) {
    print('🚨 CRITICAL FAILURE: $e');
  }
}