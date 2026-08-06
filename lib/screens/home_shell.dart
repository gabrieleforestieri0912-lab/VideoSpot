import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../widgets/gradient_background.dart';
import '../widgets/mini_player.dart';

/// Bottom-tab shell wrapping the three main app areas (Gallery, Playlists,
/// Account). Sits below the persistent mini-player.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.pureBlack,
                  AppColors.purple900.withValues(alpha: 0.5),
                  AppColors.pureBlack,
                ],
              ),
            ),
          ),
          title: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  gradient: AppGradients.primaryButton,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 18,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                userAsync.value?.name.split(' ').first ?? 'Youtify',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Import',
              onPressed: () => context.push('/import'),
              icon: const Icon(
                Icons.add_link_rounded,
                color: AppColors.purple200,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(child: child),
            const Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(top: false, child: _ShellFooter()),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/import'),
          backgroundColor: AppColors.purple500,
          foregroundColor: AppColors.white,
          elevation: 6,
          icon: const Icon(Icons.input_rounded),
          label: const Text('Import'),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      ),
    );
  }
}

class _ShellFooter extends ConsumerWidget {
  const _ShellFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final idx = _shellIndex(location);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.carbon,
          border: Border.all(color: AppColors.border, width: 0.5),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.purple700.withValues(alpha: 0.4),
              blurRadius: 24,
              spreadRadius: -6,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MiniPlayer(onOpen: () => context.push('/player')),
            _TabBar(currentIndex: idx),
          ],
        ),
      ),
    );
  }

  int _shellIndex(String location) {
    if (location.startsWith('/playlists')) return 1;
    if (location.startsWith('/account')) return 2;
    return 0;
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.currentIndex});
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      _Tab(id: 0, label: 'Library', icon: Icons.library_music_outlined),
      _Tab(id: 1, label: 'Playlists', icon: Icons.queue_music_outlined),
      _Tab(id: 2, label: 'Account', icon: Icons.person_outline),
    ];
    return Row(
      children: [
        for (final t in tabs)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _go(context, t.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: currentIndex == t.id ? 40 : 4,
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: currentIndex == t.id
                            ? AppGradients.primaryButton
                            : null,
                        color: currentIndex == t.id
                            ? null
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      t.icon,
                      color: currentIndex == t.id
                          ? AppColors.purple100
                          : AppColors.textMuted,
                      size: 22,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 11,
                        color: currentIndex == t.id
                            ? AppColors.purple100
                            : AppColors.textMuted,
                        fontWeight: currentIndex == t.id
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _go(BuildContext context, int id) {
    switch (id) {
      case 0:
        context.go('/gallery');
        break;
      case 1:
        context.go('/playlists');
        break;
      case 2:
        context.go('/account');
        break;
    }
  }
}

class _Tab {
  final int id;
  final String label;
  final IconData icon;
  const _Tab({required this.id, required this.label, required this.icon});
}
