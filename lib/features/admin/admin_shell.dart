
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/core/utils/snackbar.dart';
import 'package:presentech/features/admin/add_employee_page.dart';
import 'package:presentech/features/admin/employee_admin_service.dart';
import 'package:presentech/features/auth/login_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int selectedIndex = 0;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  Future<void> _addEmployee() async {
    final result = await Navigator.push<CreateEmployeeResult>(
      context,
      MaterialPageRoute(builder: (_) => const AddEmployeePage()),
    );

    if (!mounted || result == null) return;

    showAppMessage(
      context,
      result.resetEmailSent
          ? 'Karyawan ditambahkan. Email untuk membuat kata sandi '
              'dikirim ke ${result.email}.'
          : 'Karyawan ditambahkan, tetapi email atur kata sandi gagal '
              'dikirim. Minta karyawan memakai "Lupa Kata Sandi?".',
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      _buildEmployees(),
      _buildAttendance(),
    ];

    final isWide = MediaQuery.of(context).size.width >= 700;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.apartment, color: navy),
            SizedBox(width: 9),
            Text(
              'PresenTech Admin',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: navy,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isWide
          ? Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() => selectedIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            backgroundColor: Colors.white,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: Text('Karyawan'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: Text('Presensi'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages[selectedIndex]),
        ],
      )
          : pages[selectedIndex],
      floatingActionButton: selectedIndex == 1
          ? FloatingActionButton.extended(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              onPressed: _addEmployee,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Tambah Karyawan'),
            )
          : null,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Karyawan',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            label: 'Presensi',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('employees').snapshots(),
      builder: (context, employeeSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('attendances')
              .orderBy('attendanceDate', descending: true)
              .limit(100)
              .snapshots(),
          builder: (context, attendanceSnapshot) {
            if (employeeSnapshot.hasError ||
                attendanceSnapshot.hasError) {
              return _errorView(
                employeeSnapshot.error ?? attendanceSnapshot.error,
              );
            }

            if (!employeeSnapshot.hasData ||
                !attendanceSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: navy),
              );
            }

            final employees = employeeSnapshot.data!.docs
                .where((doc) => doc.data()['role'] != 'admin')
                .toList();

            final now = DateTime.now();

            final todayRecords = attendanceSnapshot.data!.docs.where((doc) {
              final value = doc.data()['attendanceDate'];
              if (value is! Timestamp) return false;

              final date = value.toDate().toLocal();

              return date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
            }).toList();

            final hadir = todayRecords
                .where((doc) => doc.data()['checkInAt'] != null)
                .length;

            final terlambat = todayRecords.where((doc) {
              final value = doc.data()['checkInAt'];

              if (value is! Timestamp) return false;

              final date = value.toDate().toLocal();

              return date.hour > 8 ||
                  (date.hour == 8 && date.minute > 0);
            }).length;

            final belumPresensi = employees
                .where((employee) => employee.data()['isActive'] == true)
                .length - hadir;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Dashboard Admin',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Ringkasan aktivitas karyawan hari ini',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 850
                        ? 4
                        : constraints.maxWidth >= 500
                        ? 2
                        : 1;

                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) /
                            columns;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _metricCard(
                          'Total Karyawan',
                          employees.length.toString(),
                          Icons.people,
                          navy,
                          width,
                        ),
                        _metricCard(
                          'Hadir Hari Ini',
                          hadir.toString(),
                          Icons.check_circle,
                          green,
                          width,
                        ),
                        _metricCard(
                          'Terlambat',
                          terlambat.toString(),
                          Icons.schedule,
                          orange,
                          width,
                        ),
                        _metricCard(
                          'Belum Presensi',
                          (belumPresensi < 0 ? 0 : belumPresensi).toString(),
                          Icons.pending_actions,
                          red,
                          width,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Presensi Terbaru',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 10),
                ...attendanceSnapshot.data!.docs.take(5).map((doc) {
                  final data = doc.data();
                  final checkIn = data['checkInAt'];

                  String time = '-';
                  if (checkIn is Timestamp) {
                    final date = checkIn.toDate().toLocal();
                    time =
                    '${date.hour.toString().padLeft(2, '0')}:'
                        '${date.minute.toString().padLeft(2, '0')}';
                  }

                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE7EFFC),
                        child: Icon(Icons.person, color: navy),
                      ),
                      title: Text(
                        data['name']?.toString() ?? 'Karyawan',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text('Waktu masuk: $time'),
                      trailing: const Icon(
                        Icons.check_circle,
                        color: green,
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }

  Widget _metricCard(
      String title,
      String value,
      IconData icon,
      Color color,
      double width,
      ) {
    return SizedBox(
      width: width,
      child: Card(
        color: Colors.white,
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 13),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployees() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('employees').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _errorView(snapshot.error);

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final employees = snapshot.data!.docs
            .where((doc) => doc.data()['role'] != 'admin')
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
          children: [
            const Text(
              'Data Karyawan',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 12),
            Text('Total ${employees.length} karyawan'),
            const SizedBox(height: 10),
            ...employees.map((doc) {
              final data = doc.data();

              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(data['name']?.toString() ?? '-'),
                  subtitle: Text(
                    '${data['email'] ?? '-'}\n'
                        '${data['department'] ?? '-'} • '
                        '${data['position'] ?? '-'}',
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    data['isActive'] == true
                        ? Icons.check_circle
                        : Icons.block,
                    color: data['isActive'] == true ? green : red,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildAttendance() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('attendances')
          .orderBy('attendanceDate', descending: true)
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _errorView(snapshot.error);

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final records = snapshot.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Monitoring Presensi',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 12),
            Text('Menampilkan ${records.length} data terbaru'),
            const SizedBox(height: 10),
            ...records.map((doc) {
              final data = doc.data();

              String formatTime(dynamic value) {
                if (value is! Timestamp) return '-';

                final date = value.toDate().toLocal();

                return '${date.day.toString().padLeft(2, '0')}/'
                    '${date.month.toString().padLeft(2, '0')}/'
                    '${date.year} '
                    '${date.hour.toString().padLeft(2, '0')}:'
                    '${date.minute.toString().padLeft(2, '0')}';
              }

              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(
                    Icons.fact_check,
                    color: navy,
                  ),
                  title: Text(data['name']?.toString() ?? 'Karyawan'),
                  subtitle: Text(
                    'Masuk: ${formatTime(data['checkInAt'])}\n'
                        'Pulang: ${formatTime(data['checkOutAt'])}',
                  ),
                  isThreeLine: true,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _errorView(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Gagal memuat data:\n$error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: red),
        ),
      ),
    );
  }
}
