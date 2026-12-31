# NexVolt Firebase Architecture

**Project:** `nexvolt-d1e0c` (`nexvolt-d1e0c.firebaseapp.com`, `nexvolt-d1e0c.firebasestorage.app`)
**Platforms Configured:** Web & Android (`lib/firebase_options.dart`, `android/app/google-services.json`)

---

## 1. Initialization & Configuration

- **Bootstrap (`lib/main.dart`)**:
  - Calls `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` with a 4-second timeout.
  - On failure/timeout, sets a startup warning and continues in local-cache mode (`AppRepository(useRemoteDb: true)` gracefully falls back when `Firebase.apps.isEmpty`).
- **Platform Options (`lib/firebase_options.dart`)**:
  - **Web**: `projectId: nexvolt-d1e0c`, `appId: 1:930823775213:web:f68da4e2bfd06070193de4`, `authDomain: nexvolt-d1e0c.firebaseapp.com`.
  - **Android**: `projectId: nexvolt-d1e0c`, `appId: 1:930823775213:android:b4eef9d5edcdff13193de4`, package `com.nexvolt.app` (`android/app/build.gradle.kts`).
  - iOS, macOS, Windows, and Linux are not configured (`UnsupportedError`).
- **Firebase CLI (`firebase.json`)**:
  - `firestore.rules` -> `"firestore.rules"`
  - `hosting.public` -> `"build/web"`, SPA rewrite `** -> /index.html`, no-cache headers on `index.html`, `flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json`.

---

## 2. Authentication & Session Architecture

```
FirebaseAuth.instance
  ├── Email/Password (register, signIn, sendPasswordResetEmail)
  ├── Phone OTP (verifyPhoneNumber -> PhoneAuthProvider.credential)
  └── Google Sign-In (signInWithPopup on Web; GoogleSignIn.instance -> idToken on Android)
         │
         ▼
LocalAuthService (lib/core/services/local_auth_service.dart)
  ├── authStateNotifier (ValueNotifier<bool>) -> drives GoRouter refreshListenable
  ├── restoreSession() -> Persistence.LOCAL (Web) + authStateChanges().first (1.5s timeout)
  └── attachSessionTimeout(SessionTimeoutService)
         │
         ▼
SessionTimeoutService (lib/core/services/session_timeout_service.dart)
  ├── 15-minute inactivity countdown (reset on pointer down/signal in NexvoltApp)
  ├── checkExpiration() on AppLifecycleState.resumed
  └── onSessionExpired -> LocalAuthService.signOut() + AppRepository.clearUserCache() + /login
```

---

## 3. Firestore Schema & Collection Topology

### 3.1 Security Rule Boundaries (`firestore.rules`)

| Path Pattern | Read | Write | Notes |
|---|---|---|---|
| `/users/{userId}/{document=**}` | `auth != null && auth.uid == userId` | `auth != null && auth.uid == userId` | Covers user profile and all user-scoped subcollections |
| `/stations/{stationId}` | `true` (public) | `auth != null && auth.token.admin == true` | Public station catalog; admin custom-claim required for writes |
| Any other top-level path | Denied (implicit) | Denied (implicit) | Unmatched paths are blocked by Firestore |

### 3.2 Domain Collections & Models

