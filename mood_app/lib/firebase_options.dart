// ─────────────────────────────────────────────────────────────
// lib/firebase_options.dart
//
// ⚠️  THIS IS A PLACEHOLDER FILE — DO NOT USE IN PRODUCTION
//
// Run `flutterfire configure` to regenerate with real values.
// ─────────────────────────────────────────────────────────────

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBMadmiz3A7_6K4nO97CPrC9SlYEVzppg0',
    appId: '1:691937433790:android:a8a6165867ebfa8acda6ef',
    messagingSenderId: '691937433790',
    projectId: 'mood-app-amc',
    storageBucket: 'mood-app-amc.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey:            'YOUR_IOS_API_KEY',
    appId:             'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId:         'YOUR_PROJECT_ID',
    storageBucket:     'YOUR_PROJECT_ID.appspot.com',
    iosBundleId:       'com.example.moodApp',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDZfnk_6pw5QrUb7oOwbgeCVzYOpMwKubI',
    appId: '1:691937433790:web:a44700a91601d0e6cda6ef',
    messagingSenderId: '691937433790',
    projectId: 'mood-app-amc',
    authDomain: 'mood-app-amc.firebaseapp.com',
    storageBucket: 'mood-app-amc.firebasestorage.app',
  );

}