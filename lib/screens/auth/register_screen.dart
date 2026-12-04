import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_gradients.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/gradient_button.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  bool _loading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        gradient: AppGradients.authGlow,
        child: AmbientGlow(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 40),
                      const _Logo(),
                      const SizedBox(height: 18),
                      const Text(
                        'VideoSpot',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Listen to YouTube in the background.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.lavenderWhite,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 40),
                      // Google Sign-In as the registration method
                      _loading
                          ? const CircularProgressIndicator()
                          : _buildGoogleButton(),
                      const SizedBox(height: 24),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBanner(message: _error!),
                      ],
                      const SizedBox(height: 18),
                      _LinkRow(
                        text: "Already have an account?",
                        action: 'Sign in',
                        onTap: () => context.go('/login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton() {
    return GradientButton(
      label: 'Continue with Google',
      onPressed: _submitGoogle,
      loading: _loading,
    );
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Launches Google in the browser; on success the deep link returns a
      // session, the profile row is created on the fly, and the router
      // navigates to the library.
      await ref.read(currentUserProvider.notifier).signInWithGoogle();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error =
          'Impossible to open Google sign-in. Check that the Google provider '
          'is enabled in the Supabase dashboard (Authentication → Identity '
          'Providers).');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        gradient: AppGradients.premium,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.purple500.withValues(alpha: 0.5),
            blurRadius: 36,
            spreadRadius: -8,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.play_arrow_rounded,
          color: AppColors.pureBlack, size: 48),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: Colors.red, width: 3)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.red, fontSize: 12),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.text,
    required this.action,
    required this.onTap,
  });
  final String text;
  final String action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            ' $action',
            style: const TextStyle(
              color: AppColors.purple200,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}