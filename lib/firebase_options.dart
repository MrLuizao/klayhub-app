// Firebase options derived from the registered web, Android and iOS apps.
// Regenerate with flutterfire configure after changing Firebase apps.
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
          'DefaultFirebaseOptions no configurado para esta plataforma.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCiMo2WKbx8MAPArijNH-3xcXYwwYrLkp4",
    appId: "1:788972475713:web:c38b379c845613a9d07dc0",
    messagingSenderId: "788972475713",
    projectId: "klay-hub",
    authDomain: "klay-hub.firebaseapp.com",
    storageBucket: "klay-hub.firebasestorage.app",
    measurementId: "G-W788WRRTJY",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyDfPXW68oHYATvH8_pxl2diaEG0MhHOsXU",
    appId: "1:788972475713:android:5754820ebfbd4667d07dc0",
    messagingSenderId: "788972475713",
    projectId: "klay-hub",
    storageBucket: "klay-hub.firebasestorage.app",
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyBgvNCO4Q5DYVgyTJaZUQkP6el8AV11AbQ",
    appId: "1:788972475713:ios:9de8e7dcf26b9c2dd07dc0",
    messagingSenderId: "788972475713",
    projectId: "klay-hub",
    storageBucket: "klay-hub.firebasestorage.app",
    iosBundleId: "com.klayclub.app",
    iosClientId:
        "788972475713-m8ijctcjpbo3r1u0t8ftu9rc1onbptl3.apps.googleusercontent.com",
  );
}
