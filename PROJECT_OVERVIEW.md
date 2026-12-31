# NexVolt — EV Charging & Mobility Application

**NexVolt** is a Flutter + Firebase cross-platform (Android & Web) EV charging station discovery, route planning, vehicle management, and live charging companion built with a **Black Glass + Elegant White + Emerald Green Glow** design language.

---

## 1. Tech Stack & Dependencies

| Layer | Technology |
| --- | --- |
| **Framework** | Flutter (Dart `^3.10.7`, Material 3) |
| **Routing** | `go_router` (`^14.6.3`) with centralized auth guards & `ShellRoute` |
| **Authentication** | `firebase_auth` (`^7.2.0`), `google_sign_in` (`^7.2.0`) |
| **Database & Hosting** | `cloud_firestore` (`^7.3.0`), Firebase Hosting (`nexvolt-d1e0c`) |
| **Maps & Location** | `google_maps_flutter` (`2.14.2`), `geolocator` (`^14.0.2`), `geocoding` (`^4.0.0`) |
| **Typography** | `google_fonts` (`^8.0.2`, Manrope / Public Sans) |
| **Localization** | `flutter_localizations`, `intl` (`^0.20.2`) — English (`en`), Sinhala (`si`), Tamil (`ta`) |
| **Networking** | `http` (`^1.2.2`), `url_launcher` (`^6.2.4`) |

---

## 2. Design System ("Black Glass + Emerald Glow")

Defined in `lib/core/constants/app_colors.dart`, `lib/core/theme/app_tokens.dart`, `lib/core/theme/text_styles.dart`, and `lib/core/theme/app_theme.dart`:

- **Core Palette:**
  - `background`: `#050706`
  - `surface`: `#101713`
  - `elevated`: `#1B2921`
  - `primary`: `#00E676`
  - `accent`: `#39D98A`
  - `mint`: `#B6FFDC`
  - `white`: `#FFFFFF`
  - `secondaryText`: `#A3AEA7`
  - `mutedText`: `#6F7D74`
  - `border`: `#1FFFFFFF`
  - `error`: `#FF5B63`
  - `warning`: `#FFB84D`
- **Reusable UI & Feedback Components:**
  - `lib/widgets/glass_components.dart` & `lib/widgets/nexvolt_ui.dart`: `GlassCard`, `GlassButton`, `PrimaryGlowButton`, `SecondaryGlassButton`, `GlassTextField`, `GlowIconButton`, `ChargingProgressRing`, `BatteryIndicator`, `StationAvailabilityBadge`, `StationCard`, `GlassBottomNavigation`, `GlassBottomSheet`, `EmptyState`, `LoadingState`, `ErrorState`, `ResponsiveContentContainer`.
  - `lib/widgets/shad_feedback.dart`: `ShadToast`, `ShadAlert`, `ShadAlertDialog`, `ShadVerifiedBadge` (`ShadVariant`: `defaultNeutral`, `success`, `warning`, `destructive`, `info`).
  - `lib/widgets/nexvolt_energy_background.dart`: Layered concentric energy rings, orbital arc, breathing emerald glow, and floating particles with `RepaintBoundary` and `MediaQuery.disableAnimationsOf(context)` support.

---

## 3. Core Features

### A. Splash, Onboarding & Authentication
- **Splash Screen (`lib/screens/splash/splash_screen.dart`)**: 1.5-second animated Conduit Gauge & lightning bolt emblem (`CustomPainter` + reduced-motion support) running `LocalAuthService.restoreSession()` and `hasVehicle()` in parallel; returning registered users with a vehicle route directly to `/home`.
- **Welcome Screen (`lib/screens/auth/welcome_screen.dart`)**: Automotive cockpit hero with `NexVoltEnergyBackground`, key metrics (`350 kW` / `Live` / `Smart`), and **Get started** / **Sign in** actions.
- **Language Selection (`lib/screens/auth/language_screen.dart`)**: Live switching between **English**, **සිංහල**, and **தமிழ்**.
- **Authentication (`lib/core/services/local_auth_service.dart`)**:
  - **Email & Password** registration, sign-in, and password reset (`FirebaseAuth`).
  - **Google Sign-In**: Native Google account picker via `google_sign_in` (`GoogleSignIn.instance.authenticate()` → `signInWithCredential`) on Android/iOS, and `signInWithPopup` on Web.
  - **Phone OTP**: `verifyPhoneNumber` + `OtpScreen` / `VerificationScreen` (`lib/screens/auth/otp_screen.dart`, `verification_screen.dart`).
  - **Session Timeout (`lib/core/services/session_timeout_service.dart`)**: Automatic 15-minute inactivity timeout tracked via pointer interactions and `WidgetsBindingObserver` app lifecycle resume checks.

### B. 2-Step Visual Vehicle Setup & Garage
- **Vehicle Onboarding (`lib/screens/vehicles/vehicle_details_add.dart`)**:
  - Step 1: Visual selection cards for **Vehicle Type** (Electric Car / Electric Bike) and studio-rendered EV models (`assets/vehicles/ev_{sedan,suv,hatchback,scooter}.jpg`).
  - Step 2: **Battery Voltage** chips and visual **Connector Type** cards (`assets/connectors/connector_{ccs,chademo,portable}.jpg`), persisted under `users/{uid}/vehicles/primary` in Firestore via the shared `AppRepository`.
- **Garage (`lib/screens/garage/garage_screen.dart`, `lib/garage/`)**: View, add, edit, and manage registered EVs, specs, and timeline/maintenance records.

