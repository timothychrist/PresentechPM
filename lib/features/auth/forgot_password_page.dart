import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/core/theme/input_styles.dart';
import 'package:presentech/core/utils/snackbar.dart';
import 'package:presentech/features/auth/auth_service.dart';
import 'package:presentech/shared/widgets/field_label.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  /// Diisi dari kolom email di halaman login (jika sudah diketik).
  final String initialEmail;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const int _resendCooldownSeconds = 60;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);

  final AuthService _authService = AuthService();

  Timer? _timer;
  bool _isSending = false;
  String? _sentTo;
  int _cooldown = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _resendCooldownSeconds);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() => _cooldown--);

      if (_cooldown <= 0) {
        timer.cancel();
      }
    });
  }

  void _markSent(String email) {
    if (!mounted) return;
    setState(() => _sentTo = email);
    _startCooldown();
  }

  Future<void> _send() async {
    if (_isSending || _cooldown > 0) return;

    final email = _email.text.trim();

    if (email.isEmpty) {
      showAppMessage(context, 'Email wajib diisi.');
      return;
    }

    if (!_emailPattern.hasMatch(email)) {
      showAppMessage(context, 'Format email tidak valid.');
      return;
    }

    setState(() => _isSending = true);

    try {
      await _authService.sendPasswordResetEmail(email);
      _markSent(email);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      switch (e.code) {
        case 'user-not-found':
          // Sengaja tampil sama seperti sukses agar orang luar tidak bisa
          // mengecek email mana yang terdaftar.
          _markSent(email);
          break;
        case 'invalid-email':
          showAppMessage(context, 'Format email tidak valid.');
          break;
        case 'too-many-requests':
          showAppMessage(context, 'Terlalu banyak percobaan. Coba lagi nanti.');
          break;
        case 'network-request-failed':
          showAppMessage(context, 'Periksa koneksi internet kamu.');
          break;
        default:
          showAppMessage(
            context,
            'Gagal mengirim email: ${e.message ?? e.code}',
          );
      }
    } catch (e) {
      if (!mounted) return;
      showAppMessage(context, 'Gagal mengirim email: $e');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Email'),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _send(),
          decoration: appInputDecoration(
            'Masukkan email akun',
            Icons.mail_outline,
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: navy,
            minimumSize: const Size.fromHeight(49),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          onPressed: _isSending ? null : _send,
          icon: _isSending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 18),
          label: Text(
            _isSending ? 'Mengirim...' : 'Kirim Tautan Reset',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Biasa masuk dengan Google? Akun tersebut tidak memakai kata sandi '
          'PresenTech. Kembali ke halaman login lalu pilih '
          '"Masuk dengan Google".',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: muted, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildSent(String email) {
    final canResend = _cooldown <= 0 && !_isSending;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF1FBF8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBFE8DD)),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.mark_email_read_outlined,
                color: green,
                size: 36,
              ),
              const SizedBox(height: 10),
              const Text(
                'Cek email kamu',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Jika $email terdaftar, tautan untuk mengatur ulang kata '
                'sandi sudah dikirim. Periksa juga folder spam.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: muted, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
            side: const BorderSide(color: line),
          ),
          onPressed: canResend ? _send : null,
          child: Text(
            canResend ? 'Kirim ulang email' : 'Kirim ulang dalam $_cooldown detik',
            style: const TextStyle(fontWeight: FontWeight.w700, color: navy),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () {
            _timer?.cancel();
            setState(() {
              _sentTo = null;
              _cooldown = 0;
            });
          },
          child: const Text(
            'Gunakan email lain',
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: navy),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.lock_reset_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Lupa Kata Sandi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masukkan email akun kamu. Kami akan mengirim tautan '
                    'untuk membuat kata sandi baru.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: muted, height: 1.4),
                  ),
                  const SizedBox(height: 32),
                  if (sentTo == null) _buildForm() else _buildSent(sentTo),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
