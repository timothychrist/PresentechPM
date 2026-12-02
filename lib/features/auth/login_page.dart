
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/core/theme/input_styles.dart';
import 'package:presentech/shared/widgets/field_label.dart';
import 'package:presentech/core/utils/snackbar.dart';

import 'package:presentech/features/shell/main_shell.dart';
import 'package:presentech/features/admin/admin_shell.dart';
import 'package:presentech/features/auth/auth_service.dart';
import 'package:presentech/features/auth/role_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final pass = TextEditingController();

  bool remember = false;
  bool obscure = true;
  bool isLoading = false;

  Future<void> _login() async {
    if (email.text.trim().isEmpty || pass.text.isEmpty) {
      showAppMessage(context, 'Email dan password wajib diisi.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await AuthService().login(
        email: email.text.trim(),
        password: pass.text,
      );

      final role = await RoleService().getCurrentUserRole();

      if (!mounted) return;

      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminShell(),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const MainShell(),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          message = 'Email atau password salah.';
          break;
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'too-many-requests':
          message = 'Terlalu banyak percobaan. Coba lagi nanti.';
          break;
        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;
        default:
          message = 'Login gagal: ${e.message ?? e.code}';
      }

      showAppMessage(context, message);
    } catch (e) {
      // Jika login berhasil tetapi data role tidak valid,
      // jangan biarkan akun tertinggal dalam keadaan login.
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      showAppMessage(
        context,
        'Tidak dapat membuka akun: $e',
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 34),
                  Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'PresenTech',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Workforce Time & Attendance System',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 48),
                  const FieldLabel('Email'),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: appInputDecoration(
                      'Masukkan email akun',
                      Icons.badge_outlined,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('Kata Sandi'),
                  TextField(
                    controller: pass,
                    obscureText: obscure,
                    onSubmitted: (_) {
                      if (!isLoading) _login();
                    },
                    decoration: appInputDecoration(
                      'Masukkan kata sandi akun',
                      Icons.lock_outline,
                    ).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() => obscure = !obscure);
                        },
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        height: 28,
                        child: Checkbox(
                          value: remember,
                          activeColor: navy,
                          onChanged: (value) {
                            setState(() {
                              remember = value ?? false;
                            });
                          },
                        ),
                      ),
                      const Text(
                        'Ingat Saya',
                        style: TextStyle(
                          fontSize: 11,
                          color: muted,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          showAppMessage(
                            context,
                            'Hubungi administrator HR untuk reset kata sandi.',
                          );
                        },
                        child: const Text(
                          'Lupa Kata Sandi?',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: navy,
                      minimumSize: const Size.fromHeight(49),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    onPressed: isLoading ? null : _login,
                    icon: isLoading
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.login_rounded, size: 18),
                    label: Text(
                      isLoading
                          ? 'Memeriksa akun...'
                          : 'Masuk ke PresenTech',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 70),
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: const Color(0xFFF7FAFC),
                    child: const Column(
                      children: [
                        Text(
                          'Versi Aplikasi v1.0.0 • Universitas Esa Unggul Kelompok 7',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            color: muted,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Hak Cipta Terlindungi © 2025 PresenTech Mobile Platform',
                          style: TextStyle(
                            fontSize: 8,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
