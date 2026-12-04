import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../widgets/banner.dart';
import '../widgets/gradient_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/mini_player.dart';
import '../widgets/neon_text_field.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _urlCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isChannel = false;
  bool _busy = false;
  String? _hint;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final url = _urlCtrl.text.trim();

    // Premium gate for channel imports.
    if (_isChannel) {
      final user = ref.read(currentUserProvider).valueOrNull;
      if (user == null || !user.isPremium) {
        await _showPremiumGate();
        return;
      }
    }

    setState(() {
      _busy = true;
      _hint = null;
    });

    try {
      final r = await ref
          .read(libraryProvider.notifier)
          .importUrl(url, isChannel: _isChannel);
      if (!mounted) return;

      if (r['status'] == 'success') {
        FloatingBubble.show(
          context,
          _isChannel
              ? 'Imported ${r['count']} videos'
              : 'Video added to your library',
          Icons.check_circle_outline,
        );
        _urlCtrl.clear();
        setState(() => _isChannel = false);
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) context.pop();
        });
      } else if (r['status'] == 'queued') {
        setState(() => _hint = 'Saved for retry (offline).');
      } else {
        setState(() => _hint = r['message'] ?? 'Could not import this URL.');
      }
    } catch (e) {
      if (mounted) setState(() => _hint = 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPremiumGate() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Premium feature'),
        content: const Text(
          'Importing a whole channel is reserved for Premium subscribers.\n'
          'You can still import single videos on the Free plan.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Maybe later'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/account');
            },
            child: const Text('Go Premium'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Import YouTube'),
      ),
      extendBodyBehindAppBar: true,
      body: GradientBackground(
        gradient: AppGradients.ambient,
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 140),
              children: [
                const _Header(),
                const SizedBox(height: 28),
                NeonTextField(
                  label: 'URL',
                  hintText: 'https://www.youtube.com/watch?v=... o similare',
                  controller: _urlCtrl,
                  prefixIcon: Icons.link,
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return 'Required';
                    // Accept YouTube, TikTok and Instagram URLs
                    if (!s.contains('youtube.com') &&
                        !s.contains('youtu.be') &&
                        !s.contains('tiktok.com') &&
                        !s.contains('instagram.com')) {
                      return 'Paste a valid video URL (YouTube, TikTok o Instagram)';
                    }
                    return null;
                  },
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 18),
                _ModeSwitch(
                  isChannel: _isChannel,
                  onChanged: (v) => setState(() => _isChannel = v),
                ),
                if (_isChannel) ...[
                  const SizedBox(height: 12),
                  const _PremiumNote(),
                ],
                if (_hint != null) ...[
                  const SizedBox(height: 12),
                  MessageBanner(
                    message: _hint!,
                    tone: BannerTone.info,
                  ),
                ],
                const SizedBox(height: 28),
                GradientButton(
                  label: _busy
                      ? (_isChannel ? 'Importing channel…' : 'Importing…')
                      : 'Import',
                  icon: Icons.input_rounded,
                  loading: _busy,
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: 18),
                _Examples(onPaste: (v) => _urlCtrl.text = v),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Bring your\nYouTube in',
          style: TextStyle(
            color: AppColors.white,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Paste any YouTube URL. We extract the audio and let you listen\nin the background, with lockscreen controls.',
          style: TextStyle(
            color: AppColors.lavenderWhite.withValues(alpha: 0.8),
            fontSize: 13.5,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.isChannel, required this.onChanged});
  final bool isChannel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.carbonLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          title: const Text(
            'Import entire channel',
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            'We pull the latest videos from the channel.',
            style: TextStyle(
              color: AppColors.lavenderWhite.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
          value: isChannel,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _PremiumNote extends StatelessWidget {
  const _PremiumNote();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.4),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.workspace_premium, color: AppColors.warning, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Channel imports require a Premium subscription.',
              style: TextStyle(color: AppColors.warning, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _Examples extends StatelessWidget {
  const _Examples({required this.onPaste});
  final ValueChanged<String> onPaste;

  @override
  Widget build(BuildContext context) {
    const links = [
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://youtu.be/jNQXAC9IVRw',
      'https://www.youtube.com/@FlutterDev',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick examples',
          style: TextStyle(
            color: AppColors.purple200,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final l in links)
              ActionChip(
                onPressed: () => onPaste(l),
                backgroundColor: AppColors.carbonLight,
                side: const BorderSide(color: AppColors.border),
                label: Text(
                  l,
                  style: const TextStyle(
                    color: AppColors.purple100,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