### C. Home Dashboard (`lib/screens/home/home_screen.dart`)
- **Responsive Shell**: `GlassBottomNavigation` on mobile (`< 768px`) and `NavigationRail` on tablet/desktop (`>= 768px`) across 5 tabs (`Home`, `Stations`, `Planner`, `Garage`, `Profile`).
- **Profile & Notifications Header**: Live user greeting (`Firestore profile` → `Firebase displayName` → `email username` → `'Driver'`) and `GlassBottomSheet` notifications drawer.
- **Hero Vehicle Status Card**: Displays the active EV with `ShadVerifiedBadge`, studio EV thumbnail, voltage/connector metadata, and real battery telemetry (never fabricated).
- **Live Location, Weather & Favorite Station Row**:
  - Reverse-geocoded city/location name (`LocationService.readableName()` with `api.bigdatacloud.net` Web fallback) + live temperature (`WeatherService`) and full `/weather` forecast screen.
  - Favorite station quick card with distance in `km` and `/favorites` management.
- **Map Explorer Preview**: Live `GoogleMap` when Maps JS/SDK is configured, or `_OfflineMapPlaceholder` radar preview when unavailable, with `/map-explorer` maximize navigation.

### D. Stations, Map Explorer, Booking & Charging
- **Stations & Map (`lib/screens/station/`)**: `StationListScreen`, `MapScreen`, `StationDetailsScreen`, `ReserveSlotScreen` with availability, connector filtering, and navigation actions.
- **Booking & Payments (`lib/screens/booking/`)**: Slot selection, booking summary, reschedule, QR check-in, payment methods, and booking history.
- **Charging (`lib/screens/charging/`)**: `QrScannerScreen`, `ChargingProgressScreen` (live kWh, duration, cost), and `ChargingCompleteScreen`.

### E. Trip Planner & Profile
- **Trip Planner (`lib/screens/planner/`)**: `TripPlannerScreen`, `PlanTripScreen`, `TripResultScreen`, `TripHistoryScreen`, and `SavedTripDetailsScreen` powered by `TripCalculationService`, `DirectionsService`, and `FirestoreTripService`.
- **Profile & Settings (`lib/screens/profile/`, `lib/screens/account/`)**: Live dark/light theme & language controls, account details, favorites, and sign-out.

---

## 4. Application Workflow

```mermaid
flowchart TD
    Start(["App Launch"]) --> Splash["/ — SplashScreen (1.5s Gauge + restoreSession)"]
    Splash -->|"Signed In + Vehicle"| Home["/home — Home Dashboard"]
    Splash -->|"Signed In + No Vehicle"| VehicleSetup["/vehicle-setup — Vehicle Setup"]
    Splash -->|"Signed Out"| Welcome["/welcome — WelcomeScreen"]

    Welcome -->|"Get started"| Language["/language — Language Selection"]
    Welcome -->|"Sign in"| Login["/login — LoginPage"]
    Language --> Signup["/signup — RegisterPage"]
    Login <--> Signup
    Login -->|"Phone OTP"| OTP["/otp — VerificationScreen"]

    Login --> AuthCheck["/auth-check — AuthCheckScreen"]
    Signup --> AuthCheck
    OTP --> AuthCheck
    AuthCheck -->|"hasVehicle() == true"| Home
    AuthCheck -->|"hasVehicle() == false"| VehicleSetup
    VehicleSetup --> Home

    Home --- Stations["/stations"]
    Stations --- Planner["/planner"]
    Planner --- Garage["/garage"]
    Garage --- Profile["/account"]
```

---

## 5. Firebase & Security Architecture

- **Firebase Project:** `nexvolt-d1e0c`
  - **Web Hosting:** `https://nexvolt-d1e0c.web.app` (with `Cache-Control: no-cache, no-store, must-revalidate` in `firebase.json` + automatic Service Worker / `version.json` cache-busting in `web/index.html`).
  - **Android Package ID:** `com.nexvolt.app` (configured in `android/app/build.gradle.kts`, `lib/firebase_options.dart`, and `android/app/google-services.json`).
- **Firestore Security Rules (`firestore.rules`):**
  - `users/{userId}/{document=**}`: `allow read, write: if request.auth != null && request.auth.uid == userId;`
  - `stations/{stationId}`: `allow read: if true; allow write: if request.auth != null;`
- **Local Secret Hygiene:** `android/app/google-services.json`, `lib/firebase_options.dart`, and `.firebase/` remain untracked/excluded from Git commits.

---

## 6. Key Project Structure

```text
lib/
├── main.dart                         # Firebase init, startup config & error handling
├── app.dart                          # Root NexvoltApp, shared AppRepository, SessionTimeoutService
├── firebase_options.dart             # Platform FirebaseOptions (local, untracked)
├── core/
│   ├── config/app_config.dart        # API/map/fallback config
│   ├── constants/                    # app_colors.dart, app_strings.dart (en/si/ta)
│   ├── services/                     # Auth, Firestore, Location, Weather, Maps, SessionTimeout
│   └── theme/                        # app_theme.dart, app_tokens.dart, text_styles.dart
├── models/                           # Station, Vehicle, Booking, ChargingSession, TripPlan, Weather
├── providers/                        # Account, Booking, Charger, Trip providers
├── routes/app_router.dart            # Centralized GoRouter + auth redirect guard
├── screens/                          # splash, auth, vehicles, home, station, booking, charging, planner, garage, profile
└── widgets/                          # glass_components, shad_feedback, nexvolt_energy_background, nexvolt_ui
```

---

## 7. Build, Test & Deploy Commands

```bash
# Install dependencies
flutter pub get

# Run automated unit & widget tests (38 tests)
flutter test

# Build Web release & deploy to Firebase Hosting + Firestore rules
flutter build web --release
firebase deploy --only firestore:rules,hosting --project=nexvolt-d1e0c

# Build Android debug APK & install on connected physical device
flutter build apk --debug
adb install -r --no-streaming build/app/outputs/flutter-apk/app-debug.apk
```
