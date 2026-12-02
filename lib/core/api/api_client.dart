import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../env.dart';

class ApiClient {
  static const _tokenKey = 'vb_token';
  static const _biometricTokenKey = 'vb_biometric_token';
  static final _storage = const FlutterSecureStorage();

  static final Dio _dio = _createDio();

  static Dio _createDio() {
    final d = Dio(
      BaseOptions(
        baseUrl: Env.apiBase,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    d.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: _tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (e, handler) async {
          // 401 → wipe token so next UI refresh shows login
          if (e.response?.statusCode == 401) {
            await _storage.delete(key: _tokenKey);
            await _storage.delete(key: _biometricTokenKey);
          }
          handler.next(e);
        },
      ),
    );

    return d;
  }

  static Dio get dio => _dio;
  static FlutterSecureStorage get storage => _storage;

  static String errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return e.message ?? 'Network error';
    }
    return e.toString();
  }
}
