# NexVolt Security Audit

**Scope:** Firebase configuration, Firestore security rules, authentication & session lifecycle, API key/secret hygiene, and Android/Hosting surface (`firestore.rules`, `firebase.json`, `lib/firebase_options.dart`, `lib/core/services/local_auth_service.dart`, `lib/core/services/firestore_service.dart`, `lib/core/services/session_timeout_service.dart`, `android/app/src/main/AndroidManifest.xml`, and related callers).

---

## 1. Executive Summary

| Severity | Finding | Status | Location |
|---|---|---|---|
| **Critical** | Any authenticated user could overwrite or delete any `/stations/{stationId}` document (`allow write: if request.auth != null;`) | **Fixed** | `firestore.rules` |
| **High** | `AppRepository.isCurrentUserAdmin()` was hardcoded to `return true`, exposing admin station-availability UI to every user | **Resolved** | `lib/core/services/firestore_service.dart` |
| **High** | `backend/server.js` exposes unauthenticated `/api/*` and `/admin/*` routes (`GET /admin`, `POST /admin/vehicles`, `POST /admin/timeline`, `POST /admin/distance`, `POST /admin/maintenance`) writing `backend/data/db.json` | **Open (local prototype backend)** | `backend/server.js` |
| **High** | `google-services.json` and `lib/firebase_options.dart` are tracked in git and have uncommitted modifications in the workspace | **Open (process/hygiene)** | `android/app/google-services.json`, `lib/firebase_options.dart` |
| **Medium** | `GarageRepository` & `ChargerProvider` read/write top-level `vehicles`, `timelineEvents`, `distanceLogs`, `maintenance`, `chargers` with no matching `firestore.rules` | **Resolved (removed)** | `lib/garage/`, `lib/providers/` (deleted) |
| **Medium** | Release Android build signs with `debug` signing config | **Open (release blocker)** | `android/app/build.gradle.kts#L44-L49` |
| **Low** | `LocalAuthService` falls back to unauthenticated `LocalUser` stubs when `Firebase.apps.isEmpty` | **Acceptable for tests; guard in prod** | `lib/core/services/local_auth_service.dart` |

---

## 2. Critical Security Fix Applied (`firestore.rules`)

### Before
```javascript
match /stations/{stationId} {
  allow read: if true;
  allow write: if request.auth != null;
}
```
Any signed-in user (including newly registered accounts via email/password, phone OTP, or Google Sign-In) could arbitrarily modify station names, coordinates, pricing/status, or `availableSlots`/`totalSlots`, or delete station documents outright.

### After
```javascript
match /stations/{stationId} {
  allow read: if true;
  allow write: if request.auth != null && request.auth.token.admin == true;
}
```
- **Public read (`allow read: if true`)**: Preserved so map/station discovery works before and after sign-in.
- **Admin-only write**: Requires a verified Firebase Auth ID token carrying the `admin: true` custom claim (`request.auth.token.admin == true`), which can only be minted server-side via the Firebase Admin SDK.
- **UID isolation preserved**: `/users/{userId}/{document=**}` remains strictly scoped to `request.auth != null && request.auth.uid == userId`.

---

## 3. Authentication & Session Lifecycle Audit

### 3.1 `LocalAuthService` (`lib/core/services/local_auth_service.dart`)
- **Providers**: Email/Password (`createUserWithEmailAndPassword`, `signInWithEmailAndPassword`, `sendPasswordResetEmail`), Phone OTP (`verifyPhoneNumber` + `PhoneAuthProvider.credential`), and Google Sign-In (`signInWithPopup` on Web with `prompt: select_account`; `GoogleSignIn.instance.authenticate()` + `idToken` exchange on mobile).
- **Persistence & Cold Start**: `restoreSession()` sets `Persistence.LOCAL` on Web and awaits the first `authStateChanges()` event (with a 1.5s timeout) before updating `authStateNotifier`.
- **Auth State Listener**: `_initAuthListener()` subscribes to `FirebaseAuth.instance.authStateChanges()`, keeps `authStateNotifier` synchronized, clears `_hasVehicle` on sign-out, and starts/ends `SessionTimeoutService`.
- **Findings**:
  1. **Local Fallback Mode**: When `_firebaseReady` (`Firebase.apps.isNotEmpty`) is `false`, `register`, `signIn`, `verifyOtp`, and `signInWithGoogle` synthesize in-memory `LocalUser` instances (with deterministic `local-${trimmedEmail.hashCode.abs()}` UIDs on `signIn`). While useful for unit/widget tests and offline fallback (`lib/main.dart`), production builds should surface a clear offline/degraded state rather than silently accepting arbitrary passwords in local mode.
  2. **Sign-out resilience**: `signOut()` wraps `GoogleSignIn.instance.signOut()` and `FirebaseAuth.instance.signOut()` in `try/catch` and always clears `_currentUser`, `_hasVehicle`, `authStateNotifier`, and `_sessionTimeout`.

