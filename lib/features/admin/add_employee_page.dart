import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:presentech/core/constants/app_colors.dart';
import 'package:presentech/core/theme/input_styles.dart';
import 'package:presentech/core/utils/snackbar.dart';
import 'package:presentech/features/admin/employee_admin_service.dart';
import 'package:presentech/shared/widgets/field_label.dart';

class AddEmployeePage extends StatefulWidget {
  const AddEmployeePage({super.key});

  @override
  State<AddEmployeePage> createState() => _AddEmployeePageState();
}

class _AddEmployeePageState extends State<AddEmployeePage> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _department = TextEditingController();
  final _position = TextEditingController();

  final EmployeeAdminService _service = EmployeeAdminService();

  String _role = 'employee';
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _department.dispose();
    _position.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final result = await _service.createEmployee(
        name: _name.text,
        email: _email.text,
        department: _department.text,
        position: _position.text,
        role: _role,
      );

      if (!mounted) return;

      Navigator.pop(context, result);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      switch (e.code) {
        case 'email-already-in-use':
          showAppMessage(
            context,
            'Email ini sudah punya akun login. Jika data karyawannya belum '
            'ada, buat dokumen di Firestore dengan Document ID = UID akun '
            'tersebut (lihat Authentication > Users).',
          );
          break;
        case 'invalid-email':
          showAppMessage(context, 'Format email tidak valid.');
          break;
        case 'operation-not-allowed':
          showAppMessage(
            context,
            'Metode Email/Password belum diaktifkan di Firebase Authentication.',
          );
          break;
        case 'network-request-failed':
          showAppMessage(context, 'Periksa koneksi internet kamu.');
          break;
        default:
          showAppMessage(
            context,
            'Gagal membuat akun: ${e.message ?? e.code}',
          );
      }
    } catch (e) {
      if (!mounted) return;

      final text = e.toString();
      final isPermission = text.contains('permission-denied');

      showAppMessage(
        context,
        isPermission
            ? 'Tidak punya izin menulis ke data karyawan. '
                'Periksa Firestore rules. Akun login tidak dibuat.'
            : 'Gagal menyimpan karyawan: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Text(
          'Tambah Karyawan',
          style: TextStyle(fontWeight: FontWeight.w800, color: navy),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FieldLabel('Nama lengkap'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      enabled: !_isSaving,
                      decoration: appInputDecoration(
                        'Nama karyawan',
                        Icons.person_outline,
                      ),
                      validator: (v) => _required(v, 'Nama'),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Email'),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      enabled: !_isSaving,
                      decoration: appInputDecoration(
                        'email@perusahaan.com',
                        Icons.mail_outline,
                      ),
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Email wajib diisi';
                        if (!_emailPattern.hasMatch(value)) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Departemen'),
                    TextFormField(
                      controller: _department,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      enabled: !_isSaving,
                      decoration: appInputDecoration(
                        'Mis. Engineering',
                        Icons.apartment_outlined,
                      ),
                      validator: (v) => _required(v, 'Departemen'),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Jabatan'),
                    TextFormField(
                      controller: _position,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      enabled: !_isSaving,
                      decoration: appInputDecoration(
                        'Mis. Staff',
                        Icons.badge_outlined,
                      ),
                      validator: (v) => _required(v, 'Jabatan'),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Peran'),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'employee',
                          label: Text('Karyawan'),
                          icon: Icon(Icons.person_outline),
                        ),
                        ButtonSegment(
                          value: 'admin',
                          label: Text('Admin'),
                          icon: Icon(Icons.admin_panel_settings_outlined),
                        ),
                      ],
                      selected: {_role},
                      onSelectionChanged: _isSaving
                          ? null
                          : (selection) =>
                              setState(() => _role = selection.first),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Karyawan akan menerima email untuk membuat kata '
                      'sandinya sendiri. Kamu tidak perlu membagikan password.',
                      style: TextStyle(fontSize: 11, color: muted, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: navy,
                        minimumSize: const Size.fromHeight(49),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: _isSaving ? null : _save,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.person_add_alt_1, size: 18),
                      label: Text(
                        _isSaving ? 'Menyimpan...' : 'Simpan Karyawan',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
