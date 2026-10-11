// File generated for Firebase configuration in Agentra
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCzGqTaC-Kpv3yHTaJkaLC-GtOxtSgzVhE',
    appId: '1:1073786668910:android:62a41eb2136874186fa37f',
    messagingSenderId: '1073786668910',
    projectId: 'agentra-apps',
    authDomain: 'agentra-apps.firebaseapp.com',
    storageBucket: 'agentra-apps.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCzGqTaC-Kpv3yHTaJkaLC-GtOxtSgzVhE',
    appId: '1:1073786668910:android:62a41eb2136874186fa37f',
    messagingSenderId: '1073786668910',
    projectId: 'agentra-apps',
    storageBucket: 'agentra-apps.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCzGqTaC-Kpv3yHTaJkaLC-GtOxtSgzVhE',
    appId: '1:1073786668910:android:62a41eb2136874186fa37f',
    messagingSenderId: '1073786668910',
    projectId: 'agentra-apps',
    storageBucket: 'agentra-apps.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCzGqTaC-Kpv3yHTaJkaLC-GtOxtSgzVhE',
    appId: '1:1073786668910:android:62a41eb2136874186fa37f',
    messagingSenderId: '1073786668910',
    projectId: 'agentra-apps',
    storageBucket: 'agentra-apps.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCzGqTaC-Kpv3yHTaJkaLC-GtOxtSgzVhE',
    appId: '1:1073786668910:android:62a41eb2136874186fa37f',
    messagingSenderId: '1073786668910',
    projectId: 'agentra-apps',
    storageBucket: 'agentra-apps.firebasestorage.app',
  );
}
