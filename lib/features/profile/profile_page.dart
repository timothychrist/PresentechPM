
import 'package:flutter/material.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/shared/widgets/app_card.dart';
import 'package:presentech/shared/widgets/status_pill.dart';
import 'package:presentech/shared/widgets/top_bar.dart';
import 'package:presentech/features/profile/widgets/profile_row.dart';

import 'package:presentech/features/auth/login_page.dart';
import 'package:presentech/features/auth/auth_service.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      // Mengakhiri sesi Firebase Authentication
      await AuthService().logout();

      if (!context.mounted) return;

      // Kembali ke halaman login dan menghapus halaman sebelumnya
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout gagal: $e'),
        ),
      );
    }
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Anda akan kembali ke halaman login PresenTech.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _logout(context);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        const AppTopBar(),

        const SizedBox(height: 22),

        // Kartu profil pengguna
        appCard(
          child: Column(
            children: [
              const CircleAvatar(
                radius: 39,
                backgroundColor: Color(0xFFE6EEFF),
                child: Icon(
                  Icons.person,
                  color: navy,
                  size: 42,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Timothy Christopher Suryadi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),

              const SizedBox(height: 4),

              const Text(
                'Karyawan • Teknik Informatika',
                style: TextStyle(
                  fontSize: 11,
                  color: muted,
                ),
              ),

              const SizedBox(height: 12),

              const StatusPill('Akun Aktif', green),
            ],
          ),
        ),

        const SizedBox(height: 17),

        const Text(
          'Informasi Pengguna',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),

        const SizedBox(height: 9),

        // Informasi pengguna
        appCard(
          child: const Column(
            children: [
              ProfileRow(
                icon: Icons.badge_outlined,
                label: 'Nomor Induk Karyawan',
                value: '20240801256',
              ),

              Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: 'timothy.suryadi@esaunggul.ac.id',
              ),

              Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.apartment,
                label: 'Departemen',
                value: 'Teknik Informatika',
              ),

              Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.work_outline,
                label: 'Jabatan',
                value: 'Staff / Mahasiswa',
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Tombol logout Firebase
        OutlinedButton.icon(
          onPressed: () {
            _showLogoutConfirmation(context);
          },
          icon: const Icon(
            Icons.logout,
            size: 17,
          ),
          label: const Text('Logout'),
          style: OutlinedButton.styleFrom(
            foregroundColor: red,
            side: const BorderSide(
              color: Color(0xFFF0C8CC),
            ),
            minimumSize: const Size.fromHeight(46),
          ),
        ),
      ],
    );
  }
}
