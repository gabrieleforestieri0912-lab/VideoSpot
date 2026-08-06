import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum BannerTone { error, info, success }

/// Shared inline message banner (error / info / success). Replaces the three
/// near-identical `_ErrorBanner`/`_HintBanner` widgets that previously lived
/// in each auth + import screen.
class MessageBanner extends StatelessWidget {
  const MessageBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.error,
  });

  final String message;
  final BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (tone) {
      BannerTone.error => (AppColors.errorPink, Icons.error_outline),
      BannerTone.info => (AppColors.purple100, Icons.info_outline),
      BannerTone.success => (AppColors.successViolet, Icons.check_circle_outline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
