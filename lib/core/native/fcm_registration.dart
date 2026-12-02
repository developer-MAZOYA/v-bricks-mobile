import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';

class FcmRegistration {
  static StreamSubscription<String>? _tokenRefreshSubscription;

  static Future<void> register() async {
    try {
      // Backend uses Firebase Admin Message.setToken(), which requires an FCM token.
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;

      await _sendToken(token);
    } catch (e) {
      debugPrint('FCM registration failed: $e');
    }
  }

  static void listenForTokenRefresh() {
    // onRegistered supplies an Installation ID, not the FCM token our backend needs.
    // ignore: deprecated_member_use
    _tokenRefreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh
        .listen(
          (token) {
            unawaited(_sendToken(token));
          },
          onError: (Object error) {
            debugPrint('FCM token refresh failed: $error');
          },
        );
  }

  static Future<void> _sendToken(String token) async {
    try {
      await ApiClient.dio.post(
        '/api/v1/notifications/register',
        data: {'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'},
      );
      debugPrint('FCM token registered with backend');
    } catch (e) {
      debugPrint('FCM token upload failed: $e');
    }
  }
}
