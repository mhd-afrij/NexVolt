# NexVolt Project & Architecture Audit

**Repository:** `d:\Nexvpot\NexVolt`  
**Audit Scope:** `pubspec.yaml`, `lib/core/`, `lib/models/`, `lib/screens/`, `lib/widgets/`, `lib/routes/`, `backend/`, and `test/`  
**Status:** Updated post-Phase 4 integration & cleanup.

---

## Executive Summary

NexVolt has a cohesive application shell (`lib/main.dart`, `lib/app.dart`, `lib/routes/app_router.dart`), a unified glass design system (`lib/core/theme/`, `lib/widgets/nexvolt_ui.dart`, `lib/widgets/glass_components.dart`), working Firebase Auth / Google Sign-In / Phone OTP, working location/geocoding/weather/directions services, and a passing automated test suite.

Recent integration and cleanup resolved the earlier architectural fragmentation:
1. **Firestore persistence in `AppRepository` (`lib/core/services/firestore_service.dart`):** `vehicles`, `chargingSessions`, `bookings`, `trips`, `paymentMethods`, `notifications`, and `favorites` now persist under `users/{uid}/...` (with local fallback when Firebase is uninitialized). `isCurrentUserAdmin()` now verifies Firebase ID token custom claims (`claims?['admin'] == true`) instead of returning `true`.
2. **Dead-code & duplicate cleanup:** Removed orphaned `lib/providers/`, `lib/garage/`, top-level `"Coming Soon"` stubs, `lib/widgets/shared_widgets.dart`, `lib/widgets/date_selector.dart`, `lib/widgets/status_badge.dart`, `lib/screens/profile/account_screnn.dart`, and `lib/screens/account/charging_active_screen.dart`.
3. **Route & flow wiring:** `AppRouter` (`lib/routes/app_router.dart`) wires `/notifications` (`NotificationScreen`), `/charging` (`ChargingProgressScreen(repository: repository)`), and `extra` arguments for `/stations/:id`, `/reserve-slot`, `/booking`, `/payment`, and `/booking-success`.
4. **Remaining gaps:** Payment SDK, camera QR decoding, and OCPP live charging telemetry remain simulated/UI-only; `backend/server.js` exposes unauthenticated `/api/*` and `/admin/*` routes for local JSON data; `AppStrings` (`en`/`si`/`ta`) is only wired into `login_page.dart`.

---

## 1. Feature Implementation Status Matrix

### 1.1 Existing & Working Features
| Feature | Key Files | Evidence |
| :--- | :--- | :--- |
| **App Bootstrap & Offline Resilience** | `lib/main.dart`, `lib/app.dart` | `Firebase.initializeApp` with 4s timeout; falls back to local mode with `startupWarning` banner in `NexvoltApp`. |
| **Session Timeout & Lifecycle** | `lib/core/services/session_timeout_service.dart`, `lib/app.dart` | 15-minute inactivity timer reset on pointer events; `WidgetsBindingObserver.didChangeAppLifecycleState` checks expiration on resume, signs out, and redirects to `/login`. |
| **Routing & Auth Guard** | `lib/routes/app_router.dart` | `GoRouter` with `_publicRoutes`, `ShellRoute` (5 tabs: `/home`, `/stations`, `/planner`, `/garage`, `/account`), and auth redirect guard. |
| **Theme & Locale Switching** | `lib/core/theme/app_settings_controller.dart`, `lib/screens/profile/profile_screen.dart` | Live switching of `ThemeMode` (light/dark/system) and `Locale` (`en`, `si`, `ta`) via `AppSettingsScope`. |
| **Authentication (Email, Google, Phone OTP)** | `lib/core/services/local_auth_service.dart`, `lib/screens/auth/login_page.dart`, `register_page.dart`, `verification_screen.dart`, `otp_screen.dart` | Firebase Auth email/password, password reset, `GoogleSignIn` (popup on web, `GoogleSignIn.instance` on mobile), `verifyPhoneNumber` OTP, plus local fallback when Firebase is uninitialized. |
| **Onboarding & Vehicle Setup** | `lib/screens/splash/splash_screen.dart`, `auth/welcome_screen.dart`, `auth/language_screen.dart`, `auth/auth_check_screen.dart`, `vehicles/vehicle_details_add.dart` | Animated splash -> welcome -> language -> login/register -> `AuthCheckScreen` (checks `LocalAuthService.hasVehicle()` in `users/{uid}/vehicles`) -> `/vehicle-setup` or `/home`. |
| **Weather & Reverse Geocoding** | `lib/core/services/weather_service.dart`, `lib/screens/home/weather_screen.dart`, `lib/screens/home/home_screen.dart` | OpenWeatherMap (`WEATHER_API_KEY`) with Open-Meteo fallback, 5-min TTL cache (max 16 entries), Fahrenheit-to-Celsius display conversion. |
| **Live Map & Directions** | `lib/screens/station/map_screen.dart`, `lib/core/services/location_service.dart`, `lib/core/services/directions_service.dart` | `Geolocator.getPositionStream`, non-web `ClusterManager`, station search + `geocoding` address lookup, Google Directions API polyline with 20-route cache & Haversine fallback, external Google Maps launch. |
| **Design System & Widgets** | `lib/core/theme/`, `lib/widgets/nexvolt_ui.dart`, `glass_components.dart`, `shad_feedback.dart` | Consistent tokens (`AppSpacing`, `AppRadius`, `AppShadows`), responsive `NavigationBar`/`NavigationRail` in `HomeScreen`, toast/dialog helpers. |
| **Automated Tests** | `test/models/models_test.dart`, `test/core/config_and_services_test.dart`, `test/widgets/screens_and_navigation_test.dart`, `test/widget_test.dart` | 38 tests passing (`flutter test --no-pub`). |

