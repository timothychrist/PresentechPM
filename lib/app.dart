import 'package:flutter/material.dart';
import 'package:presentech/core/theme/app_theme.dart';
import 'package:presentech/features/auth/login_page.dart';

class PresenTechApp extends StatelessWidget {
  const PresenTechApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PresenTech',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const LoginPage(),
  );
}
