import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  final supportsStripe = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // Loads .env (and silently no-ops if missing, AppConfig will then fail).
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // User is expected to drop a .env before run.
  }

  // Initialise Supabase using credentials from .env.
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );

  // Stripe is optional: a missing key (or an emulator without Play Services)
  // must not prevent the rest of the app from starting. The screen wakelock
  // is handled by the audio handler only while audio is playing.
  final stripeKey = AppConfig.stripePublishableKey;
  if (supportsStripe && stripeKey.isNotEmpty) {
    try {
      Stripe.publishableKey = stripeKey;
      await Stripe.instance.applySettings();
    } catch (e) {
      debugPrint('Stripe could not be initialised: $e');
    }
  }

  // Bring up the background-audio service exposing our [VideoSpotAudioHandler].
  // This must happen before runApp() so the lockscreen notification is ready.
  final audioHandler = await AudioService.init<VideoSpotAudioHandler>(
    builder: () => VideoSpotAudioHandler(),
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
      child: const VideoSpotApp(),
    ),
  );
}
