import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Mencari dokumen karyawan di collection `employees` untuk akun yang login.
///
/// 1. Utama: dokumen dengan ID = UID akun (cara yang dipakai selama ini).
/// 2. Cadangan: dokumen yang field `email`-nya sama dengan email akun. Berguna
///    jika dokumen dibuat dengan ID otomatis, atau akun Google mendapat UID
///    berbeda dari akun email/password lama.
///
/// Cadangan hanya dipakai jika email akun sudah TERVERIFIKASI (akun Google
/// selalu terverifikasi). Tanpa itu, siapa pun yang mendaftar dengan email
/// milik karyawan bisa mengambil alih datanya.
class EmployeeLookup {
  const EmployeeLookup._();

  static Future<DocumentSnapshot<Map<String, dynamic>>?> find(User user) async {
    final employees = FirebaseFirestore.instance.collection('employees');

    final byUid = await employees.doc(user.uid).get();
    if (byUid.exists) return byUid;

    final email = user.email?.trim();
    if (email == null || email.isEmpty || !user.emailVerified) return null;

    try {
      for (final candidate in {email, email.toLowerCase()}) {
        final result = await employees
            .where('email', isEqualTo: candidate)
            .limit(1)
            .get();

        if (result.docs.isNotEmpty) return result.docs.first;
      }
    } on FirebaseException {
      // Mis. rules tidak mengizinkan query. Anggap tidak ditemukan.
    }

    return null;
  }
}
