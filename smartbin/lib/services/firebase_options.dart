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
    apiKey: 'AIzaSyBl-E6ztFuQRBm3ePGbwFC_hkOKU2XU2Fs',
    appId: '1:867423620741:web:2267cdf4698da119c7a3ec',
    messagingSenderId: '867423620741',
    projectId: 't2-chv-iot-uas-7588f',
    authDomain: 't2-chv-iot-uas-7588f.firebaseapp.com',
    databaseURL:
        'https://t2-chv-iot-uas-7588f-default-rtdb.asia-southeast1.firebasedatabase.app/',
    storageBucket: 't2-chv-iot-uas-7588f.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBl-E6ztFuQRBm3ePGbwFC_hkOKU2XU2Fs',
    appId: '',
    messagingSenderId: '867423620741',
    projectId: 't2-chv-iot-uas-7588f',
    databaseURL:
        'https://t2-chv-iot-uas-7588f-default-rtdb.asia-southeast1.firebasedatabase.app/',
    storageBucket: 't2-chv-iot-uas-7588f.firebasestorage.app',
  );
}