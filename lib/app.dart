import 'package:flutter/material.dart';
import 'core/app_colors.dart';
import 'screens/auth/login_screen.dart';

class CuanlyApp extends StatelessWidget {
  const CuanlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cuanly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}