### 1.2 Partially Implemented Features
| Feature | Key Files | Gaps & Evidence |
| :--- | :--- | :--- |
| **Firestore Data Layer (`AppRepository`)** | `lib/core/services/firestore_service.dart` | **Implemented.** Persists `vehicles`, `chargingSessions`, `bookings`, `trips`, `paymentMethods`, `notifications`, and `favorites` under `users/{uid}/...` and `/stations/{stationId}`. `isCurrentUserAdmin()` verifies Firebase Auth ID token custom claim `admin == true`. |
| **Station List & Station Details** | `lib/screens/station/station_list_screen.dart`, `lib/screens/station/station_details_screen.dart` | `AppRouter` `/stations/:id` passes `extra?['station']`. Favorites persist via `toggleFavoriteStation()` in `users/{uid}/favorites`. Admin availability updates check `isCurrentUserAdmin()` and persist to `/stations/{stationId}`. |
| **Notifications** | `lib/screens/profile/notification_screen.dart` | Wired at `/notifications` via `AppRouter` and `AppRepository.watchNotifications()`. |
| **Slot Reservation & Bookings** | `lib/screens/station/reserve_slot_screen.dart`, `lib/screens/booking/booking_screen.dart`, `booking_history_screen.dart` | Uses in-memory `_bookings` in `AppRepository` (lost on restart); hardcoded `LKR 350` slot fee; no charger/time-slot conflict validation. |
| **Trip Planner** | `lib/screens/planner/trip_planner_screen.dart`, `plan_trip_screen.dart`, `trip_history_screen.dart` | `PlanTripScreen._calculate()` uses a naive `battery <= 50` rule and saves `0` coordinates/distance/duration to in-memory `_tripPlans`. Real `TripCalculationService` (`lib/core/services/trip_calculation_service.dart`) and `FirestoreTripService` (`lib/core/services/firestore_trip_service.dart`) exist but are **not wired** to `PlanTripScreen`. |
| **Garage & Vehicles** | `lib/screens/garage/garage_screen.dart` | Reads/updates in-memory `_vehicles` (battery edits and deletes are not persisted to Firestore). **Broken route:** `'Add Vehicle'` calls `context.push('/vehicles/add')` (line 84), which is not defined in `AppRouter` (router defines `/vehicle-setup`). |
| **Favorites & Activity** | `lib/screens/profile/favorites_screen.dart` | Reads empty in-memory `_stations` and `_activity`; AppBar `+` button logs a hardcoded `'Tesla Station', 14.2 kWh` entry. |