### 3.2 `SessionTimeoutService` (`lib/core/services/session_timeout_service.dart`) & `NexvoltApp` (`lib/app.dart`)
- **Timeout Policy**: 15-minute inactivity timer (`Duration(minutes: 15)`), injectable clock for deterministic testing.
- **Activity Tracking**: `NexvoltApp` wraps `MaterialApp.router` in a `Listener` (`HitTestBehavior.translucent`) calling `_sessionTimeout.recordActivity()` on `onPointerDown` and `onPointerSignal`.
- **Background/Sleep Handling**: `NexvoltApp` implements `WidgetsBindingObserver` and calls `_sessionTimeout.checkExpiration()` on `AppLifecycleState.resumed`, comparing wall-clock elapsed time since `_lastActivityAt` so device sleep cannot bypass the 15-minute limit.
- **Expiration Handler**: `_handleSessionExpired()` calls `LocalAuthService.signOut()`, clears `AppRepository` user cache (`clearUserCache()`), navigates to `/login`, and displays a warning toast.
- **Finding**: Keyboard-only navigation/input without pointer events does not trigger `onPointerDown`/`onPointerSignal`; consider also hooking `FocusManager` or `RawKeyboard`/text input activity if strict accessibility/keyboard-only inactivity tracking is required.

---

## 4. Firestore & Repository Authorization Audit

### 4.1 Admin Verification in `AppRepository` (Resolved)
- **Location**: `lib/core/services/firestore_service.dart`
- **Status**: Replaced hardcoded `=> true` with `FirebaseAuth.instance.currentUser?.getIdTokenResult(forceRefresh)` checking `claims?['admin'] == true` and `expirationTime` (failing closed to `false` when unauthenticated, uninitialized, or expired). `updateStationAvailability(...)` enforces `isCurrentUserAdmin()` before writing `/stations/{stationId}`.

### 4.2 Unmatched Top-Level Collections (Resolved)
- `lib/garage/` and `lib/providers/` were removed as unreachable dead code. All active user data (`vehicles`, `chargingSessions`, `bookings`, `trips`, `paymentMethods`, `notifications`, `favorites`) is scoped under `users/{uid}/...` in `AppRepository`.

### 4.3 `backend/server.js` Unauthenticated Admin & API Routes (Open)
- **Location**: `backend/server.js`
- **Finding**: The Express prototype server serves `GET /admin` and mutating endpoints (`POST /admin/vehicles`, `POST /admin/timeline`, `POST /admin/distance`, `POST /admin/maintenance`, `POST /api/vehicles`, `POST /api/timeline`) with no authentication, authorization, rate limiting, or CSRF protection, reading/writing `backend/data/db.json` directly.
- **Recommendation**: Do not deploy `backend/server.js` publicly without adding authentication middleware (e.g., Firebase Admin ID token verification + `admin === true` claim check), CSRF protection, and CORS origin restrictions.

---

## 5. API Key, Secret & Configuration Hygiene

| Asset | Findings | Risk & Recommendation |
|---|---|---|
| `lib/firebase_options.dart` | Contains Firebase Web & Android `apiKey`, `appId`, `projectId` (`nexvolt-d1e0c`), `authDomain`, `storageBucket`. Tracked in git. | Firebase client API keys are public identifiers, **not** secrets, but **must** be restricted in Google Cloud Console (HTTP referrer restrictions for Web key; Android package name + SHA-1/SHA-256 restrictions for Android key). Do not commit local edits unless intentionally re-running FlutterFire CLI. |
| `android/app/google-services.json` | Tracked in git with uncommitted workspace edits. Contains Android OAuth/API key (`AIzaSyCki6...`). | Restrict the Android API key in GCP Console to `com.nexvolt.app` + release/debug SHA-1s. Keep `google-services.json` out of unintended commits. |
| `android/app/src/main/AndroidManifest.xml` | `com.google.android.geo.API_KEY` uses `${MAPS_API_KEY}` placeholder injected from `android/app/build.gradle.kts` (`project.findProperty("MAPS_API_KEY")` or `local.properties`). | Good practice—no hardcoded Maps key in `AndroidManifest.xml` or `app_config.dart` (which uses `String.fromEnvironment('MAPS_API_KEY')`). |
| `.gitignore` | Ignores `lib/core/config/api_keys.dart`, `*.keys`, `.env`, `.env.local`. | Consider adding `android/local.properties` verification (usually ignored at `android/.gitignore`) and ensuring `google-services.json` / `firebase_options.dart` policy is documented for contributors. |

