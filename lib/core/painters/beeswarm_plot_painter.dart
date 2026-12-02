import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';

class BeeswarmFeature {
  final String name;
  final double meanShap;
  final List<double> values; // normalized -1.0 to 1.0

  const BeeswarmFeature({
    required this.name,
    required this.meanShap,
    required this.values,
  });
}

class BeeswarmPlotWidget extends StatelessWidget {
  final List<BeeswarmFeature> features;
  final double height;

  const BeeswarmPlotWidget({
    super.key,
    required this.features,
    this.height = 240.0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Global SHAP Summary (Cohort Distribution)", style: AppTypography.heading3),
                const SizedBox(height: 2),
                Text("Higher feature values push risk higher; dot density reflects patient sample spread", style: AppTypography.bodySm),
              ],
            ),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF38BDF8), Color(0xFFF43F5E)],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text("Low → High Value", style: AppTypography.bodySm.copyWith(fontSize: 10)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: height,
          child: CustomPaint(
            size: Size.infinite,
            painter: _BeeswarmPainter(features: features),
          ),
        ),
      ],
    );
  }
}

class _BeeswarmPainter extends CustomPainter {
  final List<BeeswarmFeature> features;

  _BeeswarmPainter({required this.features});

  @override
  void paint(Canvas canvas, Size size) {
    if (features.isEmpty) return;

    const leftMargin = 95.0;
    const rightMargin = 16.0;
    const topMargin = 10.0;
    const bottomMargin = 20.0;

    final plotWidth = size.width - leftMargin - rightMargin;
    final plotHeight = size.height - topMargin - bottomMargin;
    final rowHeight = plotHeight / features.length;
    final midX = leftMargin + plotWidth / 2;

    // Draw central zero reference line
    final zeroLinePaint = Paint()
      ..color = AppColors.borderStrong
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(midX, topMargin), Offset(midX, size.height - bottomMargin), zeroLinePaint);

    final rng = math.Random(42);

    for (int r = 0; r < features.length; r++) {
      final f = features[r];
      final y = topMargin + r * rowHeight + rowHeight / 2;

      // Feature Label
      final textSpan = TextSpan(
        text: f.name,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(leftMargin - textPainter.width - 10, y - textPainter.height / 2));

      // Plot Beeswarm Dots
      for (final val in f.values) {
        final xOffset = val * (plotWidth * 0.42);
        final dotX = (midX + xOffset).clamp(leftMargin + 4, size.width - rightMargin - 4);
        
        // Slight vertical jitter to create natural beeswarm dispersion
        final jitter = (rng.nextDouble() - 0.5) * (rowHeight * 0.55);
        final dotY = y + jitter;

        // Color based on feature value (-1 to 1)
        final normalizedColor = (val + 1.0) / 2.0;
        final dotColor = Color.lerp(
          const Color(0xFF38BDF8), // Cyan/Blue for low value
          const Color(0xFFF43F5E), // Rose Red for high value
          normalizedColor.clamp(0.0, 1.0),
        )!;

        final dotPaint = Paint()
          ..color = dotColor.withOpacity(0.65)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(dotX, dotY), 2.2, dotPaint);
      }
    }

    // X Axis Labels
    final xLabels = ["-1.5 (Protective)", "0.0", "+1.5 (Risk Driver)"];
    final xPositions = [leftMargin + 20, midX, size.width - rightMargin - 40];
    for (int i = 0; i < xLabels.length; i++) {
      final textSpan = TextSpan(
        text: xLabels[i],
        style: const TextStyle(color: AppColors.textTertiary, fontSize: 9.5),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(xPositions[i] - textPainter.width / 2, size.height - bottomMargin + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _BeeswarmPainter oldDelegate) {
    return oldDelegate.features != features;
  }
}
