import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class CreateEmployeeResult {
  const CreateEmployeeResult({
    required this.uid,
    required this.email,
    required this.resetEmailSent,
  });

  final String uid;
  final String email;

  /// false jika akun & data berhasil dibuat tetapi email atur kata sandi gagal
  /// terkirim (karyawan masih bisa memakai "Lupa Kata Sandi?").
  final bool resetEmailSent;
}

class EmployeeAdminService {
  static const String _secondaryAppName = 'employee-creator';

  /// Membuat akun login + dokumen `employees/{uid}` sekaligus.
  ///
  /// Akun dibuat lewat instance Firebase kedua. Jika memakai instance utama,
  /// `createUserWithEmailAndPassword` otomatis me-login akun baru dan admin
  /// yang sedang membuka aplikasi akan terlempar keluar.
  ///
  /// Akun dibuat dengan password acak yang tidak diketahui siapa pun, lalu
  /// karyawan dikirimi email untuk membuat kata sandinya sendiri.
  Future<CreateEmployeeResult> createEmployee({
    required String name,
    required String email,
    required String department,
    required String position,
    required String role,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final secondaryApp = await _secondaryApp();
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    final credential = await secondaryAuth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: _randomPassword(),
    );

    final user = credential.user!;
    final uid = user.uid;

    try {
      // Memakai Firestore instance utama, jadi ditulis sebagai admin yang login.
      await FirebaseFirestore.instance.collection('employees').doc(uid).set({
        'name': name.trim(),
        'email': normalizedEmail,
        'department': department.trim(),
        'position': position.trim(),
        'role': role,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Batalkan akun yang barusan dibuat agar tidak ada akun tanpa data.
      try {
        await user.delete();
      } catch (_) {}
      await _safeSignOut(secondaryAuth);
      rethrow;
    }

    await _safeSignOut(secondaryAuth);

    var resetEmailSent = true;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: normalizedEmail,
      );
    } catch (_) {
      resetEmailSent = false;
    }

    return CreateEmployeeResult(
      uid: uid,
      email: normalizedEmail,
      resetEmailSent: resetEmailSent,
    );
  }

  Future<FirebaseApp> _secondaryApp() async {
    for (final app in Firebase.apps) {
      if (app.name == _secondaryAppName) return app;
    }

    return Firebase.initializeApp(
      name: _secondaryAppName,
      options: Firebase.app().options,
    );
  }

  Future<void> _safeSignOut(FirebaseAuth auth) async {
    try {
      await auth.signOut();
    } catch (_) {}
  }

  String _randomPassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%';
    final random = Random.secure();

    return List.generate(
      24,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}
