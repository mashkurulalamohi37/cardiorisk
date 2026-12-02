import 'package:flutter/material.dart';

/// Spacing and Ergonomic Hit-Target Tokens (Vercel Guidelines & DESIGN.md)
class AppSpacing {
  // 4px Base Grid
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space48 = 48.0;

  // Touch Target & Accessibility Rule: Minimum 44x44px for every mobile touch point
  static const double minTouchTarget = 44.0;
  static const BoxConstraints minHitConstraints = BoxConstraints(
    minWidth: minTouchTarget,
    minHeight: minTouchTarget,
  );

  // Border Radii
  static const double radiusSm = 6.0;
  static const double radiusMd = 10.0;
  static const double radiusLg = 16.0;
  static const double radiusFull = 9999.0;

  static final BorderRadius roundedSm = BorderRadius.circular(radiusSm);
  static final BorderRadius roundedMd = BorderRadius.circular(radiusMd);
  static final BorderRadius roundedLg = BorderRadius.circular(radiusLg);
  static final BorderRadius roundedFull = BorderRadius.circular(radiusFull);

  // Common Paddings
  static const EdgeInsets paddingCard = EdgeInsets.all(16.0);
  static const EdgeInsets paddingScreen = EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0);
  static const EdgeInsets paddingBadge = EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0);
  static const EdgeInsets paddingButton = EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0);
}
