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
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD7dn8TymeFv52s4-_hQrps7_TwbxxWz2M',
    appId: '1:379359788102:web:cd93397962dfacc1359e47',
    messagingSenderId: '379359788102',
    projectId: 'brutal-edbd5',
    authDomain: 'brutal-edbd5.firebaseapp.com',
    databaseURL: 'https://brutal-edbd5-default-rtdb.firebaseio.com',
    storageBucket: 'brutal-edbd5.firebasestorage.app',
    measurementId: 'G-P2Q0M9TQNQ',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD7dn8TymeFv52s4-_hQrps7_TwbxxWz2M',
    appId: '1:379359788102:android:8fd284488011d052359e47',
    messagingSenderId: '379359788102',
    projectId: 'brutal-edbd5',
    databaseURL: 'https://brutal-edbd5-default-rtdb.firebaseio.com',
    storageBucket: 'brutal-edbd5.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD7dn8TymeFv52s4-_hQrps7_TwbxxWz2M',
    appId: '1:379359788102:ios:9de267aabd4526e0359e47',
    messagingSenderId: '379359788102',
    projectId: 'brutal-edbd5',
    databaseURL: 'https://brutal-edbd5-default-rtdb.firebaseio.com',
    storageBucket: 'brutal-edbd5.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD7dn8TymeFv52s4-_hQrps7_TwbxxWz2M',
    appId: '1:379359788102:ios:9de267aabd4526e0359e47',
    messagingSenderId: '379359788102',
    projectId: 'brutal-edbd5',
    databaseURL: 'https://brutal-edbd5-default-rtdb.firebaseio.com',
    storageBucket: 'brutal-edbd5.firebasestorage.app',
  );
}
