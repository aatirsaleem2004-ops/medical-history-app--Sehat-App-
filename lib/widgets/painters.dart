import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// ECG-style heartbeat line for the Heart Rate card.
/// Blood red by default: heart rate is blood-related identity.
class EcgSparkline extends StatelessWidget {
  final Color color;

  const EcgSparkline({super.key, this.color = AppColors.blood});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      width: double.infinity,
      child: CustomPaint(painter: _EcgPainter(color)),
    );
  }
}

class _EcgPainter extends CustomPainter {
  final Color color;
  _EcgPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // A stylized PQRST complex repeating twice.
    final w = size.width;
    final h = size.height;
    final mid = h * 0.62;
    final path = Path()..moveTo(0, mid);

    void beat(double x0) {
      final s = w / 2;
      path
        ..lineTo(x0 + s * 0.08, mid)
        ..lineTo(x0 + s * 0.16, mid - h * 0.18) // P
        ..lineTo(x0 + s * 0.24, mid)
        ..lineTo(x0 + s * 0.34, mid + h * 0.10) // Q
        ..lineTo(x0 + s * 0.42, mid - h * 0.55) // R
        ..lineTo(x0 + s * 0.50, mid + h * 0.22) // S
        ..lineTo(x0 + s * 0.58, mid)
        ..lineTo(x0 + s * 0.70, mid - h * 0.25) // T
        ..lineTo(x0 + s * 0.80, mid)
        ..lineTo(x0 + s * 0.92, mid);
    }

    beat(0);
    beat(w / 2);
    path.lineTo(w, mid);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Thin rounded progress bar (e.g. blood pressure range indicator).
class MeterBar extends StatelessWidget {
  final double value; // 0..1
  final Color fill;
  final Color track;
  final double height;

  const MeterBar({
    super.key,
    required this.value,
    this.fill = AppColors.primary,
    this.track = AppColors.softBlue,
    this.height = 7,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: track,
        valueColor: AlwaysStoppedAnimation<Color>(fill),
      ),
    );
  }
}

/// Circular progress ring with a centered label (medication adherence).
class ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Widget child;

  const ProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 92,
    this.stroke = 9,
    this.color = AppColors.primary,
    this.track = AppColors.softBlue,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(value, color, track, stroke),
          ),
          child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  final double stroke;

  _RingPainter(this.value, this.color, this.track, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final trackPaint = Paint()
      ..color = track
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = value.clamp(0.0, 1.0) * 2 * math.pi;
    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value;
}

/// Stylized chest X-ray placeholder thumbnail, shown only when an imaging
/// report has no uploaded attachment yet.
class XrayThumbnail extends StatelessWidget {
  const XrayThumbnail({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFF3A4A3F), Color(0xFF647067)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: CustomPaint(painter: _XrayPainter()),
    );
  }
}

class _XrayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bone = Paint()
      ..color = const Color(0xFFDCE5DC).withValues(alpha: 0.85)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    // rib arcs
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.28 + i * 0.16);
      final r = size.width * (0.30 - i * 0.02);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, y - r * 0.4), radius: r),
        math.pi * 0.15,
        math.pi * 0.7,
        false,
        bone,
      );
    }
    // spine
    canvas.drawLine(
      Offset(cx, size.height * 0.12),
      Offset(cx, size.height * 0.92),
      bone..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
