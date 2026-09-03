# Youtify (Flutter)

A pure-black + violet Flutter app to listen to YouTube audio in the background, with lockscreen / Android Auto controls, playlists, favourites, sleep timer and a premium Stripe plan.

## Tech stack

- **Flutter 3.22+ / Dart 3.4+**
- **Riverpod** for state management
- **Supabase** for auth + Postgres + RLS (no Node.js backend anymore)
- **`just_audio` + `audio_service`** for background playback with media notifications
- **`youtube_explode_dart`** to lazily resolve YouTube audio streams (URLs expire, so we resolve at play time)
- **`go_router`** for navigation
- **`cached_network_image`** for thumbnails

## Project structure

```
lib/
├── main.dart                     # bootstrap: env, Supabase, AudioService
├── app.dart                      # root Material + dark theme
├── config/app_config.dart        # .env loader
├── theme/                        # black + violet palette + gradients + ThemeData
├── models/                       # AppUser, Video, Playlist, SubscriptionPlan
├── services/
│   ├── supabase_service.dart     # typed CRUD around postgres
│   ├── youtube_service.dart      # URL parsing + metadata extraction
│   ├── youtube_audio_handler.dart# the heart: just_audio + lockscreen wiring
│   ├── import_queue_service.dart # offline-safe import queue (SharedPreferences)
│   └── storage_service.dart      # small user prefs (speed, repeat, shuffle)
├── providers/                    # Riverpod: auth, library, playlists, player…
├── widgets/                      # GradientBackground, MiniPlayer, VideoTile, …
├── router/app_router.dart        # go_router with auth-aware redirect
└── screens/
    ├── auth/login_screen.dart
    ├── auth/register_screen.dart
    ├── home_shell.dart
    ├── gallery_screen.dart
    ├── playlists_screen.dart
    ├── playlist_detail_screen.dart
    ├── account_screen.dart
    ├── import_screen.dart
    └── player_screen.dart
```

## Prerequisites

- Flutter SDK 3.22+ (`flutter --version`)
- Dart 3.4+
- Android Studio / Xcode for emulators
- A Supabase project (free tier is fine)

## Setup

### 1. Clone & install

```bash
git clone <your repo>
cd youtify
flutter pub get
```

### 2. Environment variables

Copy the example file and fill in your Supabase keys.

```bash
cp .env.example .env
```

Edit `.env`:

```
SUPABASE_URL=https://xxxxxxxxxxxxx.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOi...
STRIPE_PUBLISHABLE_KEY=pk_test_...
```

### 3. Supabase database

Your project ships with the SQL schema as **ordered migrations** under `supabase/migrations/`. Run them **in order** (001 first, then 002) — via the CLI this happens automatically:

```bash
# Optional: using supabase CLI
supabase db push
```

Or paste each file into the Supabase SQL editor, one at a time. They create the tables: `users`, `videos`, `user_videos`, `playlists`, `playlist_videos`, `subscription_plans` — plus Row Level Security so users only see their own data. Migration 002 adds the INSERT/UPDATE policies the import flow needs on the shared `videos` catalog and makes `channel_id` optional. Migration 003 adds the `feedback` table (written by the app, reviewed by you in the dashboard).

### 4. Configure Auth providers

In your Supabase project:

- Enable **Email / password** in *Authentication → Providers*.
- Disable email confirmation if you want instant sign-ups (optional).
- Add these redirect URLs (none required for native apps, but handy for development).

### 5. Generate platform projects

If you cloned an existing repo that has only the `lib/` Dart code, regenerate the native shells:

```bash
flutter create --org com.youtify --project-name youtify --platforms=android,ios .
```

Then merge/replace with the provided native config files in this repo:

- `android/app/src/main/AndroidManifest.xml`
- `android/app/build.gradle.kts` (minSdk **23** required by audio_service)
- `ios/Runner/Info.plist` (`UIBackgroundModes = audio` is essential)
- `ios/Runner/AppDelegate.swift`

### 6. Run

```bash
flutter run             # auto-detect device
flutter run -d android  # or
flutter run -d ios
```

## Background playback behaviour

- `audio_service` registers a foreground service on Android (visible media notification) and uses the audio background mode on iOS.
- A single **`YoutifyAudioHandler`** lives for the whole app lifetime, owned by Riverpod (`audioHandlerProvider`).
- Queue: a list of `YtMediaItem`. **Stream URLs are resolved lazily** inside `skipToQueueItem(index)` because YouTube URLs expire (~6h).
- Auto-advance on track end (`ProcessingState.completed`) by calling `skipToNext()` inside the handler.

## Stripe / Premium (optional)

The schema includes the `subscription_plans` table seeded with a Free and Premium plan. Wiring real Stripe checkout requires either a Supabase Edge Function or any web backend you control — see `account_screen.dart` for the UI hook.

## Troubleshooting

- **"Supabase env missing"** — `.env` not loaded or empty. Run `cp .env.example .env` and edit it.
- **Lockscreen controls don't appear** — confirm `AudioService.init` ran in `main()` *before* `runApp()`.
- **Network errors during import** — by design, the URL is saved into the offline queue and retried when the screen reloads.
- **YouTube block** — `youtube_explode_dart` periodically gets 429 from Google. Cached stream URLs (`_resolvedUrls`) make replays resilient.

## License

MIT
