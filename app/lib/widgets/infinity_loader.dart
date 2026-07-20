import 'package:flutter/material.dart';
import 'dart:math' as math;

class InfinityLoader extends StatefulWidget {
  final Color color;
  final double size;

  const InfinityLoader({
    super.key,
    this.color = Colors.blue,
    this.size = 24.0,
  });

  @override
  State<InfinityLoader> createState() => _InfinityLoaderState();
}

class _InfinityLoaderState extends State<InfinityLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size / 2.5),
          painter: _InfinityPainter(
            progress: _controller.value,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class _InfinityPainter extends CustomPainter {
  final double progress;
  final Color color;

  _InfinityPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.15)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final a = size.width / 2 - 2;

    // Draw full background curve
    for (double t = 0; t <= 2 * math.pi; t += 0.05) {
      final x = (a * math.sqrt(2) * math.cos(t)) / (math.sin(t) * math.sin(t) + 1);
      final y = (a * math.sqrt(2) * math.cos(t) * math.sin(t)) / (math.sin(t) * math.sin(t) + 1);
      
      if (t == 0) {
        path.moveTo(centerX + x, centerY + y);
      } else {
        path.lineTo(centerX + x, centerY + y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    // Draw tracing glowing segment
    final activePath = Path();
    final startT = progress * 2 * math.pi;
    final endT = startT + math.pi / 1.5; 

    for (double t = startT; t <= endT; t += 0.05) {
      final x = (a * math.sqrt(2) * math.cos(t)) / (math.sin(t) * math.sin(t) + 1);
      final y = (a * math.sqrt(2) * math.cos(t) * math.sin(t)) / (math.sin(t) * math.sin(t) + 1);
      
      if (t == startT) {
        activePath.moveTo(centerX + x, centerY + y);
      } else {
        activePath.lineTo(centerX + x, centerY + y);
      }
    }
    canvas.drawPath(activePath, activePaint);
  }

  @override
  bool shouldRepaint(covariant _InfinityPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
