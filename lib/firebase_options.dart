// Opções do Firebase geradas pelo FlutterFire. Evite editar à mão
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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
    apiKey: 'AIzaSyBku_DeRI9RfTkQiRtAc2FEHtpy3LVvFL8',
    appId: '1:828868422627:web:7dc17215c0d49d179bced6',
    messagingSenderId: '828868422627',
    projectId: 'vellum-8da95',
    authDomain: 'vellum-8da95.firebaseapp.com',
    storageBucket: 'vellum-8da95.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCUVhY-bptloKXADQoOpYkmTMqXHEqCpF0',
    appId: '1:828868422627:android:eaa0eccbb4d803c99bced6',
    messagingSenderId: '828868422627',
    projectId: 'vellum-8da95',
    storageBucket: 'vellum-8da95.firebasestorage.app',
  );
}
