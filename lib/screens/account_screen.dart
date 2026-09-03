import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../models/subscription_plan.dart';
import '../providers/auth_provider.dart';
import '../providers/subscription_provider.dart';
import '../providers/supabase_provider.dart';
import '../services/stripe_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../widgets/gradient_button.dart';
import '../widgets/mini_player.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your library stays safe — you can sign back in any time.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Sign out',
              style: TextStyle(color: AppColors.errorPink),
            ),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(currentUserProvider.notifier).signOut();
    }
  }

  Future<void> _openFeedback() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final messageController = TextEditingController();
    var sending = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.carbon,
          title: const Text(
            'Invia Feedback',
            style: TextStyle(color: AppColors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nome (opzionale)',
                    labelStyle:
                        const TextStyle(color: AppColors.lavenderWhite),
                    filled: true,
                    fillColor: AppColors.carbonLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: AppColors.white),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Email (opzionale)',
                    labelStyle:
                        const TextStyle(color: AppColors.lavenderWhite),
                    filled: true,
                    fillColor: AppColors.carbonLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: AppColors.white),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: messageController,
                  decoration: InputDecoration(
                    labelText: 'Messaggio',
                    labelStyle:
                        const TextStyle(color: AppColors.lavenderWhite),
                    filled: true,
                    fillColor: AppColors.carbonLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: AppColors.white),
                  maxLines: 4,
                  minLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(ctx),
              child: const Text(
                'Annulla',
                style: TextStyle(color: AppColors.lavenderWhite),
              ),
            ),
            GradientButton(
              label: sending ? 'Invio…' : 'Invia',
              loading: sending,
              onPressed: sending
                  ? null
                  : () async {
                      final message = messageController.text.trim();
                      if (message.isEmpty) return;
                      final email = emailController.text.trim();
                      if (email.isNotEmpty && !email.contains('@')) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Inserisci una email valida.'),
                            backgroundColor: AppColors.errorPink,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => sending = true);
                      try {
                        await ref
                            .read(supabaseServiceProvider)
                            .submitFeedback(
                              message: message,
                              name: nameController.text.trim(),
                              email: email,
                            );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Feedback inviato! Grazie.'),
                              backgroundColor: AppColors.purple400,
                            ),
                          );
                        }
                      } catch (_) {
                        // Keep the dialog open so the user can retry.
                        if (!ctx.mounted) return;
                        setDialogState(() => sending = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Errore invio. Riprova più tardi.',
                              ),
                              backgroundColor: AppColors.errorPink,
                            ),
                          );
                        }
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final plansAsync = ref.watch(subscriptionProvider);

    return userAsync.when(
      loading: () => const _Loading(),
      error: (e, _) => Center(
        child: Text('$e', style: const TextStyle(color: AppColors.errorPink)),
      ),
      data: (user) {
        if (user == null) {
          return const SizedBox.shrink();
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 140),
          children: [
            Center(
              child: _Avatar(name: user.name),
            ),
            const SizedBox(height: 18),
            Text(
              user.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              user.email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.purple200,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            _StatusCard(user: user),
            const SizedBox(height: 28),
            const Text(
              'Plans',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            plansAsync.when(
              data: (plans) => Column(
                children: [for (final p in plans) _PlanCard(plan: p)],
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: CircularProgressIndicator(color: AppColors.purple300),
              ),
              error: (e, _) => Text(
                '$e',
                style: const TextStyle(color: AppColors.errorPink),
              ),
            ),
            const SizedBox(height: 28),
            GradientButton(
              label: 'Sign out',
              icon: Icons.logout,
              onPressed: _confirmSignOut,
            ),
            const SizedBox(height: 16),
            // Feedback button
            GradientButton(
              label: 'Invia Feedback',
              icon: Icons.feedback,
              onPressed: _openFeedback,
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .take(2)
        .map((s) => s.isEmpty ? '' : s[0].toUpperCase())
        .join();
    return Container(
      width: 84,
      height: 84,
      decoration: const BoxDecoration(
        gradient: AppGradients.primaryButton,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.purple600,
            blurRadius: 30,
            spreadRadius: -8,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.yMMMd().add_jm();
    final expiry = user.subscriptionExpiry;
    final expiryLine = expiry != null ? fmt.format(expiry) : '—';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppGradients.cardLift,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: user.isPremium ? AppColors.purple400 : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: user.isPremium
                  ? AppGradients.premium
                  : null,
              color: user.isPremium ? null : AppColors.carbonLight,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              user.isPremium ? Icons.workspace_premium : Icons.workspace_premium_outlined,
              color: user.isPremium
                  ? AppColors.pureBlack
                  : AppColors.purple200,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.isPremium ? 'YouTube Premium+' : 'Free plan',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.isPremium
                      ? 'Renews on $expiryLine'
                      : 'Upgrade for unlimited imports',
                  style: TextStyle(
                    color: AppColors.lavenderWhite.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.plan});
  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = plan.highlight;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isPremium ? AppGradients.premium : null,
        color: isPremium ? null : AppColors.carbon,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPremium ? AppColors.purple300 : AppColors.border,
          width: isPremium ? 1.2 : 0.7,
        ),
        boxShadow: isPremium
            ? const [
                BoxShadow(
                  color: AppColors.purple500,
                  blurRadius: 20,
                  spreadRadius: -6,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                plan.name,
                style: TextStyle(
                  color: isPremium ? AppColors.pureBlack : AppColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (isPremium) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pureBlack.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Best value',
                    style: TextStyle(
                      color: AppColors.pureBlack,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.displayPrice,
            style: TextStyle(
              color: isPremium ? AppColors.pureBlack : AppColors.purple100,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          for (final f in plan.features)
            BulletRow(
              f,
              icon: isPremium ? Icons.check_circle : Icons.check,
            ),
          const SizedBox(height: 14),
          if (plan.price > 0)
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _openCheckout(context, ref, plan),
                icon: const Icon(Icons.lock_open, size: 18),
                label: const Text('Subscribe'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPremium
                      ? AppColors.pureBlack
                      : AppColors.purple500,
                  foregroundColor:
                      isPremium ? AppColors.white : AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openCheckout(
    BuildContext context,
    WidgetRef ref,
    SubscriptionPlan plan,
  ) async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    // Map plan interval to Stripe Price ID
    final priceId = plan.interval == 'year'
        ? StripePrices.yearly
        : StripePrices.monthly;

    try {
      final stripeService = ref.read(stripeServiceProvider);
      await stripeService.openCheckout(
        priceId: priceId,
        userId: user.id,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment error: $e'),
          backgroundColor: AppColors.errorPink,
        ),
      );
    }
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => const Center(
        child: CircularProgressIndicator(color: AppColors.purple300),
      );
}
