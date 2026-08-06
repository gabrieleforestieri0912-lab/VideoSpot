import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_gradients.dart';
import '../../widgets/banner.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/neon_text_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(currentUserProvider.notifier).signIn(
            _emailCtrl.text.trim(),
            _passCtrl.text,
          );
      if (mounted) context.go('/gallery');
    } catch (e) {
      setState(() => _error = _humanError(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _humanError(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('invalid login') || s.contains('invalid credentials')) {
      return 'Incorrect email or password.';
    }
    if (s.contains('email not confirmed')) {
      return 'Confirm your email first (check your inbox).';
    }
    if (s.contains('network') || s.contains('socket')) {
      return 'Network problem. Check your connection and try again.';
    }
    return 'Something went wrong. Try again.';
  }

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
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 40),
                      const _Logo(),
                      const SizedBox(height: 18),
                      const Text(
                        'Youtify',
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
                      NeonTextField(
                        label: 'Email',
                        controller: _emailCtrl,
                        prefixIcon: Icons.alternate_email,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.isEmpty) return 'Required';
                          if (!s.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      NeonTextField(
                        label: 'Password',
                        controller: _passCtrl,
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        validator: (v) =>
                            (v ?? '').isEmpty ? 'Required' : null,
                        onSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        MessageBanner(message: _error!),
                      ],
                      const SizedBox(height: 28),
                      GradientButton(
                        label: _loading ? 'Signing in…' : 'Sign in',
                        onPressed: _loading ? null : _submit,
                        loading: _loading,
                        icon: Icons.login,
                      ),
                      const SizedBox(height: 18),
                      _LinkRow(
                        text: "Don't have an account?",
                        action: 'Create one',
                        onTap: () => context.go('/register'),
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
