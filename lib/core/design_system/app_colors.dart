import 'package:flutter/material.dart';

/// Crisp Clinical Light Design Tokens (Aligned with CardioRisk-BD & Linear/Stripe Clinical SaaS)
class AppColors {
  // Canvas & Surfaces (Crisp Alabaster & Pure White)
  static const Color bgCanvas = Color(0xFFF4F6F9);
  static const Color bgSurfacePrimary = Color(0xFFFFFFFF);
  static const Color bgSurfaceSecondary = Color(0xFFF8FAFC);
  static const Color bgSurfaceTertiary = Color(0xFFEFF3F8);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color borderAccent = Color(0xFF0D9488);

  // Brand Accents (Deep Clinical Navy & Medical Teal — Zero Neon / Zero AI Slop)
  static const Color brandTeal = Color(0xFF0D9488);
  static const Color brandTealGlow = Color(0x1A0D9488);
  static const Color brandCyan = Color(0xFF0284C7);
  static const Color brandCyanGlow = Color(0x1A0284C7);
  static const Color brandNavy = Color(0xFF122550);

  // Clinical Severity Tokens (High-Contrast Medical Grade)
  static const Color severityCritical = Color(0xFFDC2626); // Clinical Crimson
  static const Color severityCriticalBg = Color(0xFFFEF2F2);
  static const Color severityCriticalGlow = Color(0x26DC2626);

  static const Color severityWarning = Color(0xFFD97706); // Clinical Amber
  static const Color severityWarningBg = Color(0xFFFFFBEB);
  static const Color severityWarningGlow = Color(0x26D97706);

  static const Color severityStable = Color(0xFF059669); // Clinical Emerald
  static const Color severityStableBg = Color(0xFFECFDF5);
  static const Color severityStableGlow = Color(0x26059669);

  // Text & Content Hierarchy (WCAG AAA Contrast on White/Alabaster)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textTertiary = Color(0xFF64748B);
  static const Color textBrand = Color(0xFF0D9488);

  // Telemetry & Multimodal Visualizations
  static const Color telemetryEcg = Color(0xFF0D9488);
  static const Color telemetrySystolic = Color(0xFF0284C7);
  static const Color telemetryDiastolic = Color(0xFFE11D48);
  static const Color telemetryGlucoseFasting = Color(0xFFD97706);
  static const Color telemetryGlucosePostMeal = Color(0xFF7C3AED);
  static const Color telemetryTroponin = Color(0xFFDC2626);
  static const Color telemetryBnp = Color(0xFF4F46E5);
  static const Color telemetryHeartRate = Color(0xFF059669);
}
