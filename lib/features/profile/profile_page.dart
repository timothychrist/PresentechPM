
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/shared/widgets/app_card.dart';
import 'package:presentech/shared/widgets/status_pill.dart';
import 'package:presentech/shared/widgets/top_bar.dart';
import 'package:presentech/features/profile/widgets/profile_row.dart';

import 'package:presentech/features/profile/profile_service.dart';
import 'package:presentech/features/auth/login_page.dart';
import 'package:presentech/features/auth/auth_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();

  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    _profileFuture = _profileService.getEmployeeProfile();
  }

  Future<void> _refreshProfile() async {
    setState(() {
      _loadProfile();
    });

    await _profileFuture;
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthService().logout();

      if (!context.mounted) return;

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

  String _getText(
      Map<String, dynamic> data,
      String key, {
        String fallback = '-',
      }) {
    final value = data[key];

    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  Widget _buildProfileContent(
      Map<String, dynamic>? profile,
      ) {
    final user = FirebaseAuth.instance.currentUser;

    final data = profile ?? <String, dynamic>{};

    final name = _getText(data, 'name', fallback: 'Nama belum diisi');
    final nim = _getText(data, 'nim');
    final email = _getText(
      data,
      'email',
      fallback: user?.email ?? '-',
    );
    final department = _getText(data, 'department');
    final position = _getText(data, 'position');

    final isActive = data['isActive'] == true;

    return Column(
      children: [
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

              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                '$position • $department',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: muted,
                ),
              ),

              const SizedBox(height: 12),

              StatusPill(
                isActive ? 'Akun Aktif' : 'Akun Tidak Aktif',
                isActive ? green : red,
              ),
            ],
          ),
        ),

        const SizedBox(height: 17),

        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Informasi Pengguna',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
        ),

        const SizedBox(height: 9),

        // Informasi pengguna dari Firestore
        appCard(
          child: Column(
            children: [
              ProfileRow(
                icon: Icons.badge_outlined,
                label: 'Nomor Induk Mahasiswa',
                value: nim,
              ),

              const Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
              ),

              const Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.apartment,
                label: 'Departemen',
                value: department,
              ),

              const Divider(
                color: line,
                height: 20,
              ),

              ProfileRow(
                icon: Icons.work_outline,
                label: 'Jabatan',
                value: position,
              ),
            ],
          ),
        ),

        if (profile == null) ...[
          const SizedBox(height: 12),
          const Text(
            'Data profil belum tersedia di Firestore. '
                'Silakan hubungi admin HR.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: muted,
            ),
          ),
        ],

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

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        const AppTopBar(),

        const SizedBox(height: 22),

        FutureBuilder<Map<String, dynamic>?>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: navy,
                  ),
                ),
              );
            }

            if (snapshot.hasError) {
              return appCard(
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: red,
                      size: 35,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Gagal memuat profil',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _refreshProfile,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        _showLogoutConfirmation(context);
                      },
                      icon: const Icon(Icons.logout, size: 17),
                      label: const Text('Logout'),
                    ),
                  ],
                ),
              );
            }

            return _buildProfileContent(snapshot.data);
          },
        ),
      ],
    );
  }
}
