import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Web client ID (OAuth client bertipe "Web application") dari project
/// Firebase / Google Cloud. Di Android nilai ini dibutuhkan agar Google
/// mengembalikan ID token untuk Firebase.
///
/// Isi default di bawah, atau kirim saat menjalankan aplikasi:
/// flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
const String kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: '',
);

/// Dilempar ketika pengguna menutup/membatalkan dialog pilih akun Google.
/// Bukan error, jadi UI cukup diam saja.
class GoogleSignInCancelledException implements Exception {
  const GoogleSignInCancelledException();

  @override
  String toString() => 'Login dengan Google dibatalkan.';
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static Future<void>? _googleInitialization;

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Login dengan akun Google.
  ///
  /// - Web: popup Firebase Auth.
  /// - Android/iOS: google_sign_in, lalu hasilnya ditukar menjadi credential
  ///   Firebase.
  ///
  /// Jika email Google sama dengan email akun yang sudah ada, Firebase akan
  /// menautkannya ke akun tersebut (UID tidak berubah) selama pengaturan
  /// "Link accounts that use the same email" aktif di Firebase Console.
  Future<UserCredential> loginWithGoogle() async {
    if (kIsWeb) {
      return await _auth.signInWithPopup(GoogleAuthProvider());
    }

    await _ensureGoogleInitialized();

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'missing-google-token',
          message: 'Google tidak mengembalikan ID token. '
              'Periksa konfigurasi serverClientId dan SHA-1/SHA-256.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      return await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleSignInCancelledException();
      }

      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: e.description ?? e.code.name,
      );
    }
  }

  /// Mengirim email berisi tautan untuk mengatur ulang kata sandi.
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> logout() async {
    await _auth.signOut();
    await _signOutGoogle();
  }

  /// Dipakai ketika login berhasil di Firebase tetapi akun tidak boleh masuk
  /// ke aplikasi (belum terdaftar di `employees`, nonaktif, dst).
  ///
  /// [deleteAccount] sebaiknya true hanya untuk pengguna yang baru saja dibuat
  /// oleh Google Sign-In, supaya tidak menumpuk akun Firebase "sampah".
  Future<void> discardSession({bool deleteAccount = false}) async {
    final user = _auth.currentUser;

    if (deleteAccount && user != null) {
      try {
        await user.delete();
      } catch (_) {
        // Abaikan; yang penting sesi ditutup di bawah.
      }
    }

    await logout();
  }

  static Future<void> _ensureGoogleInitialized() async {
    try {
      _googleInitialization ??= GoogleSignIn.instance.initialize(
        serverClientId:
            kGoogleServerClientId.isEmpty ? null : kGoogleServerClientId,
      );
      await _googleInitialization;
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
  }

  Future<void> _signOutGoogle() async {
    if (kIsWeb) return;

    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Logout Firebase sudah berhasil; kegagalan di sini tidak kritis.
    }
  }
}
