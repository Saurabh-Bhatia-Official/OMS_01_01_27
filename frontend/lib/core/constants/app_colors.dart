import 'package:flutter/material.dart';

/// Application color palette matching the OMS design system.
class AppColors {
  AppColors._();

  static const Color primaryBlue = Color(0xFF21679F);
  static const Color darkBlue = Color(0xFF153F63);
  static const Color lightBlue = Color(0xFFEAF5FC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF4F8FC);
  static const Color successGreen = Color(0xFF35A66A);

  // Supporting semantic & neutral tones
  static const Color textPrimary = Color(0xFF162B42);
  static const Color textSecondary = Color(0xFF5B7088);
  static const Color textMuted = Color(0xFF8A9BB0);
  static const Color border = Color(0xFFD8E4F0);
  static const Color divider = Color(0xFFE6EEF6);
  static const Color warningAmber = Color(0xFFE59A23);
  static const Color dangerRed = Color(0xFFD94A4A);
  static const Color lightGreen = Color(0xFFE8F7EF);
  static const Color lightAmber = Color(0xFFFFF5E5);
  static const Color lightRed = Color(0xFFFDECEC);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBlue, darkBlue],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [darkBlue, Color(0xFF0F2E49)],
  );

  static const LinearGradient cardAccentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B78B5), primaryBlue],
  );
}
