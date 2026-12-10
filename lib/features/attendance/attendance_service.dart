import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:presentech/features/auth/employee_lookup.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _attendanceCollection =>
      _firestore.collection('attendances');

  // Membuat format tanggal YYYYMMDD berdasarkan waktu lokal perangkat.
  String _getDateKey(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year$month$day';
  }

  // Satu dokumen untuk satu karyawan dalam satu hari.
  String _getDocumentId(String uid, DateTime date) {
    return '${uid}_${_getDateKey(date)}';
  }

  // Mengambil pengguna yang sedang login.
  User _getCurrentUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    return user;
  }

  // Mengambil nama karyawan dari collection employees.
  Future<String> _getEmployeeName(User user) async {
    final employeeDocument = await EmployeeLookup.find(user);

    if (employeeDocument == null) {
      throw Exception('Data karyawan tidak ditemukan.');
    }

    final data = employeeDocument.data();
    final name = data?['name']?.toString().trim();

    if (name == null || name.isEmpty) {
      return user.displayName ?? user.email ?? 'Karyawan';
    }

    if (data?['isActive'] != true) {
      throw Exception('Akun karyawan sedang tidak aktif.');
    }

    return name;
  }

  // CHECK-IN: membuat dokumen presensi baru.
  Future<void> checkIn() async {
    final user = _getCurrentUser();
    final now = DateTime.now();
    final dateKey = _getDateKey(now);
    final documentId = _getDocumentId(user.uid, now);
    final employeeName = await _getEmployeeName(user);

    final attendanceDocument =
    _attendanceCollection.doc(documentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(attendanceDocument);

      if (snapshot.exists) {
        final data = snapshot.data()!;

        if (data['checkInAt'] != null) {
          throw Exception('Kamu sudah melakukan Check-In hari ini.');
        }
      }

      transaction.set(attendanceDocument, {
        'uid': user.uid,
        'name': employeeName,
        'dateKey': dateKey,
        'attendanceDate': Timestamp.fromDate(
          DateTime(now.year, now.month, now.day),
        ),
        'checkInAt': Timestamp.fromDate(now),
        'checkOutAt': null,
        'status': 'Hadir',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // CHECK-OUT: memperbarui dokumen presensi hari ini.
  Future<void> checkOut() async {
    final user = _getCurrentUser();
    final now = DateTime.now();
    final documentId = _getDocumentId(user.uid, now);

    final attendanceDocument =
    _attendanceCollection.doc(documentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(attendanceDocument);

      if (!snapshot.exists) {
        throw Exception('Kamu belum melakukan Check-In hari ini.');
      }

      final data = snapshot.data()!;

      if (data['checkInAt'] == null) {
        throw Exception('Data Check-In belum ditemukan.');
      }

      if (data['checkOutAt'] != null) {
        throw Exception('Kamu sudah melakukan Check-Out hari ini.');
      }

      transaction.update(attendanceDocument, {
        'checkOutAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Mengambil data presensi hari ini.
  Future<Map<String, dynamic>?> getTodayAttendance() async {
    final user = _getCurrentUser();
    final now = DateTime.now();
    final documentId = _getDocumentId(user.uid, now);

    final snapshot =
    await _attendanceCollection.doc(documentId).get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data();
  }

  // Mengambil riwayat presensi milik karyawan yang sedang login.
  Stream<List<Map<String, dynamic>>> getAttendanceHistory() {
    final user = _getCurrentUser();

    return _attendanceCollection
        .where('uid', isEqualTo: user.uid)
        .orderBy('attendanceDate', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((document) {
        return {
          'id': document.id,
          ...document.data(),
        };
      }).toList();
    });
  }
}