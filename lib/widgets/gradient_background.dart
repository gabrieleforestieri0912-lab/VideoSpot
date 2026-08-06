import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';

/// Full-screen black-to-purple gradient backdrop. Place at the root of
/// every screen to keep the visual identity consistent.
class GradientBackground extends StatelessWidget {
  const GradientBackground({
    super.key,
    required this.child,
    this.gradient = AppGradients.background,
  });

  final Widget child;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        color: AppColors.pureBlack,
      ),
      child: child,
    );
  }
}

/// Adds a soft "violet glow" orb to the upper-right corner — very subtle.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const _RadialGlow(),
        child,
      ],
    );
  }
}

class _RadialGlow extends StatelessWidget {
  const _RadialGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _GlowPainter(),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.85, -0.95),
        radius: 1.4,
        colors: [
          AppColors.purple500,
          AppColors.purple700,
          AppColors.pureBlack,
        ],
        stops: [0.0, 0.35, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
