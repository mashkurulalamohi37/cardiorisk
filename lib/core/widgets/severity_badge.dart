import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';
import '../design_system/app_spacing.dart';

enum ClinicalSeverity {
  critical,
  warning,
  stable,
  info,
}

class SeverityBadge extends StatelessWidget {
  final String label;
  final ClinicalSeverity severity;
  final IconData? icon;
  final bool isOutlined;
  final double? fontSize;

  const SeverityBadge({
    super.key,
    required this.label,
    required this.severity,
    this.icon,
    this.isOutlined = false,
    this.fontSize,
  });

  Color get _color {
    switch (severity) {
      case ClinicalSeverity.critical:
        return AppColors.severityCritical;
      case ClinicalSeverity.warning:
        return AppColors.severityWarning;
      case ClinicalSeverity.stable:
        return AppColors.severityStable;
      case ClinicalSeverity.info:
        return AppColors.brandCyan;
    }
  }

  Color get _bgColor {
    switch (severity) {
      case ClinicalSeverity.critical:
        return AppColors.severityCriticalBg;
      case ClinicalSeverity.warning:
        return AppColors.severityWarningBg;
      case ClinicalSeverity.stable:
        return AppColors.severityStableBg;
      case ClinicalSeverity.info:
        return AppColors.brandCyanGlow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOutlined ? Colors.transparent : _bgColor,
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(
          color: _color.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: _color),
            const SizedBox(width: 4),
          ],
          Text(
            label.toUpperCase(),
            style: AppTypography.badgeText.copyWith(
              color: _color,
              fontSize: fontSize ?? 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
