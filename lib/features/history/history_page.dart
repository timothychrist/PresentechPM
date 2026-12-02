import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/shared/widgets/top_bar.dart';
import 'package:presentech/features/attendance/attendance_service.dart';

class HistoryPage extends StatelessWidget {
  final String filter;
  final ValueChanged<String> onFilter;

  HistoryPage({
    super.key,
    required this.filter,
    required this.onFilter,
  });

  final AttendanceService _attendanceService = AttendanceService();

  static const List<String> _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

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

  String _formatDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}, '
        '${date.day.toString().padLeft(2, '0')} '
        '${_months[date.month - 1]} ${date.year}';
  }

  String _formatTime(dynamic value) {
    if (value == null) return '--:-- WIB';

    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate().toLocal();
    } else if (value is DateTime) {
      date = value.toLocal();
    }

    if (date == null) return '--:-- WIB';

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute WIB';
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

  bool _isLate(Map<String, dynamic> record) {
    final checkIn = _getDate(record['checkInAt']);

    if (checkIn == null) return false;

    // Jadwal shift reguler PresenTech saat ini: 08.00 WIB.
    return checkIn.hour > 8 ||
        (checkIn.hour == 8 && checkIn.minute > 0);
  }

  String _getStatus(Map<String, dynamic> record) {
    if (_isLate(record)) {
      return 'Terlambat';
    }

    if (record['checkOutAt'] == null) {
      return 'Belum Check-Out';
    }

    return 'Hadir';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Terlambat':
        return orange;
      case 'Belum Check-Out':
        return navy;
      default:
        return green;
    }
  }

  List<Map<String, dynamic>> _filterRecords(
      List<Map<String, dynamic>> records,
      ) {
    if (filter == 'Semua') {
      return records;
    }

    if (filter == 'Hadir') {
      return records.where((record) {
        return _getStatus(record) == 'Hadir';
      }).toList();
    }

    if (filter == 'Terlambat') {
      return records.where((record) {
        return _getStatus(record) == 'Terlambat';
      }).toList();
    }

    if (filter == 'Izin/Cuti') {
      return records.where((record) {
        return record['status'] == 'Izin' ||
            record['status'] == 'Cuti';
      }).toList();
    }

    return records;
  }

  Widget _buildSummary(List<Map<String, dynamic>> records) {
    final total = records.length;

    final hadir = records.where((record) {
      return _getStatus(record) == 'Hadir';
    }).length;

    final terlambat = records.where((record) {
      return _getStatus(record) == 'Terlambat';
    }).length;

    return Row(
      children: [
        Expanded(
          child: _summaryBox(
            'Total Presensi',
            total.toString(),
            'Data',
            const Color(0xFFEAF7FA),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _summaryBox(
            'Tepat Waktu',
            hadir.toString(),
            'Hari',
            const Color(0xFFEEF2FF),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _summaryBox(
            'Terlambat',
            terlambat.toString(),
            'Hari',
            const Color(0xFFFFF7E5),
          ),
        ),
      ],
    );
  }

  Widget _summaryBox(
      String title,
      String value,
      String unit,
      Color background,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9,
              color: muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          Text(
            unit,
            style: const TextStyle(
              fontSize: 9,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> record) {
    final date = _getDate(record['attendanceDate']);
    final status = _getStatus(record);
    final statusColor = _getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: navy,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  date == null ? 'Tanggal tidak tersedia' : _formatDate(date),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _timeInfo(
                  'CHECK-IN',
                  _formatTime(record['checkInAt']),
                  Icons.login,
                ),
              ),
              Expanded(
                child: _timeInfo(
                  'CHECK-OUT',
                  _formatTime(record['checkOutAt']),
                  Icons.logout,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeInfo(String label, String time, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 15, color: muted),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 8,
                  color: muted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _attendanceService.getAttendanceHistory(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            children: [
              const AppTopBar(),
              const SizedBox(height: 30),
              const Icon(
                Icons.error_outline,
                color: red,
                size: 42,
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Gagal memuat riwayat presensi',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    color: muted,
                  ),
                ),
              ),
            ],
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: navy),
          );
        }

        final records = snapshot.data ?? [];
        final shown = _filterRecords(records);

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          children: [
            const AppTopBar(),
            const SizedBox(height: 16),

            const Text(
              'Riwayat Presensi',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const Text(
              'Rekap log kehadiran dari database PresenTech',
              style: TextStyle(
                fontSize: 9,
                color: muted,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        size: 16,
                        color: navy,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Ringkasan Presensi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSummary(records),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 7,
              children: [
                'Semua',
                'Hadir',
                'Terlambat',
                'Izin/Cuti',
              ].map((value) {
                return ChoiceChip(
                  label: Text(
                    value,
                    style: TextStyle(
                      fontSize: 10,
                      color: filter == value ? Colors.white : ink,
                    ),
                  ),
                  selected: filter == value,
                  onSelected: (_) => onFilter(value),
                  selectedColor: navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: line),
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                const Text(
                  'Catatan Riwayat Presensi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const Spacer(),
                Text(
                  '${shown.length} data',
                  style: const TextStyle(
                    fontSize: 9,
                    color: muted,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            if (shown.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 35,
                  horizontal: 15,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: line),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.event_busy_outlined,
                      size: 38,
                      color: muted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Belum ada riwayat presensi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Data presensi yang berhasil disimpan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...shown.map(_buildHistoryCard),

            const SizedBox(height: 15),

            const Center(
              child: Text(
                'Data diperbarui langsung dari Firebase Firestore',
                style: TextStyle(
                  fontSize: 9,
                  color: muted,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}