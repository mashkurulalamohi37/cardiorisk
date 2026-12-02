import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_spacing.dart';

class AsyncButton extends StatefulWidget {
  final Future<void> Function()? onPressed;
  final String label;
  final IconData? icon;
  final bool isSecondary;
  final Color? color;
  final double? width;

  const AsyncButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isSecondary = false,
    this.color,
    this.width,
  });

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _isLoading = false;

  Future<void> _handlePress() async {
    if (_isLoading || widget.onPressed == null) return;
    setState(() => _isLoading = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? (widget.isSecondary ? AppColors.brandCyan : AppColors.brandTeal);

    Widget child;
    if (_isLoading) {
      child = SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(
            widget.isSecondary ? effectiveColor : Colors.white,
          ),
        ),
      );
    } else {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 16),
            const SizedBox(width: 8),
          ],
          Text(widget.label),
        ],
      );
    }

    if (widget.isSecondary) {
      return SizedBox(
        width: widget.width,
        height: AppSpacing.minTouchTarget,
        child: OutlinedButton(
          onPressed: _isLoading ? null : _handlePress,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: effectiveColor.withOpacity(0.6)),
            foregroundColor: effectiveColor,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      width: widget.width,
      height: AppSpacing.minTouchTarget,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handlePress,
        style: ElevatedButton.styleFrom(
          backgroundColor: effectiveColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
        ),
        child: child,
      ),
    );
  }
}
