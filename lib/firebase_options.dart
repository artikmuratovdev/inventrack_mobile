// Generated configuration for Firebase project: gen-lang-client-0233222121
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
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        // Use web config for desktop/unsupported platforms unless configured natively.
        return web;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBwPfJJxLE1EGc3fqPImgQw3TEOfgLHfHA',
    appId: '1:111911362748:web:21e3ae60a268e1f49ab0b9',
    messagingSenderId: '111911362748',
    projectId: 'gen-lang-client-0233222121',
    authDomain: 'gen-lang-client-0233222121.firebaseapp.com',
    storageBucket: 'gen-lang-client-0233222121.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBdlg0xoXIFp7C6IfM962ZiHLDpaYGO6qY',
    appId: '1:111911362748:android:715fffe3a84835b09ab0b9',
    messagingSenderId: '111911362748',
    projectId: 'gen-lang-client-0233222121',
    storageBucket: 'gen-lang-client-0233222121.firebasestorage.app',
  );
}
