import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// P12: konfigurasi Firebase untuk menjalankan aplikasi di browser (Flutter Web)
/// dari VS Code. Isi nilai `web` dari Firebase Console:
/// Project settings > General > Your apps > Web app (</>) > SDK setup and configuration.
/// (Alternatif otomatis: jalankan `flutterfire configure` di folder proyek.)
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    return web;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'API_KEY_WEB',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'nama-proyek',
    authDomain: 'nama-proyek.firebaseapp.com',
    databaseURL: 'https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'nama-proyek.firebasestorage.app',
  );

  // Opsional: hanya bila aplikasi juga di-build ke Android.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'API_KEY_ANDROID',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'nama-proyek',
    databaseURL: 'https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'nama-proyek.firebasestorage.app',
  );
}
