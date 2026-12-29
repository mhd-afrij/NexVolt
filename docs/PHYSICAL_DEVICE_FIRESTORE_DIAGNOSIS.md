# NexVolt — Physical Device Firestore Connectivity Diagnosis

**Date:** 2026-12-29  
**Device:** `23021RAAEG` (ADB ID: `e3918821`, Android 15 / API 35)  
**Project:** `D:\Nexvpot\NexVolt`

---

## 1. Actual Root Cause

1. **Missing `(default)` Cloud Firestore database in `gen-lang-client-0519574921`:**
   Physical-device Android `logcat` from Cloud Firestore SDK `27.3.0` returned:
   > `Status{code=NOT_FOUND, description=The database (default) does not exist for project gen-lang-client-0519574921 Please visit https://console.cloud.google.com/datastore/setup?project=gen-lang-client-0519574921 to add a Cloud Datastore or Cloud Firestore database.}`
2. **Why `seedDefaults()` timed out after 3 seconds:**
   - The device had healthy network connectivity (`ping -c 2 firestore.googleapis.com` → `0% packet loss`, `103ms–195ms`).
   - `seedDefaults()` unconditionally called `_firestore!.collection('nexvolt-db').doc('bootstrap').set(...)` on startup.
   - Because the Android Firestore SDK treats `NOT_FOUND` on `WriteStream` / `WatchStream` as an unreachable backend (`OnlineStateTracker`), it queued the `.set()` write locally and waited indefinitely for the backend stream, triggering Dart's 3-second `TimeoutException`.

---

## 2. Firebase Project Verified

| Artifact | Configured Project ID | Status |
| --- | --- | --- |
| `lib/firebase_options.dart` | `gen-lang-client-0519574921` | Matches Android (`com.example.nexvolt`), iOS, Web, and Windows |
| `android/app/google-services.json` | `gen-lang-client-0519574921` | Matches `com.example.nexvolt` with debug SHA-1 fingerprint |
| `firebase.json` | `gen-lang-client-0519574921` | Matches FlutterFire output |
| `.firebaserc` | `nexvolt-493704` | **Mismatch** — left unchanged pending explicit confirmation before CLI deployment |

---

## 3. Firestore Database Status

- **Firebase Core Initialization:** **Succeeded** on device (`FirebaseApp: Device unlocked: initializing all Firebase APIs for app [DEFAULT]`).
- **Network Connectivity to `firestore.googleapis.com`:** **Succeeded** (`0% packet loss`).
- **Cloud Firestore `(default)` Database:** **Not created** in `gen-lang-client-0519574921` (`Status{code=NOT_FOUND}`).
- **Controlled Server Read & Write Operations:** **Blocked by missing database** — neither a server read probe nor an authenticated write/read-back can succeed until `(default)` Firestore is provisioned in Firebase/Google Cloud Console for `gen-lang-client-0519574921`.

---

## 4. Security Rule Findings

- No `firestore.rules` file exists in the repository (`D:\Nexvpot\NexVolt`).
- `AppRepository.isCurrentUserAdmin()` (`lib/core/services/firestore_service.dart`) is a local stub returning `true`. Real authorization and per-user isolation on `nexvolt-db` (`user`, `vehicle`, `charging_session`, `booking`, `trip_plan` scoped by `userId == request.auth.uid`, with `station` readable publicly or by signed-in users and writes restricted) must be enforced in Cloud Firestore Security Rules when the database is created.
- No unrestricted rules (`allow read, write: if true`) were added or deployed.

---

## 5. Files Modified

- `lib/core/services/firestore_service.dart`:
  - Added `FirestoreDiagnostic` model and `AppRepository.classifyFirestoreError(...)` distinguishing `database-not-found`, `permission-denied`, `unauthenticated`, `network-unavailable`, `timeout`, `uninitialized`, and `backend-failure`.
  - Added `AppRepository.diagnoseConnectivity()` running a bounded `GetOptions(source: Source.server)` read probe without logging secrets or user PII.
  - Updated `_runSeedDefaults()` with idempotency (`_hasSeededRemote`), concurrent-call deduplication (`_seedFuture`), and bounded exponential backoff (`400ms`, max 2 attempts) strictly for retryable transient errors (`timeout`, `unavailable`), stopping immediately on permanent errors (`not-found`, `permission-denied`, `unauthenticated`).
- `lib/main.dart`:
  - Increased outer background `_remoteSeedTimeout` from `3s` to `8s` so internal bounded probe + retry completes cleanly without blocking first frame or crashing startup.
- `test/core/config_and_services_test.dart`:
  - Added unit tests for `AppRepository.classifyFirestoreError(...)` and `AppRepository.diagnoseConnectivity()`.

---

## 6. Fixes Implemented

1. **Non-blocking startup preserved:** Cold launch proceeds immediately while `seedDefaults()` runs asynchronously with bounded timeouts and retry/backoff.
2. **Structured diagnostics (no secret/PII leakage):** Logs `[FirestoreDiagnostic] status=... code=... retryable=... detail=...` and `[FirestoreBootstrap] probeFailed/writeFailed ...`.
3. **No infinite retry on permanent errors:** `not-found`, `permission-denied`, `unauthenticated`, and `uninitialized` exit immediately after classification.
4. **Offline usability preserved:** When Firestore backend is unavailable or unprovisioned, the app remains responsive and usable without crashing.

---

## 7. Device Test Results (`e3918821`)

- **Formatting & Tests (host):**
  - `dart format --output=none --set-exit-if-changed lib test` → Exit `0` (`Formatted 59 files (0 changed)`)
  - `flutter test` → Exit `0` (**38/38 passed**)
- **Physical Device Run (`23021RAAEG` / `e3918821`):**
  - `flutter build apk --debug --dart-define-from-file=.env` → Exit `0` (`70.0s`)
  - `adb -s e3918821 install --no-streaming -r -d build\app\outputs\flutter-apk\app-debug.apk` → `Success` (`1.955s`)
  - `am start -S -W -n com.example.nexvolt/.MainActivity` → `Status: ok`, `LaunchState: COLD`, `TotalTime: 7064ms`, `0` crashes
  - **Captured Diagnostics:**
    - `FirebaseApp: Device unlocked: initializing all Firebase APIs for app [DEFAULT]`
    - `[FirestoreDiagnostic] status=timeout code=timeout retryable=true` (attempt 1)
    - `W Firestore: Status{code=NOT_FOUND, description=The database (default) does not exist for project gen-lang-client-0519574921 ...}`
    - `[FirestoreDiagnostic] status=network-unavailable code=unavailable retryable=true` (attempt 2, after `OnlineStateTracker` entered offline mode on `NOT_FOUND`)
    - `[FirestoreBootstrap] probeFailed attempt=2 ...` → exited cleanly without blocking UI.

---

## 8. Remaining Limitations

1. **Create `(default)` Cloud Firestore database:** Visit `https://console.cloud.google.com/datastore/setup?project=gen-lang-client-0519574921` (or Firebase Console → Firestore Database → Create database) to provision `(default)` Firestore.
2. **Deploy least-privilege Security Rules:** Configure Firestore rules for `nexvolt-db` before running live authenticated reads/writes.
3. **`.firebaserc` alignment:** Update `.firebaserc` from `nexvolt-493704` to `gen-lang-client-0519574921` once confirmed.
4. **Live read/write verification:** Re-run on `e3918821` after provisioning `(default)` Firestore to confirm `[FirestoreDiagnostic] status=ok` and end-to-end authenticated read/write.
