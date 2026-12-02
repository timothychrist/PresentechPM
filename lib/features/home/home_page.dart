
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/shared/widgets/app_card.dart';
import 'package:presentech/shared/widgets/status_pill.dart';
import 'package:presentech/shared/widgets/top_bar.dart';
import 'package:presentech/features/home/widgets/time_info.dart';
import 'package:presentech/features/profile/profile_service.dart';
import 'package:presentech/features/attendance/attendance_service.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onPresensi;
  final bool checkedIn;
  final bool checkedOut;

  const HomePage({
    super.key,
    required this.onPresensi,
    required this.checkedIn,
    required this.checkedOut,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ProfileService _profileService = ProfileService();
  final AttendanceService _attendanceService = AttendanceService();

  late Future<Map<String, dynamic>?> _profileFuture;
  late Stream<List<Map<String, dynamic>>> _attendanceStream;

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  void initState() {
    super.initState();

    _profileFuture = _profileService.getEmployeeProfile();
    _attendanceStream = _attendanceService.getAttendanceHistory();
  }

  void _refreshProfile() {
    setState(() {
      _profileFuture = _profileService.getEmployeeProfile();
    });
  }

  String _getText(dynamic value, String fallback) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  DateTime? _getDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toLocal();
    }

    if (value is DateTime) {
      return value.toLocal();
    }

    return null;
  }

  String _formatDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}, '
        '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  String _formatTime(dynamic value) {
    final date = _getDate(value);

    if (date == null) return '--:--';

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _getCurrentMonthTitle() {
    final now = DateTime.now();

    return 'Ringkasan Bulan Ini '
        '(${_months[now.month - 1]} ${now.year})';
  }

  bool _isLate(Map<String, dynamic> record) {
    final checkIn = _getDate(record['checkInAt']);

    if (checkIn == null) return false;

    return checkIn.hour > 8 ||
        (checkIn.hour == 8 && checkIn.minute > 0);
  }

  bool _isLeave(Map<String, dynamic> record) {
    final status = record['status']?.toString().toLowerCase();

    return status == 'izin' ||
        status == 'cuti' ||
        status == 'izin/cuti';
  }

  List<Map<String, dynamic>> _getCurrentMonthRecords(
      List<Map<String, dynamic>> records,
      ) {
    final now = DateTime.now();

    return records.where((record) {
      final date = _getDate(record['attendanceDate']) ??
          _getDate(record['checkInAt']);

      if (date == null) return false;

      return date.month == now.month &&
          date.year == now.year;
    }).toList();
  }

  List<Map<String, dynamic>> _getRecentRecords(
      List<Map<String, dynamic>> records,
      ) {
    final sorted = [...records];

    sorted.sort((a, b) {
      final dateA = _getDate(a['attendanceDate']) ??
          _getDate(a['checkInAt']);

      final dateB = _getDate(b['attendanceDate']) ??
          _getDate(b['checkInAt']);

      if (dateA == null) return 1;
      if (dateB == null) return -1;

      return dateB.compareTo(dateA);
    });

    return sorted.take(3).toList();
  }

  Map<String, dynamic>? _getTodayRecord(
      List<Map<String, dynamic>> records,
      ) {
    final now = DateTime.now();

    for (final record in records) {
      final date = _getDate(record['attendanceDate']) ??
          _getDate(record['checkInAt']);

      if (date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        return record;
      }
    }

    return null;
  }

  // =========================
  // PROFILE HEADER
  // =========================

  Widget _buildProfileHeader() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        String name = 'Memuat profil...';
        String department = 'PresenTech';

        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError) {
            name = 'Gagal memuat profil';
            department = 'Periksa koneksi Anda';
          } else if (snapshot.data == null) {
            name = 'Profil belum tersedia';
            department = 'Data karyawan belum ditemukan';
          } else {
            final profile = snapshot.data!;

            name = _getText(
              profile['name'],
              'Nama belum diisi',
            );

            department = _getText(
              profile['department'],
              'Departemen belum diisi',
            );

            final position = profile['position'];

            if (position != null &&
                position.toString().trim().isNotEmpty) {
              department = '$department • $position';
            }
          }
        }

        return appCard(
          child: Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFE7EFFC),
                child: Icon(
                  Icons.person,
                  color: navy,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat Datang,',
                      style: TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    Text(
                      department,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: navy,
                  size: 19,
                ),
              ),
              if (snapshot.hasError)
                IconButton(
                  onPressed: _refreshProfile,
                  icon: const Icon(
                    Icons.refresh,
                    color: navy,
                    size: 19,
                  ),
                  tooltip: 'Muat ulang profil',
                ),
            ],
          ),
        );
      },
    );
  }

  // =========================
  // SUMMARY CARD
  // =========================

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String unit,
    required String foot,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      height: 112,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Row(
          children: [
            Container(
              width: 4,
              color: accent,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 9,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          icon,
                          size: 14,
                          color: accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.black54,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      foot,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 8,
                        color: accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // MONTHLY SUMMARY
  // =========================

  Widget _buildMonthlySummary(
      List<Map<String, dynamic>> records,
      ) {
    final monthRecords = _getCurrentMonthRecords(records);

    final hadir = monthRecords.where((record) {
      return record['checkInAt'] != null &&
          !_isLeave(record);
    }).length;

    final terlambat = monthRecords.where((record) {
      return _isLate(record);
    }).length;

    final izinCuti = monthRecords.where((record) {
      return _isLeave(record);
    }).length;

    final rate = hadir == 0
        ? 0
        : ((hadir - terlambat) / hadir * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _getCurrentMonthTitle(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ),
            const Text(
              'Data Firestore',
              style: TextStyle(
                fontSize: 9,
                color: muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Hadir',
                value: hadir.toString(),
                unit: 'Hari',
                foot: '$rate% Tepat Waktu',
                accent: const Color(0xFF16A085),
                icon: Icons.check_circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                title: 'Terlambat',
                value: terlambat.toString(),
                unit: 'Hari',
                foot: 'Setelah 08:00',
                accent: const Color(0xFFE67E22),
                icon: Icons.schedule,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                title: 'Izin/Cuti',
                value: izinCuti.toString(),
                unit: 'Hari',
                foot: 'Bulan ini',
                accent: const Color(0xFF3478D4),
                icon: Icons.event_available,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================
  // TODAY ATTENDANCE
  // =========================

  Widget _buildTodayAttendance(
      Map<String, dynamic>? todayRecord,
      ) {
    final checkIn = todayRecord?['checkInAt'];
    final checkOut = todayRecord?['checkOutAt'];

    final hasCheckedIn = checkIn != null;
    final hasCheckedOut = checkOut != null;

    return appCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            decoration: const BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today,
                size: 13,
                color: muted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _formatDate(DateTime.now()),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Row(
            children: [
              Text(
                'Jam Kerja:',
                style: TextStyle(
                  fontSize: 10,
                  color: muted,
                ),
              ),
              SizedBox(width: 8),
              Text(
                '08:00 - 17:00 WIB',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: timeInfo(
                    'Waktu Masuk',
                    _formatTime(checkIn),
                    Icons.login,
                    green,
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: line,
                ),
                Expanded(
                  child: timeInfo(
                    'Waktu Pulang',
                    _formatTime(checkOut),
                    Icons.logout,
                    navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasCheckedOut
                ? '● Presensi hari ini selesai'
                : hasCheckedIn
                ? '● Presensi masuk tercatat'
                : '● Belum melakukan presensi hari ini',
            style: const TextStyle(
              fontSize: 9,
              color: green,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: widget.onPresensi,
              icon: const Icon(
                Icons.how_to_reg,
                size: 17,
              ),
              label: Text(
                hasCheckedOut
                    ? 'Presensi Selesai'
                    : hasCheckedIn
                    ? 'Presensi Pulang'
                    : 'Presensi Masuk',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                minimumSize: const Size.fromHeight(43),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // OFFICE INFORMATION
  // =========================

  Widget _buildOfficeCard() {
    return appCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.apartment,
                color: navy,
                size: 17,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Kantor Utama Esa Unggul',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: ink,
                  ),
                ),
              ),
              StatusPill('Aktif', green),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Jl. Arjuna Utara No. 9, Kebon Jeruk, Jakarta Barat, DKI Jakarta 11510.',
            style: TextStyle(
              fontSize: 10,
              color: muted,
              height: 1.4,
            ),
          ),
          const Divider(
            color: line,
            height: 18,
          ),
          const Row(
            children: [
              Icon(
                Icons.radar,
                size: 14,
                color: muted,
              ),
              SizedBox(width: 6),
              Text(
                'Radius Validasi: 50 Meter',
                style: TextStyle(
                  fontSize: 10,
                  color: ink,
                ),
              ),
              Spacer(),
              Icon(
                Icons.my_location,
                size: 14,
                color: green,
              ),
              SizedBox(width: 4),
              Text(
                'GPS',
                style: TextStyle(
                  fontSize: 10,
                  color: green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================
  // RECENT ATTENDANCE
  // =========================

  Widget _buildRecentAttendance(
      List<Map<String, dynamic>> records,
      ) {
    final recentRecords = _getRecentRecords(records);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Presensi Terbaru',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            TextButton(
              onPressed: widget.onPresensi,
              child: const Text(
                'Lihat Semua ›',
                style: TextStyle(
                  fontSize: 10,
                  color: navy,
                ),
              ),
            ),
          ],
        ),
        if (recentRecords.isEmpty)
          appCard(
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Column(
                  children: [
                    Icon(
                      Icons.history,
                      size: 35,
                      color: muted,
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Belum ada riwayat presensi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Data presensi akan muncul setelah kamu melakukan check-in.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...recentRecords.map((record) {
            final date = _getDate(record['attendanceDate']) ??
                _getDate(record['checkInAt']);

            final status = _isLeave(record)
                ? record['status'].toString()
                : _isLate(record)
                ? 'Terlambat'
                : record['checkOutAt'] == null
                ? 'Belum Check-Out'
                : 'Hadir';

            final statusColor = status == 'Terlambat'
                ? orange
                : status == 'Belum Check-Out'
                ? navy
                : green;

            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: appCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: navy,
                      size: 17,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            date == null
                                ? 'Tanggal tidak tersedia'
                                : _formatDate(date),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Masuk: ${_formatTime(record['checkInAt'])} WIB'
                                '   Pulang: ${_formatTime(record['checkOutAt'])} WIB',
                            style: const TextStyle(
                              fontSize: 9,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    StatusPill(status, statusColor),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // =========================
  // MAIN BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _attendanceStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: red,
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Gagal memuat data Beranda',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: navy,
            ),
          );
        }

        final records = snapshot.data ?? [];
        final todayRecord = _getTodayRecord(records);

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          children: [
            const AppTopBar(),
            const SizedBox(height: 15),

            _buildProfileHeader(),

            const SizedBox(height: 18),

            _buildTodayAttendance(todayRecord),

            const SizedBox(height: 17),

            _buildMonthlySummary(records),

            const SizedBox(height: 13),

            _buildOfficeCard(),

            const SizedBox(height: 15),

            _buildRecentAttendance(records),
          ],
        );
      },
    );
  }
}