| Logical Domain | Firestore Path (Current / Target) | Dart Model / Service | Key Fields | Persistence Status |
|---|---|---|---|---|
| **Users** | `/users/{uid}` | `UserProfileModel` (`lib/models/user_profile_model.dart`), `AppRepository` (`lib/core/services/firestore_service.dart`) | `uid`, `name`, `firstName`, `lastName`, `email`, `homeCity`, `updatedAt` (model also defines `phone`, `profileImageUrl`, `language`, `themeMode`, `membershipType`, `notificationsEnabled`, `autoReloadEnabled`, `createdAt`) | **Active in Firestore** (`seedDefaults`, `updateProfile`, `payment_screen.dart` wallet reads/writes) |
| **Vehicles** | `/users/{uid}/vehicles/primary` (also legacy top-level `/vehicles` in `GarageRepository`) | `VehicleModel` (`lib/models/vehicle_model.dart`), `AppRepository`, `LocalAuthService.hasVehicle()` | `uid`, `vehicle`, `vehicleType`, `brand`, `model`, `plate`, `batteryPercent`, `batteryVoltage`, `connectorType`, `updatedAt` | **Active in Firestore** (`AppRepository.addVehicle`, `LocalAuthService.hasVehicle`); `GarageRepository` top-level `vehicles` is blocked by rules |
| **Trips** | `/users/{uid}/trips/{tripId}` | `TripModel` (`lib/models/trip_model.dart`), `FirestoreTripService` (`lib/core/services/firestore_trip_service.dart`) | `startLocation`, `destination`, `tripDate`, `distanceKm`, `estimatedDurationMinutes`, `batteryStart`, `estimatedBatteryRequired`, `status`, `chargingStops`, `vehicleId`, `vehicleDisplayName`, `createdAt`, `updatedAt` | **Active in Firestore** (full CRUD + stream via `FirestoreTripService`) |
| **Payment Methods** | `/users/{uid}/paymentMethods/{methodId}` | `PaymentMethodModel`, `payment_screen.dart` | Card/method metadata | **Active in Firestore** (`payment_screen.dart`) |
| **Stations** | `/stations/{stationId}` | `StationModel` (`lib/models/station_model.dart`), `AppRepository` | `name`, `address`, `distanceKm`, `latitude`, `longitude`, `availableSlots`, `totalSlots`, `status` | **Rule-protected**; `AppRepository.watchStations()` / `updateStationAvailability()` currently operate in-memory |
| **Favorites** | `/users/{uid}/favorites/{favoriteId}` (recommended) | `FavoriteStationModel` (`lib/models/favorite_station_model.dart`) | `favoriteId`, `userId`, `stationId`, `stationName`, `createdAt` | **Model defined**; not yet wired to Firestore in `AppRepository` |
| **Bookings** | `/users/{uid}/bookings/{bookingId}` (recommended) | `BookingModel` (`lib/models/booking_model.dart`), `AppRepository` | `id`, `stationName`, `scheduledAt`, `status` (`reserved`/`completed`/`cancelled`), `amountLkr`, `energyKwh` | **In-memory** in `AppRepository` (`createBooking`, `watchBookings`) |
| **Charging Sessions** | `/users/{uid}/chargingSessions/{sessionId}` (recommended) | `ChargingSessionModel` (`lib/models/charging_session_model.dart`), `AppRepository` | `stationName`, `energyKwh`, `timestamp` | **In-memory** in `AppRepository` (`addChargingActivity`, `watchChargingActivity`) |
| **Notifications** | `/users/{uid}/notifications/{notificationId}` (recommended) | `AppNotificationModel` (`lib/models/app_notification_model.dart`) | `notificationId`, `userId`, `title`, `message`, `type` (`session`/`payment`/`promo`/`system`), `isRead`, `createdAt` | **Model defined**; not yet wired to Firestore in `AppRepository` |

### 3.3 Legacy / Unmatched Collections to Reconcile
- `lib/garage/services/garage_repository.dart` queries top-level `vehicles`, `timelineEvents`, `distanceLogs`, and `maintenance`.
- `lib/providers/charger_provider.dart` queries top-level `chargers`.
- Because `firestore.rules` does not allow these top-level collections, they should either be nested under `/users/{uid}/...` (for user-owned garage telemetry) or consolidated into `/stations/{stationId}` (for public charger data).

---

## 4. Admin & Authorization Model

- **Server-Side Enforcement**: `firestore.rules` enforces `request.auth != null && request.auth.token.admin == true` on `/stations/{stationId}` writes.
- **Client-Side Check**: `AppRepository.isCurrentUserAdmin()` (`lib/core/services/firestore_service.dart:164`) currently returns `true` unconditionally and should be updated to inspect `FirebaseAuth.instance.currentUser?.getIdTokenResult()` for `claims?['admin'] == true`.


---

## Phase 2 Remediation Update (2026-12-30)

- **Admin Authorization (`570df0e`):** `AppRepository.isCurrentUserAdmin()` now verifies `IdTokenResult.claims['admin'] == true` and expiration/refresh, matching `firestore.rules` (`request.auth != null && request.auth.token.admin == true`).
- **Firestore Persistence (`2e2497b`):** `AppRepository` now reads and persists:
  - `/stations/{stationId}` (public read in `seedDefaults()`, admin-only write in `updateStationAvailability()`)
  - `/users/{uid}` (`updateProfile()`, `updateHomeLocation()`, `seedDefaults()`)
  - `/users/{uid}/vehicles` (`addVehicle()`, `updateVehicleBattery()`, `deleteVehicle()`, `seedDefaults()`)
  - `/users/{uid}/chargingSessions` (`addChargingActivity()`, `seedDefaults()`)
  - `/users/{uid}/bookings/{bookingId}` (`createBooking()` with 5-minute duplicate-reservation guard, `seedDefaults()`)
  - `/users/{uid}/trips/{tripId}` (`saveTripPlan()` deduplicated by `tripId`, `seedDefaults()`)
- **Orphaned Legacy Collections Removed (`2bc516d`):** Removed unimported `lib/garage/services/garage_repository.dart`, `lib/providers/charger_provider.dart`, and `lib/core/services/firestore_trip_service.dart`.
