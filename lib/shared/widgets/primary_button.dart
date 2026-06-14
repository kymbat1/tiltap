import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isOutline;
  final Color? color;
  final Color? textColor;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isOutline = false,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = color ?? AppColors.turquoise;
    final txtColor = textColor ?? (isOutline ? bgColor : Colors.white);

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: isOutline ? [] : [
          BoxShadow(
            color: bgColor.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isOutline ? Colors.transparent : bgColor,
          foregroundColor: txtColor,
          elevation: 0,
          shadowColor: Colors.transparent,
          side: isOutline ? BorderSide(color: bgColor, width: 2) : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: txtColor,
          ),
        ),
      ),
    ).animate(target: 1).scaleXY(begin: 0.95, end: 1.0, duration: 200.ms, curve: Curves.easeOut);
  }
}
