# NexVolt EV Trip Planner, Station Finder & Charging Specification

## 1. Overview & Honest Data-Availability Model

NexVolt surfaces explicit data-availability badges (`DataAvailabilityState` in `lib/core/constants/data_availability.dart`, rendered via `DataAvailabilityBadge` in `lib/widgets/data_availability_badge.dart`) so users never confuse simulated or fallback data with live telemetry:

| State | Badge | Meaning |
| :--- | :--- | :--- |
| `DataAvailabilityState.live` | `LIVE` | Backed by a live network/Firestore/API response (e.g., Google Directions polyline, OpenWeather/Open-Meteo weather, Firestore station slot counts). |
| `DataAvailabilityState.estimated` | `ESTIMATED` | Computed client-side using physics/heuristic models (e.g., `TripCalculationService` energy/cost estimates, Haversine straight-line route fallback). |
| `DataAvailabilityState.unavailable` | `UNAVAILABLE` | Upstream feed or record is missing or not yet queried (e.g., uncalculated trip, missing weather feed, `StationDetailsScreen` opened without a `StationModel`). |
| `DataAvailabilityState.offline` | `OFFLINE` | Platform/network map rendering disabled (`enableMaps == false`) or local-only repository mode. |
| `DataAvailabilityState.demo` | `DEMO` | Simulated placeholder UI where hardware/backend integration is pending (e.g., QR scanner simulation, OCPP charging progress, sample port tariffs, simulated payment). |

---

## 2. 8-Step EV Trip Planner Flow

### Step-by-Step Lifecycle

1. **Entry & Saved Trips Hub (`TripPlannerScreen` — `/planner`)**:
   - Displays saved `TripPlanModel` records streamed from `AppRepository.watchTripPlans()`, plus navigation to `/plan-trip` and `/trip-history`.
2. **Origin, Destination & Starting SOC Input (`PlanTripScreen` — `/plan-trip`)**:
   - Captures origin (`From`), destination (`To`), and starting battery percentage (`0–100%`, clamped).
3. **Vehicle Selection & Garage Telemetry (`GarageScreen` — `/garage`)**:
   - `VehicleModel` provides `model`, `plate`, `batteryPercent`, `batteryVoltage`, and `connectorType`.
   - When battery capacity or consumption rate is not stored on the vehicle record, `TripCalculationService` uses documented defaults (`60.0 kWh` usable capacity, `16.5 kWh/100 km`) and marks the output `ESTIMATED`.
4. **Geocoding & Route Distance (`LocationService` & `DirectionsService`)**:
   - `LocationService.geocodeAddress` resolves addresses via `geocoding` (`locationFromAddress`) and `readableName` (with `api.bigdatacloud.net` reverse-geocode fallback on Web).
   - `DirectionsService.getRoute` calls Google Directions API (`maps.googleapis.com/maps/api/directions/json`) with an 8-second timeout, in-memory LRU cache (`_maxCachedRoutes = 20`), and in-flight deduplication.
   - If `AppConfig.mapsApiKey` is empty or the Directions call fails, `LocationService.calculateRoute` falls back to Haversine distance at `30 km/h` urban average (surfaced as `ESTIMATED`).
5. **Battery & Energy Calculation (`TripCalculationService.calculateBattery`)**:
   - **Total Distance**: `safeDistanceKm = max(0, distanceKm) + max(0, detourKm)`
   - **Energy Required (kWh)**: `energyRequiredKWh = safeDistanceKm * (consumptionKWhPer100Km / 100.0)`
   - **Available Energy (kWh)**: `availableEnergyKWh = batteryCapacityKWh * (clampedSoc / 100.0)`
   - **Remaining Energy (kWh)**: `remainingEnergyKWh = availableEnergyKWh - energyRequiredKWh`
   - **Remaining SOC (%)**: `remainingBatteryPercent = (remainingEnergyKWh / batteryCapacityKWh) * 100.0`
   - **Reserve Check**: `needsChargingStop = remainingBatteryPercent < reservePercent` (default `safetyReservePercent = 15.0%`).
   - **Recommended Stops**: `ceil((reservePercent - remainingBatteryPercent) / (80.0 - reservePercent))` when a stop is needed.
   - Validation: throws `ArgumentError` if `batteryCapacityKWh <= 0` or `consumptionKWhPer100Km <= 0`.
6. **Station Recommendation (`TripCalculationService.recommendStation`)**:
   - Computes route geographical midpoint `_midpoint(routeStart, routeEnd)`.
   - Filters `StationModel` entries: excludes `inactive`/`offline`/`maintenance` statuses, requires `availableSlots > 0`, and matches `preferredConnectorType` (case-insensitive) when `chargerTypesByStationId` is supplied.
   - Ranks remaining candidates by Haversine distance from the route midpoint and returns `RouteStationModel`.
