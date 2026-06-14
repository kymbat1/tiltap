import 'dart:math';
import 'package:flutter/material.dart';

enum MascotState { idle, happy, sad, thinking, cheering }

class MascotWidget extends StatefulWidget {
  final MascotState state;
  final String? speechBubbleText;
  final double width;
  final double height;

  const MascotWidget({
    super.key,
    this.state = MascotState.idle,
    this.speechBubbleText,
    this.width = 140.0,
    this.height = 140.0,
  });

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget> with TickerProviderStateMixin {
  late AnimationController _breathingController;
  late AnimationController _blinkController;
  late AnimationController _bounceController;

  @override
  void initState() {
    super.initState();
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    // Periodically blink eyes
    _startBlinkTimer();
  }

  void _startBlinkTimer() async {
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 2000 + Random().nextInt(3000)));
      if (mounted && widget.state != MascotState.sad) {
        await _blinkController.forward();
        await _blinkController.reverse();
      }
    }
  }

  @override
  void didUpdateWidget(MascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == MascotState.cheering || widget.state == MascotState.happy) {
      _bounceController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _breathingController.dispose();
    _blinkController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String assetPath;
    switch (widget.state) {
      case MascotState.cheering:
      case MascotState.happy:
        assetPath = 'assets/mascot_waving.png';
        break;
      case MascotState.thinking:
        assetPath = 'assets/mascot_pointing.png';
        break;
      case MascotState.sad:
      case MascotState.idle:
        assetPath = 'assets/logo_mascot_tilio.png';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.speechBubbleText != null) ...[
          _buildSpeechBubble(widget.speechBubbleText!),
          const SizedBox(height: 12),
        ],
        AnimatedBuilder(
          animation: Listenable.merge([_breathingController, _blinkController, _bounceController]),
          builder: (context, child) {
            double bounce = 0.0;
            if (widget.state == MascotState.cheering) {
              bounce = sin(_bounceController.value * pi) * 20;
            } else if (widget.state == MascotState.happy) {
              bounce = sin(_bounceController.value * pi * 2) * 8;
            }

            double scaleY = 1.0 + (_breathingController.value * 0.03);
            double scaleX = 1.0 - (_breathingController.value * 0.015);

            return Transform.translate(
              offset: Offset(0, -bounce),
              child: Transform.scale(
                scaleX: scaleX,
                scaleY: scaleY,
                alignment: Alignment.bottomCenter,
                child: Image.asset(
                  assetPath,
                  width: widget.width,
                  height: widget.height,
                  fit: BoxFit.contain,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSpeechBubble(String text) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFFE5E5E5),
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFF4B4B4B),
              fontFamily: 'Nunito',
            ),
            textAlign: TextAlign.center,
          ),
        ),
        // Speech bubble triangle tail
        Positioned(
          bottom: 1,
          child: RotationTransition(
            turns: const AlwaysStoppedAnimation(45 / 360),
            child: Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE5E5E5), width: 2.5),
                  right: BorderSide(color: Color(0xFFE5E5E5), width: 2.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class MascotPainter extends CustomPainter {
  final MascotState state;
  final double blinkProgress;
  final double breathingProgress;

  MascotPainter({
    required this.state,
    required this.blinkProgress,
    required this.breathingProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Palette
    const Color foxOrange = Color(0xFFE65F00);
    const Color foxCream = Color(0xFFFFFDF5);
    const Color foxDark = Color(0xFF24180F);
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.06);

    // 1. Draw Breathing Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, size.height - 10),
        width: 80 + (breathingProgress * 6),
        height: 12,
      ),
      shadowPaint,
    );

    // 2. Draw Bushy Tail
    final tailPath = Path()
      ..moveTo(centerX + 25, centerY + 30)
      ..quadraticBezierTo(centerX + 65, centerY + 5, centerX + 55, centerY - 25)
      ..quadraticBezierTo(centerX + 35, centerY - 35, centerX + 15, centerY + 10)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = foxOrange);

    // Tail Fluffy Tip (Cream)
    final tailTipPath = Path()
      ..moveTo(centerX + 55, centerY - 25)
      ..quadraticBezierTo(centerX + 45, centerY - 30, centerX + 40, centerY - 20)
      ..quadraticBezierTo(centerX + 50, centerY - 10, centerX + 55, centerY - 25)
      ..close();
    canvas.drawPath(tailTipPath, Paint()..color = foxCream);

    // 3. Draw Large Fox Ears
    // Outer ears (Orange)
    final leftEar = Path()
      ..moveTo(centerX - 42, centerY - 15)
      ..lineTo(centerX - 46, centerY - 62)
      ..lineTo(centerX - 18, centerY - 32)
      ..close();
    canvas.drawPath(leftEar, Paint()..color = foxOrange);

    final rightEar = Path()
      ..moveTo(centerX + 42, centerY - 15)
      ..lineTo(centerX + 46, centerY - 62)
      ..lineTo(centerX + 18, centerY - 32)
      ..close();
    canvas.drawPath(rightEar, Paint()..color = foxOrange);

    // Dark/black ear tips
    final leftEarTip = Path()
      ..moveTo(centerX - 44, centerY - 52)
      ..lineTo(centerX - 46, centerY - 62)
      ..lineTo(centerX - 38, centerY - 54)
      ..close();
    canvas.drawPath(leftEarTip, Paint()..color = foxDark);

    final rightEarTip = Path()
      ..moveTo(centerX + 44, centerY - 52)
      ..lineTo(centerX + 46, centerY - 62)
      ..lineTo(centerX + 38, centerY - 54)
      ..close();
    canvas.drawPath(rightEarTip, Paint()..color = foxDark);

    // Inner ears (Cream)
    final leftInnerEar = Path()
      ..moveTo(centerX - 36, centerY - 18)
      ..lineTo(centerX - 40, centerY - 48)
      ..lineTo(centerX - 24, centerY - 30)
      ..close();
    canvas.drawPath(leftInnerEar, Paint()..color = foxCream);

    final rightInnerEar = Path()
      ..moveTo(centerX + 36, centerY - 18)
      ..lineTo(centerX + 40, centerY - 48)
      ..lineTo(centerX + 24, centerY - 30)
      ..close();
    canvas.drawPath(rightInnerEar, Paint()..color = foxCream);

    // 4. Draw Orange Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(centerX, centerY + 20), width: 84, height: 75),
        const Radius.circular(32),
      ),
      Paint()..color = foxOrange,
    );

    // Fluffy Cream Chest/Belly
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(centerX, centerY + 26), width: 52, height: 48),
        const Radius.circular(22),
      ),
      Paint()..color = foxCream,
    );

    // 5. Draw Head
    canvas.drawOval(
      Rect.fromCenter(center: Offset(centerX, centerY - 10), width: 96, height: 74),
      Paint()..color = foxOrange,
    );

    // 6. Draw Cream Cheek Fluff / Face Mask (Duolingo Fox Snout signature)
    final faceMaskLeft = Path()
      ..moveTo(centerX - 46, centerY - 4)
      ..quadraticBezierTo(centerX - 28, centerY + 18, centerX, centerY + 18)
      ..quadraticBezierTo(centerX - 16, centerY - 6, centerX - 46, centerY - 4)
      ..close();
    canvas.drawPath(faceMaskLeft, Paint()..color = foxCream);

    final faceMaskRight = Path()
      ..moveTo(centerX + 46, centerY - 4)
      ..quadraticBezierTo(centerX + 28, centerY + 18, centerX, centerY + 18)
      ..quadraticBezierTo(centerX + 16, centerY - 6, centerX + 46, centerY - 4)
      ..close();
    canvas.drawPath(faceMaskRight, Paint()..color = foxCream);

    // 7. Draw Sparkly Eyes
    final leftEyeCenter = Offset(centerX - 16, centerY - 5);
    final rightEyeCenter = Offset(centerX + 16, centerY - 5);

    final eyePaint = Paint()..color = foxDark;
    final blinkPaint = Paint()
      ..color = foxDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    if (state == MascotState.happy || state == MascotState.cheering) {
      // Squinty happy eyes ^ ^
      final eyePathLeft = Path()
        ..moveTo(centerX - 23, centerY - 2)
        ..quadraticBezierTo(centerX - 16, centerY - 10, centerX - 9, centerY - 2);
      final eyePathRight = Path()
        ..moveTo(centerX + 9, centerY - 2)
        ..quadraticBezierTo(centerX + 16, centerY - 10, centerX + 23, centerY - 2);

      canvas.drawPath(eyePathLeft, blinkPaint);
      canvas.drawPath(eyePathRight, blinkPaint);
    } else if (state == MascotState.sad) {
      // Droopy sad eyes
      final eyePathLeft = Path()
        ..moveTo(centerX - 23, centerY - 6)
        ..quadraticBezierTo(centerX - 16, centerY - 1, centerX - 9, centerY - 6);
      final eyePathRight = Path()
        ..moveTo(centerX + 9, centerY - 6)
        ..quadraticBezierTo(centerX + 16, centerY - 1, centerX + 23, centerY - 6);

      canvas.drawPath(eyePathLeft, blinkPaint);
      canvas.drawPath(eyePathRight, blinkPaint);
    } else {
      if (blinkProgress > 0.5) {
        // Draw closed eyes as line arcs
        canvas.drawArc(
          Rect.fromCenter(center: leftEyeCenter, width: 14, height: 10),
          0,
          pi,
          false,
          blinkPaint,
        );
        canvas.drawArc(
          Rect.fromCenter(center: rightEyeCenter, width: 14, height: 10),
          0,
          pi,
          false,
          blinkPaint,
        );
      } else {
        // Open eyes with sparkly highlights
        canvas.drawCircle(leftEyeCenter, 7.5, eyePaint);
        canvas.drawCircle(rightEyeCenter, 7.5, eyePaint);

        // Sparkly white highlights
        canvas.drawCircle(Offset(leftEyeCenter.dx - 2.5, leftEyeCenter.dy - 2.5), 2.2, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(rightEyeCenter.dx - 2.5, rightEyeCenter.dy - 2.5), 2.2, Paint()..color = Colors.white);
      }
    }

    // 8. Draw Soft Pink Blush
    final blushPaint = Paint()..color = const Color(0xFFFF8595).withOpacity(0.25);
    canvas.drawCircle(Offset(centerX - 28, centerY + 8), 5.5, blushPaint);
    canvas.drawCircle(Offset(centerX + 28, centerY + 8), 5.5, blushPaint);

    // 9. Draw Snout Nose
    canvas.drawOval(
      Rect.fromCenter(center: Offset(centerX, centerY + 6), width: 9, height: 6),
      Paint()..color = foxDark,
    );

    // Cute smiling mouth arcs
    final mouthPaint = Paint()
      ..color = foxDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path()
      ..moveTo(centerX - 4, centerY + 10)
      ..quadraticBezierTo(centerX - 2, centerY + 13, centerX, centerY + 10)
      ..quadraticBezierTo(centerX + 2, centerY + 13, centerX + 4, centerY + 10);
    canvas.drawPath(mouthPath, mouthPaint);

    // 10. Draw Arms / Paws
    if (state == MascotState.cheering) {
      // Raised arms celebrating
      final leftArm = Path()
        ..moveTo(centerX - 38, centerY + 15)
        ..quadraticBezierTo(centerX - 56, centerY - 8, centerX - 48, centerY - 20)
        ..quadraticBezierTo(centerX - 34, centerY - 5, centerX - 38, centerY + 15);
      canvas.drawPath(leftArm, Paint()..color = foxOrange);

      final leftPaw = Path()
        ..moveTo(centerX - 51, centerY - 15)
        ..lineTo(centerX - 48, centerY - 20)
        ..lineTo(centerX - 42, centerY - 12)
        ..close();
      canvas.drawPath(leftPaw, Paint()..color = foxDark);

      final rightArm = Path()
        ..moveTo(centerX + 38, centerY + 15)
        ..quadraticBezierTo(centerX + 56, centerY - 8, centerX + 48, centerY - 20)
        ..quadraticBezierTo(centerX + 34, centerY - 5, centerX + 38, centerY + 15);
      canvas.drawPath(rightArm, Paint()..color = foxOrange);

      final rightPaw = Path()
        ..moveTo(centerX + 51, centerY - 15)
        ..lineTo(centerX + 48, centerY - 20)
        ..lineTo(centerX + 42, centerY - 12)
        ..close();
      canvas.drawPath(rightPaw, Paint()..color = foxDark);
    } else {
      // Resting cute paws on chest fluff
      canvas.drawOval(
        Rect.fromCenter(center: Offset(centerX - 16, centerY + 24), width: 14, height: 10),
        Paint()..color = foxDark,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(centerX + 16, centerY + 24), width: 14, height: 10),
        Paint()..color = foxDark,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MascotPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.blinkProgress != blinkProgress ||
        oldDelegate.breathingProgress != breathingProgress;
  }
}
