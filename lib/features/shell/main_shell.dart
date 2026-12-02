import 'package:flutter/material.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/core/utils/snackbar.dart';

import 'package:presentech/features/home/home_page.dart';
import 'package:presentech/features/attendance/attendance_page.dart';
import 'package:presentech/features/attendance/attendance_service.dart';
import 'package:presentech/features/history/history_page.dart';
import 'package:presentech/features/profile/profile_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;

  bool checkedIn = false;
  bool checkedOut = false;
  bool isLoadingAttendance = true;

  String historyFilter = 'Semua';

  final AttendanceService _attendanceService = AttendanceService();

  @override
  void initState() {
    super.initState();
    _loadTodayAttendance();
  }

  // Memeriksa apakah pengguna sudah melakukan presensi hari ini.
  Future<void> _loadTodayAttendance() async {
    try {
      final attendance =
      await _attendanceService.getTodayAttendance();

      if (!mounted) return;

      setState(() {
        checkedIn = attendance?['checkInAt'] != null;
        checkedOut = attendance?['checkOutAt'] != null;
        isLoadingAttendance = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingAttendance = false;
      });

      showAppMessage(
        context,
        'Gagal memuat data presensi: $e',
      );
    }
  }

  // Proses Check-In ke Firebase.
  Future<void> _checkIn() async {
    if (isLoadingAttendance) return;

    try {
      await _attendanceService.checkIn();

      if (!mounted) return;

      setState(() {
        checkedIn = true;
        checkedOut = false;
      });

      showAppMessage(
        context,
        'Check-In berhasil disimpan ke Firebase.',
      );
    } catch (e) {
      if (!mounted) return;

      showAppMessage(
        context,
        'Check-In gagal: $e',
      );
    }
  }

  // Proses Check-Out ke Firebase.
  Future<void> _checkOut() async {
    if (isLoadingAttendance) return;

    try {
      await _attendanceService.checkOut();

      if (!mounted) return;

      setState(() {
        checkedIn = true;
        checkedOut = true;
      });

      showAppMessage(
        context,
        'Check-Out berhasil disimpan ke Firebase.',
      );
    } catch (e) {
      if (!mounted) return;

      showAppMessage(
        context,
        'Check-Out gagal: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final views = [
      HomePage(
        onPresensi: () => setState(() => tab = 1),
        checkedIn: checkedIn,
        checkedOut: checkedOut,
      ),

      AttendancePage(
        checkedIn: checkedIn,
        checkedOut: checkedOut,
        onCheckIn: _checkIn,
        onCheckOut: _checkOut,
      ),

      HistoryPage(
        filter: historyFilter,
        onFilter: (value) {
          setState(() {
            historyFilter = value;
          });
        },
      ),

      const ProfilePage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: tab,
          children: views,
        ),
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: line),
          ),
        ),

        child: NavigationBar(
          height: 68,
          selectedIndex: tab,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE5EAFE),

          onDestinationSelected: (index) {
            setState(() {
              tab = index;
            });
          },

          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),

            NavigationDestination(
              icon: Icon(Icons.location_on_outlined),
              selectedIcon: Icon(Icons.location_on),
              label: 'Presensi',
            ),

            NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Riwayat',
            ),

            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}