import 'package:flutter/material.dart';

/// Semantic Design Tokens from DESIGN.md (Awesome DESIGN.md Specification)
class AppColors {
  // Canvas & Surfaces (Dark Obsidian Mode)
  static const Color bgCanvas = Color(0xFF0A0E17);
  static const Color bgSurfacePrimary = Color(0xFF111827);
  static const Color bgSurfaceSecondary = Color(0xFF182234);
  static const Color bgSurfaceTertiary = Color(0xFF1F2E45);
  static const Color borderSubtle = Color(0xFF1E293B);
  static const Color borderStrong = Color(0xFF334155);
  static const Color borderAccent = Color(0xFF00D2B4);

  // Brand Accents (Linear/Precision Clinical Aesthetics - No generic purple/blue gradients)
  static const Color brandTeal = Color(0xFF00D2B4);
  static const Color brandTealGlow = Color(0x3300D2B4);
  static const Color brandCyan = Color(0xFF0EA5E9);
  static const Color brandCyanGlow = Color(0x330EA5E9);

  // Clinical Severity Tokens
  static const Color severityCritical = Color(0xFFF43F5E); // Rose Red - High Risk, AFIB, Crisis
  static const Color severityCriticalBg = Color(0x1FF43F5E);
  static const Color severityCriticalGlow = Color(0x4DF43F5E);

  static const Color severityWarning = Color(0xFFF59E0B); // Amber - Moderate Risk, Watch
  static const Color severityWarningBg = Color(0x1FF59E0B);
  static const Color severityWarningGlow = Color(0x4DF59E0B);

  static const Color severityStable = Color(0xFF10B981); // Emerald Teal - Low Risk, Stable Sinus
  static const Color severityStableBg = Color(0x1F10B981);
  static const Color severityStableGlow = Color(0x4D10B981);

  // Text & Content Hierarchy
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textTertiary = Color(0xFF64748B);
  static const Color textBrand = Color(0xFF00D2B4);

  // Telemetry & Multimodal Visualizations
  static const Color telemetryEcg = Color(0xFF00F5D4);
  static const Color telemetrySystolic = Color(0xFF38BDF8);
  static const Color telemetryDiastolic = Color(0xFFFB7185);
  static const Color telemetryGlucoseFasting = Color(0xFFFBBF24);
  static const Color telemetryGlucosePostMeal = Color(0xFFC084FC);
  static const Color telemetryTroponin = Color(0xFFE11D48);
  static const Color telemetryBnp = Color(0xFF818CF8);
  static const Color telemetryHeartRate = Color(0xFF34D399);

  // Light Mode Equivalents (Medical Crisp)
  static const Color lightBgCanvas = Color(0xFFF8FAFC);
  static const Color lightBgSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
}
