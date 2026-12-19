import 'package:flutter/material.dart';

/// Lilia Store brand palette (light workspace, royal blue accents).
abstract final class AppColors {
  static const primary = Color(0xFF1D4ED8);
  static const primaryDark = Color(0xFF1E40AF);
  static const primaryLight = Color(0xFF3B82F6);
  static const secondary = Color(0xFF60A5FA);

  static const scaffold = Color(0xFFF5F8FF);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEFF6FF);
  static const surfaceElevated = Color(0xFFFAFCFF);
  static const border = Color(0xFFD6E2F5);
  static const text = Color(0xFF0F172A);
  static const textMuted = Color(0xFF64748B);
  static const textHint = Color(0xFF94A3B8);

  static const snackBar = Color(0xFF0F172A);
  static const error = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFD97706);
  static const info = Color(0xFF0284C7);
  static const errorSoft = Color(0xFFFFF1F2);
  static const successSoft = Color(0xFFECFDF5);
  static const warningSoft = Color(0xFFFFFBEB);
  static const infoSoft = Color(0xFFF0F9FF);

  static BoxDecoration card({
    double radius = 16,
    Color color = surface,
    Color borderColor = border,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor),
    boxShadow: const [
      BoxShadow(color: Color(0x0D1E3A8A), blurRadius: 22, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x08FFFFFF), blurRadius: 2, offset: Offset(0, -1)),
    ],
  );
}
