import 'package:flutter/material.dart';

class LessonCard extends StatelessWidget {
  final String title;
  final IconData iconData;
  final Color gradientStart;
  final Color gradientEnd;
  final bool locked;
  final VoidCallback? onTap;

  const LessonCard({
    super.key,
    required this.title,
    required this.iconData,
    required this.gradientStart,
    required this.gradientEnd,
    this.locked = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardContent = InkWell(
      onTap: locked ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: locked ? [Colors.grey.shade400, Colors.grey.shade300] : [gradientStart, gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradientStart.withOpacity(0.3),
              offset: const Offset(0, 6),
              blurRadius: 12,
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(iconData, size: 48, color: Colors.white),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            if (locked)
              const Icon(Icons.lock, color: Colors.white70, size: 24)
            else
              const Icon(Icons.check_circle, color: Colors.white70, size: 24),
          ],
        ),
      ),
    );

    // subtle scale animation on appearance
    return AnimatedScale(
      scale: 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      child: cardContent,
    );
  }
}
