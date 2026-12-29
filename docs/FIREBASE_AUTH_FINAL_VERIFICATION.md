# NexVolt — Firebase & Authentication Final Verification

**Date:** 2026-12-29  
**Project:** `D:\Nexvpot\NexVolt`  
**Status:** Verified via static analysis, unit/widget tests, and release builds; **live Firebase runtime execution has not been verified against the target project** (no booted emulator/authorized device in this environment).

---

## 1. Verified Firebase Project ID

- **Intended / Active App Configuration Project ID:** `gen-lang-client-0519574921`
- **Project Number:** `545076806831`
- **Android Package Name:** `com.example.nexvolt`
- **iOS Bundle ID (in `firebase_options.dart` & `google-services.json`):** `com.example.flutterApplication2`

---

## 2. Configuration Mismatch Findings

| File | Configured Project ID | Notes |
| --- | --- | --- |
| `firebase.json` | `gen-lang-client-0519574921` | Matches Android, iOS, Web, and Windows app IDs. |
| `lib/firebase_options.dart` | `gen-lang-client-0519574921` | Matches across `web`, `android`, `ios`, and `windows`. `macos` and `linux` are intentionally unconfigured (`UnsupportedError`). |
| `android/app/google-services.json` | `gen-lang-client-0519574921` | Matches `com.example.nexvolt` and project number `545076806831`. |
| `.firebaserc` | `nexvolt-493704` | **Mismatch:** `.firebaserc` points to `nexvolt-493704` instead of `gen-lang-client-0519574921`. Left unchanged pending owner confirmation before any Firebase CLI deployment. |
| `ios/Runner/GoogleService-Info.plist` | *Not present* | `ios/Runner/GoogleService-Info.plist` does not exist on disk; iOS relies on `DefaultFirebaseOptions.ios` in `lib/firebase_options.dart`. |

---

## 3. OTP Implementation Review

Reviewed `FirebaseAuthService.requestOtp()` (`lib/core/services/firebase_auth_service.dart`), `VerificationScreen` (`lib/screens/auth/verification_screen.dart`), and `OtpScreen` (`lib/screens/auth/otp_screen.dart`):

- **Completer lifecycle & duplicate callback protection:** Extracted `FirebaseAuthService.executePhoneVerification(...)` (`@visibleForTesting`) using a single `Completer<String>` guarded by `if (!completer.isCompleted)` across `verificationCompleted`, `verificationFailed`, `codeSent`, `codeAutoRetrievalTimeout`, and `startVerification(...).catchError(...)`. Prevents duplicate completions when `codeAutoRetrievalTimeout` fires after `codeSent`.
- **Immediate callback error safety:** Attached `.catchError(...)` to `startVerification(...)` instead of awaiting `startVerification(...)` before returning `completer.future.timeout(...)`, eliminating unhandled synchronous `Completer.completeError` exceptions.
- **Automatic SMS verification:** `verificationCompleted` wraps `signInWithCredential` in `try/catch`, completes the `Completer` with `''` on success (or forwards errors), and `VerificationScreen` routes directly to `AuthCheckScreen` when `verificationId.isEmpty && FirebaseAuthService.isSignedIn`.
- **Manual OTP, Resend OTP & error handling:**
  - `requestOtp` now accepts `forceResendingToken` and `onResendToken`.
  - `OtpScreen` validates 6-digit input before calling `verifyOtp`, exposes a **Resend OTP** button with loading state (`isResending`), and maps `invalid-verification-code`, `session-expired`, and `network-request-failed` to user-facing messages.
  - `VerificationScreen` handles `UnsupportedError`, `verification-timeout`, `network-request-failed`, and `configuration-not-found`.

---

## 4. Firestore Reliability Review

Reviewed `AppRepository` (`lib/core/services/firestore_service.dart`):

- **Firebase initialization guard & offline fallback:** `AppRepository({bool useRemoteDb = false})` enables remote mode only when `useRemoteDb && Firebase.apps.isNotEmpty`. When Firebase is not initialized, `_firestore` is `null` and all reads/writes fall back cleanly to local broadcast streams.
- **Error propagation (no silent swallowing):** Replaced silent `.handleError((Object _) {})` across `watchProfile()`, `watchVehicles()`, `watchStations()`, `watchChargingActivity()`, `watchBookings()`, and `watchTripPlans()` with `_logAndForwardErrors(streamName)` (`debugPrint` + `sink.addError(error, stackTrace)`), preserving error details for debugging and `StreamBuilder` UI error states.
- **Repository disposal & cache isolation:** `dispose()` sets `_isDisposed = true` and closes all 6 broadcast `StreamController`s idempotently. Added `clearUserCache()` and `_syncUserContext()` to clear user-scoped in-memory caches (`_profile`, `_vehicles`, `_activity`, `_bookings`, `_tripPlans`) on sign-out or account switches.

---

## 5. Authentication Workflow Review

