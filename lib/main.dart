import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'providers/audio_providers.dart';
import 'providers/supabase_provider.dart';
import 'services/storage_service.dart';
import 'services/youtube_audio_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Loads .env (and silently no-ops if missing, AppConfig will then fail).
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // User is expected to drop a .env before run.
  }

  // Wakelock keeps the screen & CPU awake during playback. Acceptable for a
  // media player; harmless when paused because most OEMs idle the CPU once
  // the foreground-service notification is alive.
  await WakelockPlus.enable();

  // Initialise Supabase using credentials from .env.
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  // Initialise Stripe SDK.
  Stripe.publishableKey = AppConfig.stripePublishableKey;
  await Stripe.instance.applySettings();

  // Bring up the background-audio service exposing our [YoutifyAudioHandler].
  // This must happen before runApp() so the lockscreen notification is ready.
  final audioHandler = await AudioService.init<YoutifyAudioHandler>(
    builder: () => YoutifyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: AppConfig.audioChannelId,
      androidNotificationChannelName: AppConfig.audioChannelName,
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
    ),
  );

  // Hydrate the handler with the user's last saved playback speed BEFORE the
  // first frame so the lockscreen / mini-player never advertises a phantom
  // 1.0x.
  final lastSpeed = await LocalStorageService.lastSpeed();
  await audioHandler.setSpeed(lastSpeed);

  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
        supabaseClientProvider.overrideWithValue(Supabase.instance.client),
      ],
      child: const YoutifyApp(),
    ),
  );
}
