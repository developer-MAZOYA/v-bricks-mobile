import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  static final _auth = LocalAuthentication();
  static final _storage = const FlutterSecureStorage();

  static const _emailKey = 'vb_biometric_email';
  static const _tokenKey = 'vb_biometric_token';

  static Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;

      final biometrics = await _auth.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<void> enable(String email, String token) async {
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<void> disable() async {
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _tokenKey);
  }

  static Future<String?> storedEmail() async {
    return _storage.read(key: _emailKey);
  }

  static Future<String?> storedToken() async {
    return _storage.read(key: _tokenKey);
  }

  static Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Sign in to VibratedBricks',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
