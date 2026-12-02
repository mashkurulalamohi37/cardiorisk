import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';

class RadialRiskGauge extends StatefulWidget {
  final double score; // 0.0 to 1.0 (e.g. 0.85 = 85%)
  final double size;
  final String label;
  final double? confidence; // e.g. 0.942 = 94.2%

  const RadialRiskGauge({
    super.key,
    required this.score,
    this.size = 220.0,
    this.label = "Total Risk Level",
    this.confidence,
  });

  @override
  State<RadialRiskGauge> createState() => _RadialRiskGaugeState();
}

class _RadialRiskGaugeState extends State<RadialRiskGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(RadialRiskGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _riskTier {
    if (widget.score >= 0.75) return "CRITICAL HIGH";
    if (widget.score >= 0.50) return "HIGH RISK";
    if (widget.score >= 0.25) return "MODERATE";
    return "LOW / STABLE";
  }

  Color get _tierColor {
    if (widget.score >= 0.75) return AppColors.severityCritical;
    if (widget.score >= 0.50) return const Color(0xFFF97316); // Orange
    if (widget.score >= 0.25) return AppColors.severityWarning;
    return AppColors.severityStable;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final animatedScore = widget.score * _animation.value;
        return SizedBox(
          width: widget.size,
          height: widget.size * 0.88,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RadialRiskPainter(
                  score: animatedScore,
                  tierColor: _tierColor,
                ),
              ),
              Positioned(
                top: widget.size * 0.32,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "${(animatedScore * 100).toInt()}%",
                      style: AppTypography.displayLg.copyWith(
                        fontSize: widget.size * 0.18,
                        fontWeight: FontWeight.w800,
                        color: _tierColor,
                      ),
                    ),
                    Text(
                      "${(animatedScore * 10).toStringAsFixed(1)} / 10",
                      style: AppTypography.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _tierColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: _tierColor.withOpacity(0.5)),
                      ),
                      child: Text(
                        _riskTier,
                        style: AppTypography.badgeText.copyWith(
                          color: _tierColor,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    if (widget.confidence != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        "AI CONF: ${(widget.confidence! * 100).toStringAsFixed(1)}%",
                        style: AppTypography.bodySm.copyWith(
                          fontSize: 9.5,
                          color: AppColors.textTertiary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                bottom: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("LOW", style: AppTypography.bodySm.copyWith(fontSize: 10, color: AppColors.severityStable)),
                    SizedBox(width: widget.size * 0.42),
                    Text("HIGH", style: AppTypography.bodySm.copyWith(fontSize: 10, color: AppColors.severityCritical)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RadialRiskPainter extends CustomPainter {
  final double score;
  final Color tierColor;

  _RadialRiskPainter({
    required this.score,
    required this.tierColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.52);
    final radius = size.width * 0.38;
    const startAngle = math.pi * 0.8;
    const sweepAngle = math.pi * 1.4;

    // 1. Background Arc (Muted Track)
    final trackPaint = Paint()
      ..color = AppColors.borderSubtle
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      trackPaint,
    );

    // 2. Active Gradient Arc
    final activeSweep = sweepAngle * score.clamp(0.0, 1.0);
    if (activeSweep > 0.01) {
      final gradient = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: const [
          AppColors.severityStable,
          AppColors.severityWarning,
          Color(0xFFF97316),
          AppColors.severityCritical,
        ],
        stops: const [0.0, 0.33, 0.66, 1.0],
      );

      final activePaint = Paint()
        ..shader = gradient.createShader(Rect.fromCircle(center: center, radius: radius))
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        activeSweep,
        false,
        activePaint,
      );

      // Arc Glow
      final glowPaint = Paint()
        ..color = tierColor.withOpacity(0.3)
        ..strokeWidth = 16
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        activeSweep,
        false,
        glowPaint,
      );

      // Indicator Head Dot
      final headAngle = startAngle + activeSweep;
      final headX = center.dx + radius * math.cos(headAngle);
      final headY = center.dy + radius * math.sin(headAngle);

      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(headX, headY), 5, dotPaint);

      final dotHalo = Paint()
        ..color = tierColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(Offset(headX, headY), 8, dotHalo);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialRiskPainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.tierColor != tierColor;
  }
}
