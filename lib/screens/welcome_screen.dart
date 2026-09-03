import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../widgets/gradient_background.dart';
import '../widgets/gradient_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        gradient: AppGradients.authGlow,
        child: AmbientGlow(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const _Logo(),
                  const SizedBox(height: 28),
                  const Text(
                    'VideoSpot',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Ascolta i tuoi video YouTube in background,\ncon controlli sulla lockscreen.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.lavenderWhite.withValues(alpha: 0.85),
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const Spacer(flex: 4),
                  GradientButton(
                    label: 'Accedi',
                    icon: Icons.login_rounded,
                    onPressed: () => context.go('/login'),
                  ),
                  const SizedBox(height: 14),
                  GhostButton(
                    label: 'Crea un account',
                    icon: Icons.person_add_alt_1,
                    onPressed: () => context.go('/register'),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: AppGradients.premium,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.purple500.withValues(alpha: 0.5),
            blurRadius: 40,
            spreadRadius: -8,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.play_arrow_rounded,
        color: AppColors.pureBlack,
        size: 54,
      ),
    );
  }
}
