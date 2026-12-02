import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  static final _auth = LocalAuthentication();
  static final _storage = const FlutterSecureStorage();
  static const _key = 'vb_biometric_email';

  static Future<bool> isAvailable() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  static Future<void> enable(String email) async {
    await _storage.write(key: _key, value: email);
  }

  static Future<void> disable() async {
    await _storage.delete(key: _key);
  }

  static Future<String?> storedEmail() async {
    return _storage.read(key: _key);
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
