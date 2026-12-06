import 'package:firebase_core/firebase_core.dart';

/// Platform registrations in the shared umkm-smart-be572 Firebase project.
class DefaultFirebaseOptions {
  static const web = FirebaseOptions(
    apiKey: 'AIzaSyDVIHSBKfH3Bma9qNYO3XqV3D1Ql1Ae2KI',
    appId: '1:429573418682:web:fd1674ef0eee20ede19c83',
    messagingSenderId: '429573418682',
    projectId: 'umkm-smart-be572',
    authDomain: 'umkm-smart-be572.firebaseapp.com',
    storageBucket: 'umkm-smart-be572.firebasestorage.app',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyBM3amP4HgsxlO09zyIBf-HjNIw23MC0_U',
    appId: '1:429573418682:android:2243ec7cef6dd3b2e19c83',
    messagingSenderId: '429573418682',
    projectId: 'umkm-smart-be572',
    storageBucket: 'umkm-smart-be572.firebasestorage.app',
  );
}
