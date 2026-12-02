import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_spacing.dart';

class CardSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final List<BoxShadow>? boxShadow;

  const CardSurface({
    super.key,
    required this.child,
    this.padding = AppSpacing.paddingCard,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.width,
    this.height,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.bgSurfacePrimary,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(
          color: borderColor ?? AppColors.borderSubtle,
          width: 1,
        ),
        boxShadow: boxShadow ??
            const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        borderRadius: AppSpacing.roundedLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedLg,
          hoverColor: AppColors.bgSurfaceTertiary.withOpacity(0.5),
          splashColor: AppColors.brandTeal.withOpacity(0.1),
          child: content,
        ),
      );
    }

    return content;
  }
}
