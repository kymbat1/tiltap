import 'package:flutter/material.dart';

class DuolingoButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isOutline;
  final Color? color;
  final Color? textColor;

  const DuolingoButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isOutline = false,
    this.color,
    this.textColor,
  });

  @override
  State<DuolingoButton> createState() => _DuolingoButtonState();
}

class _DuolingoButtonState extends State<DuolingoButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    const double buttonHeight = 52.0;
    const double depth = 4.0;

    final Color greenColor = widget.color ?? const Color(0xFF5AA703);
    final Color greenShadow = widget.color == null 
        ? const Color(0xFF488502) 
        : widget.color!.withAlpha((widget.color!.alpha - 50).clamp(0, 255)); // darker shade fallback

    final Color mainColor = widget.isOutline ? Colors.white : greenColor;
    final Color shadowColor = widget.isOutline ? const Color(0xFFE5E5E5) : greenShadow;
    final Color textColor = widget.textColor ?? (widget.isOutline ? greenColor : Colors.white);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: SizedBox(
        height: buttonHeight + depth,
        child: Stack(
          children: [
            // Bottom shadow layer
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: buttonHeight,
              child: Container(
                decoration: BoxDecoration(
                  color: shadowColor,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            // Front face layer
            AnimatedPositioned(
              duration: const Duration(milliseconds: 60),
              top: _isPressed ? depth : 0,
              left: 0,
              right: 0,
              height: buttonHeight,
              child: Container(
                decoration: BoxDecoration(
                  color: mainColor,
                  borderRadius: BorderRadius.circular(16),
                  border: widget.isOutline
                      ? Border.all(color: const Color(0xFFE5E5E5), width: 2)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.text,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