7. **Charging Stop Duration, Detour & Cost Estimate (`TripCalculationService.estimateChargingStop`)**:
   - **Energy to Charge (kWh)**: `energyToChargeKWh = batteryCapacityKWh * ((targetSoc - currentSoc) / 100.0)` (default target `80.0%`).
   - **Charging Time (min)**: `ceil((energyToChargeKWh / (chargerPowerKw * chargingEfficiency)) * 60)` (defaults: `50.0 kW`, `0.90` efficiency).
   - **Estimated Cost (LKR)**: `energyToChargeKWh * tariffLkrPerKwh` (default `LKR 68.0/kWh`).
   - **Detour Energy (kWh)**: `max(0, detourKm) * (consumptionKWhPer100Km / 100.0)`.
8. **Persistence & History (`AppRepository` / `FirestoreTripService` & `TripHistoryScreen`)**:
   - `AppRepository.saveTripPlan` persists `TripPlanModel` locally or to Firestore; `FirestoreTripService` (`users/{uid}/trips`) supports CRUD and status transitions (`planned` → `active` → `completed` / `cancelled`).
   - Note: `lib/providers/trip_provider.dart`, `lib/screens/planner/trip_result_screen.dart`, and `lib/screens/planner/saved_trip_details_screen.dart` are legacy/unwired files not registered in `AppRouter`.

---

## 3. Station Finder & Map Explorer

- **List View (`StationListScreen` — `/stations`)**: Streams `StationModel` from `AppRepository.watchStations()`, supports text search (name/address) and `Available now` filtering.
- **Map View (`MapScreen` — `/map-explorer`)**:
  - Uses `GoogleMap` with dark map styling, native `ClusterManager` (disabled on Web), live GPS tracking via `Geolocator.getPositionStream` (`distanceFilter: 20m`), and station markers colored green (available) / red (unavailable).
  - Supports in-app route preview via `LocationService.getDirections` (`LIVE` badge) with Haversine fallback (`ESTIMATED` badge), and offline platform fallback (`OFFLINE` badge when `enableMaps == false`).
- **Station Details (`StationDetailsScreen` — `/stations/:id`)**:
  - Surfaces `LIVE` slot counts when `StationModel.hasAvailability` is true, `UNAVAILABLE` when station metadata is absent, and `DEMO` on the static sample port tariff cards (`CCS2`, `CHAdeMO`, `Type 2`) until OCPP port telemetry is connected.
  - Launches external Google Maps navigation via `AppConfig.googleMapsSearchUri`.
- **Slot Reservation (`ReserveSlotScreen` — `/reserve-slot`)**: Creates a `BookingModel` (`status: 'reserved'`) via `AppRepository.createBooking`.

---

## 4. Charging & Booking Lifecycle

1. **Reservation (`BookingScreen` — `/booking`)**: Splits `AppRepository.watchBookings()` into `Upcoming` (`status == 'reserved'`) and `History`.
2. **Checkout (`PaymentScreen` — `/payment` → `BookingSuccessScreen` — `/booking-success`)**: Currently simulated (`DEMO` badge); no live payment gateway SDK is wired.
3. **Check-in (`QrScannerScreen` — `/scan`)**: Currently simulated (`DEMO` badge) with `Simulate QR Scan` navigating to `/charging`.
4. **Active Session (`ChargingProgressScreen` — `/charging`)**: Displays `DEMO` badge and simulated SOC/kWh/LKR progression; no OCPP WebSocket/backend stream is connected.
5. **Completion (`ChargingCompleteScreen` — `/charging-complete`)**: Displays `DEMO` badge on sample receipt totals (`14.2 kWh`, `LKR 966`, `42 minutes`).

---

## 5. External API & Backend Requirements

| Integration | Current Status | Requirement for Production |
| :--- | :--- | :--- |
| **Google Maps & Directions API** | Implemented (`DirectionsService`, `MapScreen`); requires `--dart-define=MAPS_API_KEY=...` | Provision production `MAPS_API_KEY` with Directions API & Maps SDK enabled and platform restrictions. |
| **Geocoding & Geolocation** | Implemented (`LocationService` + `api.bigdatacloud.net` Web fallback) | Ensure Android/iOS location permissions and Web HTTPS origin. |
| **Weather API** | Implemented (`WeatherService`: OpenWeatherMap via `WEATHER_API_KEY`, automatic Open-Meteo fallback) | Optional `WEATHER_API_KEY` via `--dart-define` for higher rate limits. |
| **Firebase Auth & Firestore** | Implemented (`AppRepository`, `FirestoreTripService`) | Enforce `firestore.rules` (UID-isolated user subcollections, admin-only station writes). |
| **OCPP Charger Backend (1.6J / 2.0.1)** | Not connected (`DEMO` UI) | Backend service to stream real-time connector status, `StartTransaction`/`StopTransaction`, and meter values (kWh, kW, SOC) to Firestore/WebSockets. |
| **Payment Gateway** | Not connected (`DEMO` UI) | Integrate Sri Lankan/regional PSP (e.g., PayHere, Stripe) with server-side webhook verification before confirming bookings/receipts. |
