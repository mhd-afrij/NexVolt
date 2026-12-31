# NexVolt Production Readiness Assessment

**Verdict:** **NOT READY FOR PUBLIC PRODUCTION** (Internal Beta / Pre-Production Ready)  
**Phase 2 Verified State:** `56/56` automated tests pass, `flutter analyze --no-fatal-infos` passes (`0` errors, `0` warnings), `flutter build web --release` (`exit 0`) and `flutter build apk --debug` (`exit 0`) succeed, hardcoded admin authorization is removed, and `AppRepository` persists core user collections to Firestore.

---

## 1. Readiness Gate Matrix

| Area | Status | Evidence & Remaining Gaps |
| :--- | :--- | :--- |
| **Core App Shell, Auth & Session Timeout** | **Ready** | Firebase Auth (Email, Google native SDK on Android + popup on Web, Phone OTP), `GoRouter` auth guard, and 15-min `SessionTimeoutService` verified. |
| **Firestore Security Rules & Admin Auth** | **Ready (deploy rules)** | [firestore.rules](file:///d:/Nexvpot/NexVolt/firestore.rules) enforces UID isolation on `/users/{userId}/{document=**}` and `admin == true` custom-claim writes on `/stations/{stationId}`. `AppRepository.isCurrentUserAdmin()` verifies Firebase ID-token custom claims (`570df0e`). Re-deploy `firestore.rules` to `nexvolt-d1e0c`. |
| **Firestore Data Persistence** | **Ready (core flows)** | `AppRepository` (`2e2497b`) persists profile, home location, vehicles, charging sessions, bookings (with duplicate guard), and trip plans to UID-scoped Firestore subcollections with offline-safe fallback. |
| **Static Analysis (`flutter analyze`)** | **Ready** | `flutter analyze --no-fatal-infos` exits `0` with `0` errors and `0` warnings (`145` Flutter `3.50.4` SDK deprecation infos). |
| **Android Release Signing** | **Blocker** | `android/app/build.gradle.kts` signs `release` builds with `debug` signing config. Production upload keystore signing is required for Play Store release. |
| **Localization (`en` / `si` / `ta`)** | **Incomplete** | `AppStrings` is wired in `login_page.dart`; remaining screens still contain English strings. |

---

## 2. Remaining External Integrations Required for Production

| External System | Current State in NexVolt | Production Requirement |
| :--- | :--- | :--- |
| **OCPP Charger Backend (1.6J / 2.0.1)** | **Not Integrated (`DEMO`)** | Server-side OCPP integration required for live QR check-in, remote start/stop, and real-time kWh/SOC streaming. |
| **Payment Gateway (PayHere / Stripe)** | **Not Integrated (`DEMO`)** | Server-verified payment gateway SDK + webhook required for live checkout. |
| **Google Maps & Directions API Keys** | **Configured via `--dart-define`** | Provision platform-restricted `MAPS_API_KEY` (HTTP referrers for Web; package + SHA-1/SHA-256 for Android). |
| **Firebase Rules Deploy** | **Pending Deploy** | Run `firebase deploy --only firestore:rules --project=nexvolt-d1e0c` to push updated rules. |
