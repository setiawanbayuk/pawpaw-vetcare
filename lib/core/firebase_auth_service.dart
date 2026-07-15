import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

/// Operasi Firebase Auth sekunder agar tidak mengganggu sesi login utama.
class FirebaseAuthService {
  static const _secondaryAppName = 'PawPawSecondaryAuth';

  static Future<FirebaseAuth> _secondaryAuth() async {
    FirebaseApp secondaryApp;
    try {
      secondaryApp = Firebase.app(_secondaryAppName);
    } catch (_) {
      secondaryApp = await Firebase.initializeApp(
        name: _secondaryAppName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    return FirebaseAuth.instanceFor(app: secondaryApp);
  }

  static Future<UserCredential> createUser({
    required String email,
    required String password,
  }) async {
    final auth = await _secondaryAuth();
    try {
      return await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw FirebaseAuthException(
          code: e.code,
          message: 'Email sudah terdaftar di Firebase Auth',
        );
      }
      rethrow;
    }
  }

  /// Jalankan aksi sementara login di app sekunder (tidak mengganggu sesi utama).
  static Future<T> runAsUser<T>({
    required String email,
    required String password,
    required Future<T> Function() action,
  }) async {
    final auth = await _secondaryAuth();
    await auth.signInWithEmailAndPassword(email: email, password: password);
    try {
      return await action();
    } finally {
      await auth.signOut();
    }
  }

  /// Pastikan akun Firebase Auth ada; kembalikan UID-nya.
  static Future<String> ensureAuthAccountExists({
    required String email,
    required String password,
  }) async {
    final auth = await _secondaryAuth();
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'invalid-credential' ||
          e.code == 'invalid-login-credentials') {
        final credential = await createUser(email: email, password: password);
        return credential.user!.uid;
      }
      if (e.code == 'wrong-password') {
        throw FirebaseAuthException(
          code: e.code,
          message: 'Password tidak cocok dengan akun Firebase yang ada',
        );
      }
      rethrow;
    } finally {
      await auth.signOut();
    }
  }
}