### 1.3 UI-Only / Mock / Placeholder Features
| Feature | Key Files | Evidence |
| :--- | :--- | :--- |
| **Payment Checkout** | `lib/screens/booking/payment_screen.dart` | Static `'LKR 41.50'` card, 3 `ChoiceChip`s (`Card`, `Mobile Wallet`, `Cash at Station`), button navigates directly to `/booking-success` without payment processing or booking update. |
| **QR Code Scanner** | `lib/screens/charging/qr_scanner_screen.dart` | Static `Icons.qr_code_scanner` icon and `'Simulate QR Scan'` button navigating to `/charging`. No camera or QR decoding package in `pubspec.yaml`. |
| **Live Charging Progress** | `lib/screens/charging/charging_progress_screen.dart` | Hardcoded `_progress = 0.56`; `'Refresh Progress'` increments by `0.1`; energy (`percentage * 0.155 kWh`) and cost (`percentage * 12 LKR`) are synthetic; `'Stop Charging'` does not record a session. |
| **Charging Complete Summary** | `lib/screens/charging/charging_complete_screen.dart` | Hardcoded static values: `'14.2 kWh'`, `'LKR 966'`, `'42 minutes'`. |
| **Booking Success** | `lib/screens/booking/booking_success_screen.dart` | Static confirmation screen linking to `/scan` or `/home`. |
| **Top-Level "Coming Soon" Stubs** | `lib/screens/home_screen.dart`, `booking_screen.dart`, `garage_screen.dart`, `planner_screen.dart`, `notification_screen.dart` | 12–14 line `Scaffold` widgets displaying `"... - Coming Soon"`. Unreferenced by `AppRouter`. |

### 1.4 Orphaned / Broken Code & Repository Junk
- **Broken `lib/providers/`:**
  - `account_provider.dart` imports `package:image_picker/image_picker.dart`, `package:uuid/uuid.dart`, and non-existent `../../data/models/...` & `../../data/repositories/account_repository.dart`.
  - `booking_provider.dart` imports non-existent `../../data/models/...` & `../../data/repositories/booking_repository.dart`.
  - `charger_provider.dart` imports non-existent `package:nextvolitemp/trip_planner/models/charger_model.dart`.
  - `trip_provider.dart` imports `package:uuid/uuid.dart`, non-existent `../repositories/trip_repository.dart`, `../services/maps_service.dart`, and `Open Charge Map` (`_ocmApiKey = ''`).
  - None of these providers are registered in `lib/app.dart` (`provider` is not in `pubspec.yaml`).
- **Broken `lib/garage/`:**
  - `lib/garage/viewmodels/garage_providers.dart` imports `package:flutter_riverpod/flutter_riverpod.dart` (not in `pubspec.yaml`).
  - `lib/garage/services/garage_repository.dart` queries top-level Firestore collections (`vehicles`, `timelineEvents`, `distanceLogs`, `maintenance`) instead of `users/{uid}/...`. Unreferenced by `AppRouter`.
- **Unused Models (`0` or `1` internal refs):** `booking_slot_model.dart` (31 bytes), `payment_model.dart`, `support_ticket_model.dart`, `charging_activity_model.dart`, `trip_model.dart` (only used by `FirestoreTripService`).
- **Stale/Junk Files:** `lib/screens/pubspec.yaml`, `lib/screens/pubspec.lock`, `lib/providers/temp` (2 bytes), `lib/screens/account/temp` (2 bytes), `lib/screens/profile/account_screnn.dart` (2 bytes).

---

## 2. Duplicate Screens & Services

### 2.1 Duplicate Screens in `lib/screens/`
| Domain | Active (Routed by `AppRouter` / `HomeScreen`) | Duplicate / Stub / Orphaned Files |
| :--- | :--- | :--- |
| **Home** | `screens/home/home_screen.dart` | `screens/home_screen.dart` ("Coming Soon" stub) |
| **Auth / Login** | `screens/auth/login_page.dart` | `screens/login_screen.dart` (0 refs) |
| **Garage** | `screens/garage/garage_screen.dart` | `screens/garage_screen.dart` ("Coming Soon" stub); `lib/garage/screens/*` (unwired Riverpod screens) |
| **Planner** | `screens/planner/trip_planner_screen.dart`, `plan_trip_screen.dart`, `trip_history_screen.dart` | `screens/planner_screen.dart` ("Coming Soon" stub); `screens/planner/saved_trip_details_screen.dart` & `trip_result_screen.dart` (0 refs, depend on broken `TripProvider`) |
| **Booking** | `screens/booking/booking_screen.dart`, `booking_history_screen.dart`, `booking_success_screen.dart`, `payment_screen.dart` | `screens/booking_screen.dart` ("Coming Soon" stub); `screens/payment_screen.dart` (41KB, unwired); `screens/booking/booking_details_screen.dart`, `booking_selection_screen.dart`, `booking_summary_screen.dart`, `charging_progress_screen.dart`, `qr_checkin_screen.dart`, `reschedule_booking_screen.dart`, `reserve_slot_screen.dart`, `review_booking_screen.dart` (depend on broken `BookingProvider`) |
| **Station Reserve** | `screens/station/reserve_slot_screen.dart` | `screens/booking/reserve_slot_screen.dart` |
| **Charging** | `screens/charging/charging_progress_screen.dart`, `charging_complete_screen.dart`, `qr_scanner_screen.dart` | `screens/charging_screen.dart` (0 refs); `screens/booking/charging_progress_screen.dart`; `screens/account/charging_active_screen.dart`, `charging_activity_screen.dart`, `qr_scanner_screen.dart` |
| **Profile / Account** | `screens/profile/profile_screen.dart`, `favorites_screen.dart` | `screens/profile_screen.dart`, `account_screen.dart`, `edit_profile_screen.dart`, `favorites_screen.dart`, `app_settings_screen.dart`, `notifications_screen.dart`, `notification_screen.dart`; `screens/account/app_settings_screen.dart`, `my_vehicles_screen.dart`, `add_edit_vehicle_screen.dart`; `screens/profile/account_screnn.dart` (2B) |

