import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseConfig {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const webApiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const androidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
  );
  static const iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const measurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
  );
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const iosBundleId = String.fromEnvironment('IOS_BUNDLE_ID');

  static bool get isConfigured => options != null;

  static FirebaseOptions? get options {
    final platformApiKey = switch ((kIsWeb, defaultTargetPlatform)) {
      (true, _) => webApiKey.isEmpty ? apiKey : webApiKey,
      (false, TargetPlatform.iOS) => iosApiKey.isEmpty ? apiKey : iosApiKey,
      _ => androidApiKey.isEmpty ? apiKey : androidApiKey,
    };
    final platformAppId = switch ((kIsWeb, defaultTargetPlatform)) {
      (true, _) => webAppId.isEmpty ? appId : webAppId,
      (false, TargetPlatform.iOS) => iosAppId.isEmpty ? appId : iosAppId,
      _ => androidAppId.isEmpty ? appId : androidAppId,
    };
    if (platformApiKey.isEmpty ||
        platformAppId.isEmpty ||
        messagingSenderId.isEmpty ||
        projectId.isEmpty) {
      return null;
    }

    return FirebaseOptions(
      apiKey: platformApiKey,
      appId: platformAppId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty
          ? '$projectId.firebaseapp.com'
          : authDomain,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
      measurementId: measurementId.isEmpty ? null : measurementId,
      iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
    );
  }
}
