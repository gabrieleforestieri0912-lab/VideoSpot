import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Static runtime configuration loaded from the `.env` file.
///
/// Remember to run `flutter pub run build_runner build` after defining
/// new values, or simply restart the app.
class AppConfig {
  AppConfig._();

  static String get supabaseUrl {
    final url = dotenv.env['SUPABASE_URL'] ?? '';
    if (url.isEmpty) {
      throw StateError(
        'SUPABASE_URL is missing. Copy .env.example to .env and fill it in.',
      );
    }
    return url;
  }

  static String get supabasePublishableKey {
    final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    if (key.isEmpty) {
      throw StateError(
        'SUPABASE_ANON_KEY is missing. Copy .env.example to .env and fill it in.',
      );
    }
    return key;
  }

  static String get stripePublishableKey =>
      dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';

  static String get stripeSecretKey {
    final key = dotenv.env['STRIPE_SECRET_KEY'] ?? '';
    if (key.isEmpty) {
      throw StateError('STRIPE_SECRET_KEY is missing from .env.');
    }
    return key;
  }

  static String get stripeWebhookSecret =>
      dotenv.env['STRIPE_WEBHOOK_SECRET'] ?? '';

  static const String appName = 'Youtify';
  static const String supportEmail = 'support@youtify.app';

  /// Notification channel used for background playback on Android.
  static const String audioChannelId = 'com.youtify.app.channel.audio';
  static const String audioChannelName = 'Youtify Playback';
}
