
import 'package:firebase_auth/firebase_auth.dart';
import 'package:presentech/features/auth/employee_lookup.dart';

/// Akun berhasil login di Firebase, tetapi belum punya dokumen di `employees`.
class EmployeeNotFoundException implements Exception {
  const EmployeeNotFoundException({this.email, this.uid});

  /// Email dan UID akun yang mencoba masuk, untuk membantu pengecekan data.
  final String? email;
  final String? uid;

  @override
  String toString() => 'Data pengguna tidak ditemukan.';
}

class RoleService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> getCurrentUserRole() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final document = await EmployeeLookup.find(user);

    if (document == null) {
      throw EmployeeNotFoundException(email: user.email, uid: user.uid);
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