### 2.2 Duplicate Services
| Capability | Active Service | Duplicate / Broken Service |
| :--- | :--- | :--- |
| **Directions & Geocoding** | `lib/core/services/directions_service.dart` + `location_service.dart` | `lib/core/services/map_service.dart` (`MapsService` imports missing `flutter_polyline_points` package; only referenced by broken `TripProvider`). Also `location_service.dart` reimplements trig helpers (`_sin`, `_cos`, `_sqrt`, `_atan2`) instead of using `dart:math`. |
| **Firestore Data Access** | `lib/core/services/firestore_service.dart` (`AppRepository`) | `lib/core/services/firestore_trip_service.dart` (`FirestoreTripService`, unused by UI) and `lib/garage/services/garage_repository.dart` (`GarageRepository`, unused by UI). |

---

## 3. Hardcoded Strings Missing from `AppStrings` (`en`/`si`/`ta`)

`AppStrings` (`lib/core/constants/app_strings.dart`, 420 lines) defines localized getters for App, Language Selection, Welcome, Login, Register, Verification/OTP, Vehicle Setup, Home Nav/Sign-Out, AuthCheck, and General errors.

**Critical Finding:** A codebase search shows `AppStrings` is **only imported and used in `lib/screens/auth/login_page.dart`**. Every other screen uses hardcoded English literals.

