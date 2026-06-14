import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme.dart';

class VoiceWaveformWidget extends StatefulWidget {
  final bool isSpeaking;
  const VoiceWaveformWidget({super.key, this.isSpeaking = false});

  @override
  State<VoiceWaveformWidget> createState() => _VoiceWaveformWidgetState();
}

class _VoiceWaveformWidgetState extends State<VoiceWaveformWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (widget.isSpeaking) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(VoiceWaveformWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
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
          size: const Size(double.infinity, 80),
          painter: WaveformPainter(
            animationValue: _controller.value,
            isSpeaking: widget.isSpeaking,
          ),
        );
      },
    );
  }
}

class WaveformPainter extends CustomPainter {
  final double animationValue;
  final bool isSpeaking;

  WaveformPainter({required this.animationValue, required this.isSpeaking});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.turquoise
      ..style = PaintingStyle.fill;

    final glowPaint = Paint()
      ..color = AppColors.turquoise.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final int barCount = 35;
    final double spacing = 6.0;
    final double totalSpacing = spacing * (barCount - 1);
    final double barWidth = (size.width - totalSpacing) / barCount;
    final double midY = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      double factor = 0.05;
      if (isSpeaking) {
        // Generate a dynamic wave shape based on index and time
        final double waveIndex = (i / barCount) * pi * 4;
        final double waveTime = animationValue * pi * 2;
        factor = 0.2 + (sin(waveIndex - waveTime).abs() * 0.6) + (cos(waveIndex * 2 + waveTime).abs() * 0.2);
        
        // Attenuate at the edges for a natural sound wave envelope
        final double distToCenter = (i - (barCount / 2)).abs() / (barCount / 2);
        factor *= (1 - distToCenter * distToCenter);
      } else {
        // Tiny idle noise
        factor = 0.05 + sin(i * 0.5).abs() * 0.05;
      }

      final double barHeight = size.height * factor;
      final double x = i * (barWidth + spacing);
      final double y = midY - (barHeight / 2);

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        Radius.circular(barWidth / 2),
      );

      // Draw subtle glow if speaking
      if (isSpeaking) {
        canvas.drawRRect(rect.inflate(4), glowPaint);
      }
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue || oldDelegate.isSpeaking != isSpeaking;
  }
}