- **Registration -> Profile -> Auth Check -> Vehicle Setup -> Home:** `RegisterPage` creates the Firebase Auth user, updates `displayName`, writes the profile document via `AppRepository(useRemoteDb: true)` (with `try/finally` disposal), and navigates to `AuthCheckScreen`, which routes to `VehicleDetailsAddScreen` or `/home` based on `FirebaseAuthService.hasVehicle()`.
- **Login -> Auth Check -> Home:** `LoginPage` signs in via `FirebaseAuthService.signIn(...)` and navigates to `AuthCheckScreen`.
- **Sign Out -> Login & Route Protection:**
  - `ProfileScreen` calls `FirebaseAuthService.signOut()`, clears user-scoped cache via `widget.repository.clearUserCache()`, and navigates to `/login`.
  - `AppRouter.createRouter(...)` (`lib/routes/app_router.dart`) now enforces a `redirect` guard: when authentication state is active (`Firebase.apps.isNotEmpty` or `isSignedInOverride` supplied) and the user is signed out, protected routes (`/home`, `/stations`, `/planner`, `/garage`, `/account`, `/booking`, `/reserve-slot`, `/map-explorer`, `/weather`, `/favorites`, `/booking-history`, `/payment`, `/booking-success`, `/plan-trip`, `/trip-history`, `/scan`, `/charging`, `/charging-complete`) redirect to `/login`. Public routes (`/`, `/welcome`, `/auth-check`, `/language`, `/login`, `/signup`, `/otp`) remain accessible.

---

## 6. Security Findings

- **No secrets in this report or tracked app source:** No API keys, OAuth client secrets, or service credentials are included in this report.
- **Historical Git exposure (previously identified):** Earlier commits (`57fd929`, `1d6d6af`) contained `AIza...` keys before removal in `8bc54f7` and Stage 1. External key rotation in Google Cloud Console remains **unconfirmed** from this environment.
- **Firestore `isCurrentUserAdmin()`:** `AppRepository.isCurrentUserAdmin()` currently returns `true` (`lib/core/services/firestore_service.dart`). Real authorization must remain enforced via Firebase Security Rules on the backend.
- **Untracked local secrets:** `.env` and `android/local.properties` remain untracked/gitignored.

---

## 7. Tests & Exact Results

Added unit and widget tests in `test/core/config_and_services_test.dart` and `test/widgets/screens_and_navigation_test.dart` covering:
- `AppRepository(useRemoteDb: true)` uninitialized offline fallback and `clearUserCache()`.
- `FirebaseAuthService.executePhoneVerification(...)`: `codeSent`, duplicate `codeAutoRetrievalTimeout` protection, `verificationCompleted` auto-verification and error propagation, `verificationFailed`, and timeout handling.
- `AppRouter` redirect protection for signed-out users and `OtpScreen` 6-digit validation + Resend OTP rendering.

| Check | Command | Exit Code | Result |
| --- | --- | --- | --- |
| Formatting | `dart format --output=none --set-exit-if-changed lib test` | `0` | `Formatted 59 files (0 changed)` |
| Unit & Widget Tests | `flutter test` | `0` | `37: All tests passed!` (37/37 mocked/offline tests) |
| Static Analysis | `flutter analyze --no-pub` | `1` | `43 issues found` — 0 errors, 0 warnings, 43 `info` (`deprecated_member_use` on `package:flutter/material.dart` in Flutter 3.50.4) |

---

## 8. Build Results

All release builds executed with `--dart-define-from-file=.env` and `JAVA_HOME=C:\Program Files\Microsoft\jdk-17.0.21.103-hotspot`:

| Target | Command | Exit Code | Output |
| --- | --- | --- | --- |
| Android APK | `flutter build apk --release --dart-define-from-file=.env` | `0` | `build\app\outputs\flutter-apk\app-release.apk` (`57.6MB`) |
| Android App Bundle | `flutter build appbundle --release --dart-define-from-file=.env` | `0` | `build\app\outputs\bundle\release\app-release.aab` (`57.8MB`) |
| Web Release | `flutter build web --release --dart-define-from-file=.env` | `0` | `build\web` |

---

## 9. Remaining Issues

1. **`.firebaserc` mismatch:** `.firebaserc` still references `nexvolt-493704` while app configs reference `gen-lang-client-0519574921`.
2. **No live Firebase runtime verification:** Email/password auth, Phone OTP SMS delivery, and Firestore rules/queries were not executed against a live Firebase project or Firebase Emulator Suite (no booted Android emulator / authorized device connected).
3. **iOS `GoogleService-Info.plist` absent:** Required if building/deploying natively via Xcode for iOS (`com.example.flutterApplication2` vs Android `com.example.nexvolt`).
4. **Analyzer `deprecated_member_use` infos (43):** `package:flutter/material.dart` deprecation notice in Flutter `3.50.4` (`package:material_ui/material_ui.dart` is not a dependency in `pubspec.yaml`).
5. **External API key rotation:** Previously committed Google Maps/Weather keys in Git history require external confirmation of rotation and restriction in Google Cloud Console.

---

## 10. Deployment Readiness

- **Build & Code Readiness:** **Ready for staging verification** — formatting (`0`), all 37 unit/widget tests (`0`), 0 analyzer errors/warnings, and APK/AAB/Web release builds (`0`) all succeed.
- **Production Deployment Status:** **Not yet cleared for production** until:
  1. `.firebaserc` is confirmed/aligned with `gen-lang-client-0519574921`.
  2. Live E2E verification (Email Auth, Phone OTP with SHA-1/SHA-256, and Firestore read/write rules) passes on a real device/emulator against `gen-lang-client-0519574921`.
  3. External Google Cloud API key rotation and HTTP referrer / Android package restrictions are confirmed.
