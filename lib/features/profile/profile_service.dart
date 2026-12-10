
import 'package:firebase_auth/firebase_auth.dart';
import 'package:presentech/features/auth/employee_lookup.dart';

class ProfileService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, dynamic>?> getEmployeeProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final document = await EmployeeLookup.find(user);

    return document?.data();
  }
}
