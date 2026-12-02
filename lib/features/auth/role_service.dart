
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoleService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> getCurrentUserRole() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final document = await _firestore
        .collection('employees')
        .doc(user.uid)
        .get();

    if (!document.exists) {
      throw Exception('Data pengguna tidak ditemukan.');
    }

    final data = document.data()!;

    if (data['isActive'] == false) {
      throw Exception('Akun sedang tidak aktif.');
    }

    // Akun lama yang belum memiliki field role
    // tetap dianggap sebagai karyawan.
    final role = data['role']?.toString().toLowerCase() ?? 'employee';

    if (role != 'admin' && role != 'employee') {
      throw Exception('Role akun tidak dikenali.');
    }

    return role;
  }
}
