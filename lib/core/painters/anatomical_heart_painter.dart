import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';

class AnatomicalHeartWidget extends StatefulWidget {
  final double stressLevel; // 0.0 to 1.0 (e.g. 0.85)
  final String primaryRiskRegion;
  final double size;

  const AnatomicalHeartWidget({
    super.key,
    this.stressLevel = 0.85,
    this.primaryRiskRegion = "Left Ventricular Ischemia & Anterior Wall Stress",
    this.size = 200.0,
  });

  @override
  State<AnatomicalHeartWidget> createState() => _AnatomicalHeartWidgetState();
}

class _AnatomicalHeartWidgetState extends State<AnatomicalHeartWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = 1.0 + (_pulseController.value * 0.04 * widget.stressLevel);
        return SizedBox(
          width: widget.size,
          height: widget.size * 1.1,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale,
                child: CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _AnatomicalHeartPainter(
                    stressLevel: widget.stressLevel,
                    pulseFactor: _pulseController.value,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurfaceSecondary.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.severityCritical.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 13, color: AppColors.severityCritical),
                      const SizedBox(width: 5),
                      Text(
                        "LV ISCHEMIA ALERT",
                        style: AppTypography.badgeText.copyWith(
                          fontSize: 9.5,
                          color: AppColors.severityCritical,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnatomicalHeartPainter extends CustomPainter {
  final double stressLevel;
  final double pulseFactor;

  _AnatomicalHeartPainter({
    required this.stressLevel,
    required this.pulseFactor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.46;
    final w = size.width;
    final h = size.height;

    // 1. Draw glowing ambient halo behind heart
    final haloPaint = Paint()
      ..color = (stressLevel > 0.6 ? AppColors.severityCritical : AppColors.brandTeal)
          .withOpacity(0.18 + 0.12 * pulseFactor)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
    canvas.drawCircle(Offset(cx, cy), w * 0.35, haloPaint);

    // 2. Base Heart Muscle Path
    final heartPath = Path();
    heartPath.moveTo(cx, cy + h * 0.36); // Apex of heart

    // Left Ventricular curve up to left atrium
    heartPath.cubicTo(
      cx - w * 0.44, cy + h * 0.15,
      cx - w * 0.42, cy - h * 0.20,
      cx - w * 0.15, cy - h * 0.25,
    );

    // Superior Aorta & Pulmonary Artery arch
    heartPath.cubicTo(
      cx - w * 0.08, cy - h * 0.42,
      cx + w * 0.18, cy - h * 0.42,
      cx + w * 0.16, cy - h * 0.22,
    );

    // Right Ventricle and Atrium down to apex
    heartPath.cubicTo(
      cx + w * 0.42, cy - h * 0.18,
      cx + w * 0.40, cy + h * 0.18,
      cx, cy + h * 0.36,
    );
    heartPath.close();

    // Muscle base fill gradient
    final muscleGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF881337), // Deep myocardial red
        const Color(0xFF4C0519),
        (stressLevel > 0.6) ? AppColors.severityCritical.withOpacity(0.8) : const Color(0xFF1E293B),
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final musclePaint = Paint()
      ..shader = muscleGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;
    canvas.drawPath(heartPath, musclePaint);

    // Heart Outline
    final outlinePaint = Paint()
      ..color = (stressLevel > 0.6 ? AppColors.severityCritical : AppColors.brandTeal).withOpacity(0.8)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    canvas.drawPath(heartPath, outlinePaint);

    // 3. Draw Coronary Arterial Network (Left Anterior Descending & Circumflex)
    final ladArtery = Path();
    ladArtery.moveTo(cx - w * 0.05, cy - h * 0.22);
    ladArtery.cubicTo(
      cx - w * 0.08, cy,
      cx - w * 0.02, cy + h * 0.15,
      cx - w * 0.04, cy + h * 0.30,
    );

    final rcaArtery = Path();
    rcaArtery.moveTo(cx + w * 0.12, cy - h * 0.15);
    rcaArtery.cubicTo(
      cx + w * 0.22, cy,
      cx + w * 0.18, cy + h * 0.18,
      cx + w * 0.08, cy + h * 0.28,
    );

    final arteryGlow = Paint()
      ..color = AppColors.telemetryEcg.withOpacity(0.5)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(ladArtery, arteryGlow);
    canvas.drawPath(rcaArtery, arteryGlow);

    final arteryLine = Paint()
      ..color = AppColors.telemetryEcg
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(ladArtery, arteryLine);
    canvas.drawPath(rcaArtery, arteryLine);

    // 4. Critical Stress Ischemia Hotspot (Left Ventricular Wall)
    if (stressLevel > 0.5) {
      final hotspotCenter = Offset(cx - w * 0.16, cy + h * 0.08);
      final hotspotPaint = Paint()
        ..color = AppColors.severityCritical.withOpacity(0.65 + 0.25 * pulseFactor)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawCircle(hotspotCenter, w * 0.18, hotspotPaint);

      // Warning target reticle
      final ringPaint = Paint()
        ..color = Colors.white.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(hotspotCenter, w * 0.12 * (1.0 + 0.15 * pulseFactor), ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AnatomicalHeartPainter oldDelegate) {
    return oldDelegate.stressLevel != stressLevel ||
        oldDelegate.pulseFactor != pulseFactor;
  }
}
