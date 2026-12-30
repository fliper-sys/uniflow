import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';

class PushNotificationService {
  PushNotificationService._();

  static final instance = PushNotificationService._();

  Future<bool> enableForUser(String userId) async {
    if (!AppConfig.firebaseMessagingEnabled) {
      throw StateError(
        'Firebase Messaging has not been enabled for this build.',
      );
    }
    if (kIsWeb) {
      throw StateError('Web push needs Firebase web options and a VAPID key.');
    }

    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => throw StateError(
        'Push notifications are not configured for this platform.',
      ),
    };

    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) {
      return false;
    }

    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return false;

    await Supabase.instance.client.from('device_tokens').upsert({
      'user_id': userId,
      'token': token,
      'platform': platform,
    }, onConflict: 'token');
    return true;
  }

  Future<void> unregisterUser(String userId) async {
    if (!AppConfig.firebaseMessagingEnabled ||
        kIsWeb ||
        Firebase.apps.isEmpty) {
      return;
    }
    final messaging = FirebaseMessaging.instance;
    final token = await messaging.getToken();
    if (token != null) {
      await Supabase.instance.client
          .from('device_tokens')
          .delete()
          .eq('user_id', userId)
          .eq('token', token);
    }
    await messaging.deleteToken();
  }
}
