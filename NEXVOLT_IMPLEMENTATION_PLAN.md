# NexVolt Implementation Plan

This plan translates the findings in [NEXVOLT_PROJECT_AUDIT.md](file:///d:/Nexvpot/NexVolt/NEXVOLT_PROJECT_AUDIT.md) into a dependency-ordered roadmap to bring NexVolt from a mixed prototype/partial-persistence state to production readiness.

---

## Phase 0: Repository Hygiene & Dead-Code Cleanup — COMPLETED

**Goal:** Eliminate broken imports, duplicate stubs, and stale artifacts so `flutter analyze` and developer navigation reflect only active code.

- Removed orphaned `lib/providers/`, `lib/garage/`, top-level `"Coming Soon"` stubs, `lib/widgets/shared_widgets.dart`, `lib/widgets/date_selector.dart`, `lib/widgets/status_badge.dart`, `lib/screens/profile/account_screnn.dart`, and `lib/screens/account/charging_active_screen.dart`.
- Fixed broken `/vehicles/add` navigation in `GarageScreen` -> `/vehicle-setup`.
- `AppRouter` (`lib/routes/app_router.dart`) verified against all `context.go`/`context.push` targets, including `/notifications`, `/charging`, `/stations/:id`, `/reserve-slot`, `/booking`, `/payment`, and `/booking-success`.

---

## Phase 1: Firestore Persistence & Data Layer Unification — COMPLETED

**Goal:** Replace in-memory-only lists in `AppRepository` (`lib/core/services/firestore_service.dart`) with real Firestore-backed streams and writes, scoped by `users/{uid}` and secured by `firestore.rules`.

- Implemented Firestore persistence and streams in `AppRepository` for `/stations/{stationId}` and `users/{uid}/...` subcollections: `vehicles`, `favorites`, `bookings`, `chargingSessions`, `trips`, `paymentMethods`, and `notifications`.
- Replaced `isCurrentUserAdmin() => true` with Firebase ID-token custom-claim verification (`admin == true`) and `refreshAdminClaims()`.

---

## Phase 2: Complete Core Domain Flows

**Goal:** Replace heuristic/hardcoded logic in active screens with real domain services.

1. **Trip Planner Integration (`PlanTripScreen` & `TripPlannerScreen`):**
   - Wire `PlanTripScreen` to:
     1. `LocationService.geocodeAddress()` for origin/destination coordinates.
     2. `DirectionsService.getRoute()` (with `LocationService.calculateRoute()` fallback) for real `distanceKm` and `estimatedDurationMinutes`.
     3. `TripCalculationService.calculateBattery()` & `recommendStation()` using the user's active `VehicleModel` from `AppRepository.watchVehicles()`.
   - Persist full `TripPlanModel` / `TripModel` (with coordinates, distance, duration, recommended stop) to Firestore.
2. **Station Details & Slot Reservation (`StationDetailsScreen` & `ReserveSlotScreen`):**
   - Replace hardcoded static `ports` in `StationDetailsScreen` with charger port data from `StationModel` / `/stations/{id}/chargers`.
   - Pass the selected `StationModel` (and charger/connector type) to `/reserve-slot` via `GoRouter` `extra` or query/path parameters instead of defaulting to `'NexVolt Charging Hub'`.
   - Validate slot availability before creating a booking.
3. **Real QR Check-In (`QrScannerScreen`):**
   - Add `mobile_scanner` to `pubspec.yaml` (with web/desktop fallback input for testing) to scan station/connector QR payloads and validate against the user's active booking or `/stations/{id}`.
4. **Weather Metric Consistency:**
   - Update `WeatherService` to request `metric` / `celsius` directly from OpenWeatherMap and Open-Meteo instead of fetching Fahrenheit and converting in `WeatherScreen`.

**Acceptance Criteria:** Trip planning calculates real distance/SOC/station stops; station details and reservations reflect real station/port data; QR scanner decodes station IDs.

---

## Phase 3: External Integrations (Payments, OCPP, CI Config)

**Goal:** Replace remaining simulated/static screens with production integrations.

1. **Payment Gateway (`PaymentScreen`):**
   - Integrate a payment provider (e.g., PayHere for Sri Lanka LKR or Stripe) with a backend Cloud Function to create payment intents and verify webhooks.
   - Replace static `'LKR 41.50'` with dynamic booking/charging amounts and transition booking status (`pending_payment` -> `reserved` / `paid`) only on verified callback.
2. **OCPP / Live Charging Session (`ChargingProgressScreen` & `ChargingCompleteScreen`):**
   - Build a backend OCPP 1.6J/2.0.1 bridge (Cloud Functions + WebSocket/Firestore session mirror) that streams real `energyKwh`, `powerKw`, `socPercent`, and `costLkr` to `users/{uid}/chargingSessions/{sessionId}`.
   - Replace `_boost()` simulation and hardcoded completion totals (`14.2 kWh`, `LKR 966`, `42 minutes`) with live Firestore stream data and a real `RemoteStopTransaction` command.
3. **Environment & Secret Management:**
   - Document and enforce `--dart-define=MAPS_API_KEY=...` and `--dart-define=WEATHER_API_KEY=...` in CI/CD build scripts.
   - Add user-facing guidance when `AppConfig.fallbackLatitude == 0.0` (location permission denied) instead of centering at `(0, 0)` in the Gulf of Guinea.

**Acceptance Criteria:** End-to-end Reserve -> Pay -> QR Check-In -> Live Charge -> Receipt flow works against backend services without mock values.

---

## Phase 4: Full Localization (`en` / `si` / `ta`) & Test Expansion

**Goal:** Deliver complete trilingual support and regression coverage.

1. **Expand `AppStrings` (`lib/core/constants/app_strings.dart`):**
   - Add `en`/`si`/`ta` keys for: Home Dashboard, Weather, Stations/Map/Station Details, Booking/Reserve/Payment/History, Charging/QR, Trip Planner/History, Garage, Profile/Settings/Favorites, Router 404, and Session Timeout toast.
2. **Migrate All Active Screens:**
   - Replace all hardcoded English `Text(...)` / `labelText` / `hintText` / `ShadToast` strings in active screens with `AppStrings.of(context)`.
   - Start with the auth/onboarding screens that already have keys in `AppStrings` (`welcome_screen.dart`, `language_screen.dart`, `register_page.dart`, `verification_screen.dart`, `otp_screen.dart`, `auth_check_screen.dart`, `vehicle_details_add.dart`).
3. **Expand Test Suite (`test/`):**
   - Add unit tests for `TripCalculationService` (currently untested in `test/`).
   - Add widget tests for `AppStrings` switching (`en` -> `si` -> `ta`) on Home, Stations, Planner, Garage, and Profile screens.
   - Add tests for `ReserveSlotScreen` -> `BookingScreen` -> `PaymentScreen` state transitions using mocked/local `AppRepository`.

**Acceptance Criteria:** Switching locale between English, Sinhala, and Tamil updates all visible UI copy across every tab and flow; all unit and widget tests pass.
