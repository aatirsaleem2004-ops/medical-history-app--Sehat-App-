import 'package:flutter/material.dart';

/// Clinical Blue + White healthcare design tokens.
///
/// Calm by default: clinical blue is the single brand color, white surfaces
/// carry the content, and red appears only for blood-related identity and
/// genuine alerts — never as the global theme.
abstract final class AppColors {
  // ---- Primary Clinical Blue + White theme ----
  static const Color primary = Color(0xFF1F66CC); // primary clinical blue
  static const Color deepBlue = Color(0xFF174E9E); // emphasis / interaction
  static const Color softBlue = Color(0xFFE3EEFB); // subtle highlights
  static const Color veryLightBlue =
      Color(0xFFF2F7FE); // section backgrounds
  static const Color background = Color(0xFFF7FAFE); // main background
  static const Color card = Color(0xFFFFFFFF); // cards and forms
  static const Color textPrimary = Color(0xFF1F2C3D); // primary text
  static const Color textSecondary = Color(0xFF5F6E82); // secondary text
  static const Color border = Color(0xFFD7E3F4); // borders and dividers

  // ---- Dedicated blood section ----
  static const Color blood = Color(0xFFB42332); // primary blood accent
  static const Color bloodSoft = Color(0xFFFDEBEC); // subtle blood highlight

  // ---- Semantic status colors ----
  static const Color success = Color(0xFF15803D);
  static const Color successBg = Color(0xFFE6F3EA);
  static const Color warning = Color(0xFF92400E);
  static const Color warningBg = Color(0xFFFBF1DE);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoBg = Color(0xFFE9F0FD);
  static const Color error = Color(0xFFB42332);
  static const Color errorBg = Color(0xFFFDEBEC);

  // ---- Neutrals ----
  static const Color neutralBg = Color(0xFFEDF2F9);
  static const Color white = Color(0xFFFFFFFF);

  // ---- Shadows ----
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F1F2C3D),
      blurRadius: 18,
      offset: Offset(0, 4),
      spreadRadius: -2,
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: Color(0x401F66CC),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x1A1F2C3D),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
