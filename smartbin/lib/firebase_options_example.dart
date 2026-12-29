import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk platform ini.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'ISI_API_KEY_ANDA_DI_SINI',
    appId: 'ISI_APP_ID_ANDA_DI_SINI',
    messagingSenderId: 'ISI_MESSAGING_SENDER_ID_ANDA_DI_SINI',
    projectId: 'ISI_PROJECT_ID_ANDA_DI_SINI',
    authDomain: 'ISI_AUTH_DOMAIN_ANDA_DI_SINI',
    databaseURL:
        'ISI_DATABASE_URL_ANDA_DI_SINI',
    storageBucket: 'ISI_STORAGE_BUCKET_ANDA_DI_SINI',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'ISI_API_KEY_ANDA_DI_SINI',
    appId: 'ISI_APP_ID_ANDA_DI_SINI',
    messagingSenderId: 'ISI_MESSAGING_SENDER_ID_ANDA_DI_SINI',
    projectId: 'ISI_PROJECT_ID_ANDA_DI_SINI',
    authDomain: 'ISI_AUTH_DOMAIN_ANDA_DI_SINI',
    databaseURL:
        'ISI_DATABASE_URL_ANDA_DI_SINI',
    storageBucket: 'ISI_STORAGE_BUCKET_ANDA_DI_SINI',
  );
}