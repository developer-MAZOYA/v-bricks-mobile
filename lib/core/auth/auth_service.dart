import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../api/api_client.dart';
import '../native/fcm_registration.dart';
import '../native/biometric_service.dart';
import '../env.dart';
import '../models/user.dart';
import 'permissions.dart';

class AuthState {
  final AuthUser? user;
  final bool loading;

  const AuthState({this.user, this.loading = false});

  AuthState copyWith({AuthUser? user, bool? loading, bool clearUser = false}) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        loading: loading ?? this.loading,
      );

  bool get isLoggedIn => user != null;

  bool can(Permission p) => user == null
      ? false
      : (kRolePermissions[user!.role]?.contains(p) ?? false);

  bool canAny(Iterable<Permission> ps) => ps.any(can);
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _restore();
  }

  static const _tokenKey = 'vb_token';

  final _storage = const FlutterSecureStorage();

  // Google Sign-In 7.x initialization.
  // Google Sign-In 7.x initialization.
  static final Future<void> _googleSignInInitialization = GoogleSignIn.instance
      .initialize(
        clientId: Env.googleIosClientId,
        serverClientId: Env.googleClientId,
      );

  Future<void> _restore() async {
    final token = await _storage.read(key: _tokenKey);

    if (token == null) return;

    final user = _decodeToken(token);

    if (user != null) {
      state = AuthState(user: user);
      unawaited(FcmRegistration.register());
    }
  }

  // Email and password login.
  Future<void> loginWithPassword(String email, String password) async {
    state = state.copyWith(loading: true);

    try {
      final res = await ApiClient.dio.post(
        '/api/v1/users/login',
        data: {'email': email, 'password': password},
      );

      final token = res.data['token'] as String;

      await _storage.write(key: _tokenKey, value: token);

      state = AuthState(user: _decodeToken(token));
      unawaited(FcmRegistration.register());
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  // Google login - Google Sign-In 7.2.0 API.
  Future<void> loginWithGoogle() async {
    state = state.copyWith(loading: true);

    try {
      await _googleSignInInitialization;

      final google = GoogleSignIn.instance;

      await google.signOut();

      final account = await google.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final idToken = account.authentication.idToken;

      if (idToken == null) {
        throw Exception('No Google ID token received');
      }

      final res = await ApiClient.dio.post(
        '/api/v1/auth/google-mobile',
        data: {'idToken': idToken},
      );

      final token = res.data['token'] as String;

      await _storage.write(key: _tokenKey, value: token);

      state = AuthState(user: _decodeToken(token));
      unawaited(FcmRegistration.register());
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  // Save the current authenticated token for biometric sign-in.
  Future<void> enableBiometricLogin() async {
    final user = state.user;
    if (user == null) {
      throw Exception('You must be signed in to enable biometric login');
    }

    final token = await _storage.read(key: _tokenKey);
    if (token == null ||
        token.isEmpty ||
        _decodeToken(token) == null ||
        _isTokenExpired(token)) {
      throw Exception('Your session is invalid. Please sign in again.');
    }

    await BiometricService.enable(user.email, token);
  }

  // Restore the authenticated session after successful biometric verification.
  Future<void> loginWithBiometricToken(String token) async {
    state = state.copyWith(loading: true);

    try {
      final user = _decodeToken(token);

      if (user == null || _isTokenExpired(token)) {
        await BiometricService.disable();
        throw Exception(
          'Your saved sign-in has expired. Please sign in with your password.',
        );
      }

      await _storage.write(key: _tokenKey, value: token);

      state = AuthState(user: user);
      unawaited(FcmRegistration.register());
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;

      var payload = parts[1];
      while (payload.length % 4 != 0) {
        payload += '=';
      }

      final claims = jsonDecode(
        utf8.decode(base64Url.decode(payload)),
      ) as Map<String, dynamic>;

      final exp = claims['exp'];
      if (exp is! num) return true;

      return DateTime.now().millisecondsSinceEpoch >= exp * 1000;
    } catch (_) {
      return true;
    }
  }

  // Logout.
  Future<void> logout() async {
    await _storage.delete(key: _tokenKey);

    try {
      await _googleSignInInitialization;
      await GoogleSignIn.instance.signOut();
    } catch (_) {}

    state = const AuthState();
  }

  // Decode JWT token.
  AuthUser? _decodeToken(String token) {
    try {
      final parts = token.split('.');

      if (parts.length != 3) return null;

      var payload = parts[1];

      while (payload.length % 4 != 0) {
        payload += '=';
      }

      final decoded = utf8.decode(base64Url.decode(payload));

      return AuthUser.fromTokenPayload(jsonDecode(decoded));
    } catch (_) {
      return null;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);
