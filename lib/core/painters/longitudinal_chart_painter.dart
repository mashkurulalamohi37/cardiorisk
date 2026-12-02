import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';
import '../design_system/app_typography.dart';

class BpDataPoint {
  final String dateLabel;
  final double systolic;
  final double diastolic;
  final String? note;

  const BpDataPoint({
    required this.dateLabel,
    required this.systolic,
    required this.diastolic,
    this.note,
  });
}

class LongitudinalChartWidget extends StatelessWidget {
  final List<BpDataPoint> points;
  final double height;
  final String title;

  const LongitudinalChartWidget({
    super.key,
    required this.points,
    this.height = 200.0,
    this.title = "Longitudinal Blood Pressure Trajectory (mmHg)",
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: AppTypography.heading3),
            Row(
              children: [
                _buildLegendItem("Systolic", AppColors.telemetrySystolic),
                const SizedBox(width: 14),
                _buildLegendItem("Diastolic", AppColors.telemetryDiastolic),
                const SizedBox(width: 14),
                _buildLegendItem("Normal Target (120/80)", AppColors.severityStable.withOpacity(0.5)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: height,
          child: CustomPaint(
            size: Size.infinite,
            painter: _LongitudinalChartPainter(points: points),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTypography.bodySm.copyWith(fontSize: 11)),
      ],
    );
  }
}

class _LongitudinalChartPainter extends CustomPainter {
  final List<BpDataPoint> points;

  _LongitudinalChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftMargin = 38.0;
    const bottomMargin = 28.0;
    const topMargin = 12.0;
    const rightMargin = 16.0;

    final chartWidth = size.width - leftMargin - rightMargin;
    final chartHeight = size.height - topMargin - bottomMargin;

    const minBp = 40.0;
    const maxBp = 200.0;

    double yToPixel(double bp) {
      final ratio = (bp - minBp) / (maxBp - minBp);
      return topMargin + chartHeight * (1.0 - ratio);
    }

    double xToPixel(int index) {
      if (points.length <= 1) return leftMargin + chartWidth / 2;
      return leftMargin + (index / (points.length - 1)) * chartWidth;
    }

    // 1. Grid lines and Y-axis labels
    final gridPaint = Paint()
      ..color = AppColors.borderSubtle.withOpacity(0.6)
      ..strokeWidth = 0.8;

    final bpLevels = [60, 80, 100, 120, 140, 160, 180];
    for (final level in bpLevels) {
      final y = yToPixel(level.toDouble());
      canvas.drawLine(Offset(leftMargin, y), Offset(size.width - rightMargin, y), gridPaint);

      final textSpan = TextSpan(
        text: "$level",
        style: const TextStyle(color: AppColors.textTertiary, fontSize: 9.5),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(leftMargin - textPainter.width - 6, y - textPainter.height / 2));
    }

    // 2. Normal Reference Target Band (80 to 120 mmHg)
    final normalBandRect = Rect.fromLTRB(
      leftMargin,
      yToPixel(120),
      size.width - rightMargin,
      yToPixel(80),
    );
    final normalBandPaint = Paint()
      ..color = AppColors.severityStable.withOpacity(0.06)
      ..style = PaintingStyle.fill;
    canvas.drawRect(normalBandRect, normalBandPaint);

    final targetLinePaint = Paint()
      ..color = AppColors.severityStable.withOpacity(0.3)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(leftMargin, yToPixel(120)), Offset(size.width - rightMargin, yToPixel(120)), targetLinePaint);
    canvas.drawLine(Offset(leftMargin, yToPixel(80)), Offset(size.width - rightMargin, yToPixel(80)), targetLinePaint);

    // 3. Draw Systolic Curve (Upper)
    final sysPath = Path();
    final diaPath = Path();

    for (int i = 0; i < points.length; i++) {
      final x = xToPixel(i);
      final sysY = yToPixel(points[i].systolic);
      final diaY = yToPixel(points[i].diastolic);

      if (i == 0) {
        sysPath.moveTo(x, sysY);
        diaPath.moveTo(x, diaY);
      } else {
        final prevX = xToPixel(i - 1);
        final prevSysY = yToPixel(points[i - 1].systolic);
        final prevDiaY = yToPixel(points[i - 1].diastolic);

        // Smooth cubic Bezier spline
        final cx1 = prevX + (x - prevX) / 2;
        final cx2 = cx1;
        sysPath.cubicTo(cx1, prevSysY, cx2, sysY, x, sysY);
        diaPath.cubicTo(cx1, prevDiaY, cx2, diaY, x, diaY);
      }
    }

    // Draw Systolic Path
    final sysPaint = Paint()
      ..color = AppColors.telemetrySystolic
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(sysPath, sysPaint);

    // Draw Diastolic Path
    final diaPaint = Paint()
      ..color = AppColors.telemetryDiastolic
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(diaPath, diaPaint);

    // 4. Draw Data Points and Dates
    for (int i = 0; i < points.length; i++) {
      final x = xToPixel(i);
      final sysY = yToPixel(points[i].systolic);
      final diaY = yToPixel(points[i].diastolic);

      // Systolic Dot
      canvas.drawCircle(Offset(x, sysY), 4.5, Paint()..color = AppColors.telemetrySystolic);
      canvas.drawCircle(Offset(x, sysY), 2.2, Paint()..color = AppColors.bgSurfacePrimary);

      // Diastolic Dot
      canvas.drawCircle(Offset(x, diaY), 4.5, Paint()..color = AppColors.telemetryDiastolic);
      canvas.drawCircle(Offset(x, diaY), 2.2, Paint()..color = AppColors.bgSurfacePrimary);

      // Vertical connecting error bar
      final barPaint = Paint()
        ..color = AppColors.borderSubtle
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(x, sysY + 5), Offset(x, diaY - 5), barPaint);

      // Date Label
      final dateSpan = TextSpan(
        text: points[i].dateLabel,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 9.5),
      );
      final datePainter = TextPainter(
        text: dateSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      datePainter.paint(
        canvas,
        Offset(x - datePainter.width / 2, size.height - bottomMargin + 8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LongitudinalChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
