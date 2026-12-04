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

  // NOTE: the Stripe secret key and webhook secret deliberately do NOT live
  // here. They are only used by the Supabase Edge Functions (server side).
  // Reading them in the Flutter app would bundle them into the APK/IPA.

  static const String appName = 'VideoSpot';
  static const String supportEmail = 'support@videospot.app';

  /// Notification channel used for background playback on Android.
  static const String audioChannelId = 'com.videospot.app.channel.audio';
  static const String audioChannelName = 'VideoSpot Playback';
}
