# NexVolt

EV charging station finder, slot booking, vehicle garage, and trip planning app built with Flutter and Firebase.

## Project Structure

- `lib/main.dart`, `lib/app.dart` — Startup bootstrap (`Firebase.initializeApp`), fallback handling, and root `MaterialApp.router`.
- `lib/core/` — Configuration (`config/app_config.dart`), constants (`constants/`), services (`services/`), and theme/animations (`theme/`).
- `lib/models/` — Typed data models (`StationModel`, `VehicleModel`, `TripPlanModel`, `ChargingSessionModel`, `WeatherSnapshot`).
- `lib/routes/app_router.dart` — `GoRouter` route table and shell navigation.
- `lib/screens/` — Feature screens (`auth/`, `booking/`, `charging/`, `garage/`, `home/`, `planner/`, `profile/`, `splash/`, `station/`, `vehicles/`).
- `lib/widgets/` — Shared UI cards (`booking_card.dart`, `trip_card.dart`).

## Environment Configuration

Never commit `.env`, `android/local.properties`, or production API keys.

1. Create a local `.env` file (gitignored) with:
   - `MAPS_API_KEY=<your_google_maps_api_key>`
   - `WEATHER_API_KEY=<optional_openweather_api_key>` (falls back to Open-Meteo when omitted)
   - `ENABLE_WEB_MAPS=true` (for web maps)
   - `IMPORT_SAMPLE_FIRESTORE=false`
2. For Android native Maps SDK, set `MAPS_API_KEY=<your_key>` in `android/local.properties` (gitignored).
3. For Web production builds, inject `window.MAPS_API_KEY` into `web/index.html` at deploy time and restrict the key by HTTP referrer and permitted APIs.

## Firebase Setup

1. Install Firebase CLI and FlutterFire CLI if regenerating config (`firebase.json` and `lib/firebase_options.dart` are already configured for `nexvolt-c7eaf`).
2. If Firebase is unreachable at startup, `NexVolt` falls back to offline in-memory mode (`AppRepository(useRemoteDb: false)`) with a non-blocking banner.

## Testing & Quality Checks

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test
```

## Build Commands

### Android

```bash
flutter build apk --release --dart-define-from-file=.env
flutter build appbundle --release --dart-define-from-file=.env
```

### Web

```bash
flutter build web --release --dart-define-from-file=.env
```