---

## 6. Android & Firebase Hosting Surface

### 6.1 `android/app/src/main/AndroidManifest.xml`
- **Permissions**: `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` — minimal and appropriate for an EV charging & trip-planning app.
- **Components**: Only `.MainActivity` is `android:exported="true"` (required as `MAIN`/`LAUNCHER` activity). No exported services, broadcast receivers, or content providers.
- **Cleartext Traffic**: Not enabled (`usesCleartextTraffic` absent; Android 9+ defaults to HTTPS-only).
- **Release Signing (`android/app/build.gradle.kts`)**: `buildTypes.release` currently uses `signingConfigs.getByName("debug")` — must be replaced with a proper release keystore before store distribution.

### 6.2 `firebase.json`
- **Firestore**: Points to `"rules": "firestore.rules"`.
- **Hosting**: Serves `build/web` with SPA rewrite `** -> /index.html` and `Cache-Control: no-cache, no-store, must-revalidate` on `index.html`, `flutter_bootstrap.js`, `flutter_service_worker.js`, and `version.json` (prevents stale service-worker/bootstrap caching).
- **Recommendation**: Add security headers (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY` or `frame-ancestors`, and a baseline `Content-Security-Policy`) to `hosting.headers` in `firebase.json`.

---

## 7. Prioritized Remediation Roadmap

1. **Immediate (Completed)**: Deployed strict admin-only write rule on `/stations/{stationId}` in `firestore.rules`.
2. **Immediate (App Code)**: Update `AppRepository.isCurrentUserAdmin()` in `lib/core/services/firestore_service.dart` to read Firebase Auth custom claim `admin == true` instead of returning `true`.
3. **Short-Term**: Enforce GCP API key restrictions (Web HTTP referrers, Android package + SHA-1) for both Firebase API keys in project `nexvolt-d1e0c`.
4. **Short-Term**: Align `GarageRepository` (`vehicles`, `timelineEvents`, `distanceLogs`, `maintenance`) and `ChargerProvider` (`chargers`) with `firestore.rules` (either nest under `/users/{uid}/...` or add explicit read-only rules for public catalog data).
5. **Pre-Release**: Configure release signing keystore in `android/app/build.gradle.kts` and add security response headers in `firebase.json`.


---

## Phase 2 Remediation Update (2026-12-30)

- **Hardcoded Admin Bypass — RESOLVED (`570df0e`):**
  - Replaced `AppRepository.isCurrentUserAdmin() async => true` in [firestore_service.dart](file:///d:/Nexvpot/NexVolt/lib/core/services/firestore_service.dart) with Firebase ID-token custom-claim verification (`FirebaseAuth.instance.currentUser?.getIdTokenResult(forceRefresh)` checking `claims?['admin'] == true` and token `expirationTime` with single-refresh fallback; fails closed to `false` when unauthenticated, uninitialized, or expired).
  - Added `AppRepository.refreshAdminClaims()` and enforced `isCurrentUserAdmin()` inside `updateStationAvailability(...)`, throwing `StateError` if unauthorized and persisting to `/stations/{stationId}` when remote DB is active.
  - Updated [station_details_screen.dart](file:///d:/Nexvpot/NexVolt/lib/screens/station/station_details_screen.dart) to handle authorization failures via `refreshAdminClaims()` + destructive `ShadToast`.
- **Unmatched Top-Level Collections — RESOLVED (`2bc516d`):**
  - Verified `lib/garage/` and `lib/providers/` had zero incoming imports from `lib/main.dart` or `test/` and removed them alongside other proven-unreachable broken template files.
- **Secure Admin Provisioning Procedure:**
  - Grant admin privileges **only** server-side via Firebase Admin SDK (never from Flutter client code or Firestore user documents):
    ```js
    // Node.js Firebase Admin SDK (run from secure admin environment)
    await admin.auth().setCustomUserClaims(targetUid, { admin: true });
    ```
  - After setting the claim, the target user must sign out/in or call `AppRepository.refreshAdminClaims()` (`getIdTokenResult(true)`) to receive the updated ID token.
- **Verification:** Covered by 5 new admin-authorization regression tests in [security_and_persistence_test.dart](file:///d:/Nexvpot/NexVolt/test/core/security_and_persistence_test.dart) (`56/56` tests passing).
