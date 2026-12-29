# Security Policy

## Credential & Key Management

- **Never commit secrets:** `.env`, `android/local.properties`, and `*.keys` are gitignored. Do not hardcode `MAPS_API_KEY` or `WEATHER_API_KEY` in `android/gradle.properties`, `web/index.html`, or Dart source files.
- **Build-time injection:** Dart reads `MAPS_API_KEY` and `WEATHER_API_KEY` via `--dart-define` / `--dart-define-from-file=.env` in `lib/core/config/app_config.dart`.
- **Android:** `android/app/build.gradle.kts` reads `MAPS_API_KEY` from Gradle properties or `android/local.properties`.
- **Flutter Web:** Client-side keys in `web/index.html` are visible to end users. Always restrict browser keys in Google Cloud Console by HTTP referrer and permitted APIs (Maps JavaScript API, Places API).
- **Firebase client config:** `lib/firebase_options.dart` and `android/app/google-services.json` contain public Firebase project identifiers; data access is enforced by Firebase Auth and Cloud Firestore security rules.

## Reporting a Vulnerability

If you discover a security issue or exposed credential:

1. Rotate the affected credential immediately in Google Cloud Console or Firebase Console.
2. Restrict API key usage by package/SHA-1 (Android), bundle ID (iOS), or HTTP referrer (Web).
3. Report the issue privately to the repository maintainers rather than opening a public issue with secret details.