### Missing Localization Coverage by Screen/Module
1. **Auth & Onboarding (keys exist in `AppStrings`, but screens don't use them):**
   - `language_screen.dart` (`'Select Language'`, `'Choose your preferred language for NexVolt.'`)
   - `welcome_screen.dart`, `register_page.dart`, `verification_screen.dart` (`'Phone Verification'`, `'Sri Lanka'`, `'India'`, `'USA'`), `otp_screen.dart` (`'Please enter the 6-digit OTP.'`, `'Phone number verified successfully!'`), `vehicle_details_add.dart`.
2. **App Shell & Router (no keys in `AppStrings`):**
   - `lib/app.dart`: `'Your session expired after 15 minutes. Please sign in again.'`
   - `lib/main.dart`: `'Firebase initialization failed. Running in local mode.'`, `'Startup failed. Running in local mode.'`
   - `lib/routes/app_router.dart`: `'404'`, `'Page not found: ...'`, `'Go Home'`
   - `lib/screens/home/home_screen.dart`: Bottom nav/rail labels (`'Home'`, `'Stations'`, `'Planner'`, `'Garage'`, `'Account'`), dashboard greetings, weather/vehicle/station cards.
3. **Stations & Map (no keys in `AppStrings`):**
   - `station_list_screen.dart`: `'Charging Stations'`, `'Map'`, `'Search stations by name or address'`, `'All stations'`, `'Available now'`, `'Unable to load stations'`.
   - `station_details_screen.dart`: `'Overview'`, `'View'`, `'Reserve'`, `'Reviews'`, `'Update Availability'`, `'Available slots'`, `'Total slots'`.
   - `map_screen.dart`: Search hints, navigation/route error messages, offline map fallback text.
4. **Booking, Payment & Charging (no keys in `AppStrings`):**
   - `reserve_slot_screen.dart`: `'Reserve Slot'`, `'Estimated slot fee: LKR 350'`, `'Confirm Reservation'`, `'Reserving...'`.
   - `booking_screen.dart`, `booking_history_screen.dart`, `booking_success_screen.dart`: `'Booking'`, `'Upcoming'`, `'History'`, `'No upcoming bookings'`, `'Booking Confirmed'`, `'Scan QR to Start'`.
   - `payment_screen.dart`: `'Payment'`, `'Booking Amount'`, `'Card'`, `'Mobile Wallet'`, `'Cash at Station'`, `'Confirm Payment'`.
   - `qr_scanner_screen.dart`, `charging_progress_screen.dart`, `charging_complete_screen.dart`: `'QR Scanner'`, `'Simulate QR Scan'`, `'Charging Session'`, `'Refresh Progress'`, `'Stop Charging'`, `'Charging Complete'`, `'Session Finished Successfully'`.
5. **Planner, Garage, Weather & Profile (no keys in `AppStrings`):**
   - `trip_planner_screen.dart`, `plan_trip_screen.dart`, `trip_history_screen.dart`: `'Trip Planner'`, `'Plan New Trip'`, `'Trip History'`, `'Calculate Route'`.
   - `garage_screen.dart`: `'Garage'`, `'Add Vehicle'`, `'No vehicles found'`, `'Battery % (0-100)'`.
   - `weather_screen.dart`: `'Weather & Location'`, `'Update Weather'`, `'Search Address'`, `'Use My Location'`, `'Address lookup failed.'`.
   - `profile_screen.dart`, `favorites_screen.dart`: `'Profile & Settings'`, `'Account Details'`, `'Appearance'`, `'Light'`, `'Dark'`, `'System'`, `'Activity & Shortcuts'`, `'Favorite Charging'`.

---

## 4. External Integrations Audit

| Integration | Packages / Endpoints | Current Implementation Status | Key Risks / Gaps |
| :--- | :--- | :--- | :--- |
| **Google Maps** | `google_maps_flutter: 2.14.2`, `url_launcher: ^6.2.4`, `AppConfig.mapsApiKey` (`MAPS_API_KEY`) | **Implemented** in `home_screen.dart` (preview) and `map_screen.dart` (full-screen with dark style & non-web `ClusterManager`). External Maps launch in `station_details_screen.dart`. Web guard via `ENABLE_WEB_MAPS` & `map_availability*.dart`. | `MAPS_API_KEY` defaults to `''`; Directions API returns `null` when empty. `map_service.dart` is broken/duplicate. |
| **Geolocator** | `geolocator: ^14.0.2` | **Implemented** in `location_service.dart` (`getCurrentLocation`) and `map_screen.dart` (`getPositionStream`, `distanceBetween`). | Permission denial falls back silently to `0.0, 0.0` (`AppConfig.fallbackLatitude/Longitude`). |
| **Geocoding** | `geocoding: ^4.0.0`, `http` (`api.bigdatacloud.net/data/reverse-geocode-client`) | **Implemented** in `location_service.dart` (`geocodeAddress`, `readableName` with BigDataCloud HTTP fallback for Flutter Web). | Unauthenticated third-party BigDataCloud endpoint; no rate-limit/error telemetry. |
| **Weather** | `http` (`api.openweathermap.org/data/2.5/weather`, `api.open-meteo.com/v1/forecast`), `AppConfig.weatherApiKey` | **Implemented** in `weather_service.dart` with 5-min TTL cache and Open-Meteo fallback when `WEATHER_API_KEY` is empty. | Requests `imperial` / `fahrenheit` and converts to Celsius in `weather_screen.dart`; should standardize on metric. |
| **OCPP / Charging** | None | **Not implemented.** `qr_scanner_screen.dart`, `charging_progress_screen.dart`, and `charging_complete_screen.dart` are static/simulated UI. | Requires backend OCPP 1.6J/2.0.1 gateway (e.g., Cloud Functions + WebSocket/MQTT) and `mobile_scanner` for real QR check-in. |
| **Payments** | None | **Not implemented.** `booking/payment_screen.dart` is static UI (`LKR 41.50`). | Requires payment gateway SDK (e.g., PayHere for Sri Lanka / Stripe) + server-side webhook verification before confirming bookings. |
| **Firebase & Google Sign-In** | `firebase_core: ^5.3.0`, `firebase_auth: ^7.2.0`, `cloud_firestore: ^7.3.0`, `google_sign_in: ^7.2.0` | **Partially implemented.** Auth + user profile/primary vehicle work; stations, bookings, trips, favorites, and charging sessions do not sync to Firestore in `AppRepository`. | `AppRepository.isCurrentUserAdmin()` returns `true` unconditionally; `GarageRepository` targets unauthenticated top-level collections. |
