import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../design_system/app_colors.dart';

enum EcgRhythmType {
  normalSinus,
  atrialFibrillation,
  ventricularTachycardia,
  bradycardia,
  prematureVentricularContraction,
}

class EcgWaveformWidget extends StatefulWidget {
  final EcgRhythmType rhythm;
  final double height;
  final Color? color;
  final bool showGrid;

  const EcgWaveformWidget({
    super.key,
    this.rhythm = EcgRhythmType.normalSinus,
    this.height = 70.0,
    this.color,
    this.showGrid = true,
  });

  @override
  State<EcgWaveformWidget> createState() => _EcgWaveformWidgetState();
}

class _EcgWaveformWidgetState extends State<EcgWaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            size: Size.infinite,
            painter: _EcgWaveformPainter(
              phase: _controller.value,
              rhythm: widget.rhythm,
              lineColor: widget.color ?? AppColors.telemetryEcg,
              showGrid: widget.showGrid,
            ),
          );
        },
      ),
    );
  }
}

class _EcgWaveformPainter extends CustomPainter {
  final double phase;
  final EcgRhythmType rhythm;
  final Color lineColor;
  final bool showGrid;

  _EcgWaveformPainter({
    required this.phase,
    required this.rhythm,
    required this.lineColor,
    required this.showGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // 1. Draw Medical Grid Background
    if (showGrid) {
      _drawEcgGrid(canvas, size);
    }

    // 2. Compute Waveform Path
    final path = Path();
    final glowPath = Path();
    final midY = size.height * 0.52;
    final totalPoints = (size.width).toInt();

    final scanHeadX = (phase * size.width) % size.width;

    bool first = true;
    for (int i = 0; i < totalPoints; i++) {
      final x = i.toDouble();
      
      // Blank out small erase bar right in front of scan head
      final distFromScanHead = (x - scanHeadX).abs();
      if (distFromScanHead < 8 && scanHeadX > 10 && scanHeadX < size.width - 10) {
        continue;
      }

      final normalizedX = (x / size.width + phase) % 1.0;
      final yOffset = _getEcgOffset(normalizedX, rhythm) * (size.height * 0.42);
      final y = midY - yOffset;

      if (first) {
        path.moveTo(x, y);
        glowPath.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
        glowPath.lineTo(x, y);
      }
    }

    // Glow effect
    final glowPaint = Paint()
      ..color = lineColor.withOpacity(0.25)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(glowPath, glowPaint);

    // Sharp foreground waveform line
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Glowing scan head dot
    final scanHeadY = midY - _getEcgOffset((scanHeadX / size.width + phase) % 1.0, rhythm) * (size.height * 0.42);
    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(scanHeadX, scanHeadY), 2.5, dotPaint);

    final dotGlow = Paint()
      ..color = lineColor.withOpacity(0.7)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(scanHeadX, scanHeadY), 5.0, dotGlow);
  }

  void _drawEcgGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.borderSubtle.withOpacity(0.4)
      ..strokeWidth = 0.5;

    const spacing = 12.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  double _getEcgOffset(double t, EcgRhythmType rhythm) {
    // Standard normalized beat cycle between 0.0 and 1.0
    // Adjust frequency depending on rhythm
    double freq = 2.0;
    if (rhythm == EcgRhythmType.bradycardia) freq = 1.2;
    if (rhythm == EcgRhythmType.ventricularTachycardia) freq = 3.8;

    final cycle = (t * freq) % 1.0;

    switch (rhythm) {
      case EcgRhythmType.normalSinus:
      case EcgRhythmType.bradycardia:
        return _standardPqrst(cycle);

      case EcgRhythmType.atrialFibrillation:
        // Irregular baseline flutter + erratic R waves, no P wave
        final flutter = 0.08 * math.sin(cycle * 40 * math.pi) +
            0.04 * math.sin(cycle * 65 * math.pi);
        if (cycle > 0.45 && cycle < 0.55) {
          final qrs = (cycle - 0.5) * 20; // -1 to 1
          return 1.1 * math.exp(-qrs * qrs * 12) + flutter;
        }
        return flutter;

      case EcgRhythmType.ventricularTachycardia:
        // Wide, bizarre monomorphic QRS complexes at rapid rate
        final wave = math.sin(cycle * 2 * math.pi);
        return 0.85 * wave + 0.15 * math.sin(cycle * 4 * math.pi);

      case EcgRhythmType.prematureVentricularContraction:
        if (cycle < 0.5) {
          return _standardPqrst(cycle * 2);
        } else {
          // Aberrant wide PVC spike
          final pvcCycle = (cycle - 0.5) * 2;
          final diff = (pvcCycle - 0.4) * 8;
          return -0.9 * math.exp(-diff * diff);
        }
    }
  }

  double _standardPqrst(double c) {
    // P wave (0.1 - 0.2)
    if (c >= 0.10 && c <= 0.22) {
      final p = (c - 0.16) / 0.06;
      return 0.16 * math.exp(-p * p * 3);
    }
    // Q wave (0.28 - 0.32)
    if (c > 0.28 && c < 0.32) {
      return -0.18;
    }
    // R wave peak (0.32 - 0.40)
    if (c >= 0.32 && c <= 0.40) {
      final r = (c - 0.36) / 0.04;
      return 1.15 * (1.0 - r.abs() * 1.5);
    }
    // S wave (0.40 - 0.46)
    if (c > 0.40 && c <= 0.46) {
      return -0.32 * (1.0 - ((c - 0.43) / 0.03).abs());
    }
    // T wave (0.55 - 0.72)
    if (c >= 0.55 && c <= 0.75) {
      final tw = (c - 0.65) / 0.10;
      return 0.30 * math.exp(-tw * tw * 2.5);
    }
    // Baseline noise
    return 0.02 * math.sin(c * 20 * math.pi);
  }

  @override
  bool shouldRepaint(covariant _EcgWaveformPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.rhythm != rhythm ||
        oldDelegate.lineColor != lineColor;
  }
}
