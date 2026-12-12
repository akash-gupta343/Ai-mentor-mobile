import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/env_config.dart';

class FirebaseAuthUnavailableException implements Exception {
  const FirebaseAuthUnavailableException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FirebaseAuthBridge {
  FirebaseAuthBridge._();

  static bool _isAvailable = false;

  static bool get isAvailable => _isAvailable;

  static Future<bool> tryInitialize() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _isAvailable = true;
        return true;
      }
      if (EnvConfig.hasExplicitFirebaseOptions) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: EnvConfig.firebaseApiKey,
            appId: EnvConfig.firebaseAppId,
            messagingSenderId: EnvConfig.firebaseMessagingSenderId,
            projectId: EnvConfig.firebaseProjectId,
          ),
        );
      } else {
        await Firebase.initializeApp();
      }
      _isAvailable = true;
      return true;
    } catch (_) {
      _isAvailable = false;
      return false;
    }
  }

  static Future<String?> signInWithGoogleIdToken() async {
    if (!_isAvailable) {
      throw const FirebaseAuthUnavailableException(
        'Google Sign-In requires Firebase native configuration '
        '(google-services.json / GoogleService-Info.plist) or FIREBASE_* dart-defines.',
      );
    }

    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) {
      return null;
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    return userCredential.user?.getIdToken(true);
  }

  static Future<void> signOut() async {
    if (!_isAvailable) return;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}
