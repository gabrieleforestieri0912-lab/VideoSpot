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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String? _validatePassword(String? v) {
    if ((v ?? '').isEmpty) return 'Required';
    if ((v ?? '').length < 8) return 'Use at least 8 characters';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(currentUserProvider.notifier).register(
            name: _nameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text,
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
    if (s.contains('already registered') || s.contains('already been')) {
      return 'That email is already in use.';
    }
    if (s.contains('password')) return 'That password is too weak.';
    if (s.contains('network')) return 'Network problem.';
    return 'Sign-up failed. Try again.';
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.auto_awesome,
                          color: AppColors.purple200,
                          size: 56,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Create account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Save unlimited YouTube audio and listen anywhere.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.lavenderWhite,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 40),
                      NeonTextField(
                        label: 'Name',
                        controller: _nameCtrl,
                        prefixIcon: Icons.person_outline,
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      NeonTextField(
                        label: 'Email',
                        controller: _emailCtrl,
                        prefixIcon: Icons.alternate_email,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.isEmpty) return 'Required';
                          if (!s.contains('@')) return 'Invalid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      NeonTextField(
                        label: 'Password',
                        controller: _passCtrl,
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        validator: _validatePassword,
                        onSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        MessageBanner(message: _error!),
                      ],
                      const SizedBox(height: 28),
                      GradientButton(
                        label: _loading ? 'Creating…' : 'Sign up',
                        onPressed: _loading ? null : _submit,
                        loading: _loading,
                        icon: Icons.bolt_outlined,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Already have an account?',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          GestureDetector(
                            onTap: () => context.go('/login'),
                            child: const Text(
                              ' Sign in',
                              style: TextStyle(
                                color: AppColors.purple200,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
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


