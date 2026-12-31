import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../core/config/app_config.dart';
import '../../models/app_notification_model.dart';
import '../../models/booking_model.dart';
import '../../models/charging_session_model.dart';
import '../../models/favorite_station_model.dart';
import '../../models/payment_method_model.dart';
import '../../models/station_model.dart';
import '../../models/trip_plan_model.dart';
import '../../models/vehicle_model.dart';

typedef AdminClaimsLoader =
    Future<Map<String, dynamic>?> Function({bool forceRefresh});

class AppRepository {
  AppRepository({
    bool useRemoteDb = false,
    AdminClaimsLoader? claimsLoader,
  })  : _useRemoteDb = useRemoteDb,
        _claimsLoader = claimsLoader;

  final bool _useRemoteDb;
  final AdminClaimsLoader? _claimsLoader;

  String? get _activeUid {
    if (!_useRemoteDb || Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Map<String, dynamic> _profile = const <String, dynamic>{};
  List<VehicleModel> _vehicles = [];
  List<StationModel> _stations = [];
  List<ChargingSessionModel> _activity = [];
  List<BookingModel> _bookings = [];
  List<TripPlanModel> _tripPlans = [];
  List<PaymentMethodModel> _paymentMethods = [];
  List<AppNotificationModel> _notifications = [];
  List<FavoriteStationModel> _favorites = [];
  final Map<String, List<Map<String, dynamic>>> _stationReviews = {};

  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  final _profileController = StreamController<Map<String, dynamic>>.broadcast();
  final _vehiclesController = StreamController<List<VehicleModel>>.broadcast();
  final _stationsController = StreamController<List<StationModel>>.broadcast();
  final _favoriteStationsController =
      StreamController<List<StationModel>>.broadcast();
  final _activityController =
      StreamController<List<ChargingSessionModel>>.broadcast();
  final _bookingsController = StreamController<List<BookingModel>>.broadcast();
  final _tripPlansController =
      StreamController<List<TripPlanModel>>.broadcast();
  final _paymentMethodsController =
      StreamController<List<PaymentMethodModel>>.broadcast();
  final _notificationsController =
      StreamController<List<AppNotificationModel>>.broadcast();
  final _stationReviewsController =
      StreamController<Map<String, List<Map<String, dynamic>>>>.broadcast();

  void _emit<T>(StreamController<T> controller, T value) {
    if (!_isDisposed && !controller.isClosed) {
      controller.add(value);
    }
  }

  /// Clears user-scoped cached records on sign-out or account switch.
  void clearUserCache() {
    _profile = const <String, dynamic>{};
    _vehicles = const <VehicleModel>[];
    _activity = const <ChargingSessionModel>[];
    _bookings = const <BookingModel>[];
    _tripPlans = const <TripPlanModel>[];
    _paymentMethods = const <PaymentMethodModel>[];
    _notifications = const <AppNotificationModel>[];
    _favorites = const <FavoriteStationModel>[];

    _emit(_profileController, _profile);
    _emit(_vehiclesController, _vehicles);
    _emit(_favoriteStationsController, const <StationModel>[]);
    _emit(_activityController, _activity);
    _emit(_bookingsController, _bookings);
    _emit(_tripPlansController, _tripPlans);
    _emit(_paymentMethodsController, _paymentMethods);
    _emit(_notificationsController, _notifications);
  }

  /// Releases local broadcast stream controllers when the repository is no longer needed.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await Future.wait([
      _profileController.close(),
      _vehiclesController.close(),
      _stationsController.close(),
      _favoriteStationsController.close(),
      _activityController.close(),
      _bookingsController.close(),
      _tripPlansController.close(),
      _paymentMethodsController.close(),
      _notificationsController.close(),
      _stationReviewsController.close(),
    ]);
  }

  static ({String firstName, String lastName}) _splitName(String fullName) {
    final cleaned = fullName.trim();
    if (cleaned.isEmpty) {
      return (firstName: '', lastName: '');
    }

    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return (firstName: '', lastName: '');
    }

    if (parts.length == 1) {
      return (firstName: parts.first, lastName: '');
    }

    return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
  }

  Future<void> seedDefaults() async {
    if (_isDisposed) return;
    if (_useRemoteDb && Firebase.apps.isNotEmpty) {
      try {
        final stationsSnap = await FirebaseFirestore.instance
            .collection('stations')
            .get()
            .timeout(const Duration(seconds: 5));
        if (stationsSnap.docs.isNotEmpty) {
          _stations = stationsSnap.docs
              .map((doc) => StationModel.fromMap(doc.id, doc.data()))
              .toList(growable: false);
        }
      } catch (_) {
        // Keep cached/local stations on network error.
      }
    }

    final uid = _activeUid;
    if (uid != null) {
      try {
        final userRef = FirebaseFirestore.instance.collection('users').doc(uid);

        final vehiclesSnap = await userRef.collection('vehicles').get();
        if (vehiclesSnap.docs.isNotEmpty) {
          // Oldest first, so the dashboard's "first" vehicle is the primary one.
          // Legacy `primary` docs have no createdAt and sort to the front.
          final docs = vehiclesSnap.docs.toList()
            ..sort(
              (a, b) => ((a.data()['createdAt'] as num?) ?? 0).compareTo(
                (b.data()['createdAt'] as num?) ?? 0,
              ),
            );
          _vehicles = docs
              .map((doc) => VehicleModel.fromMap(doc.data(), id: doc.id))
              .toList(growable: false);
        }

        final userDoc = await userRef.get();
        if (userDoc.exists && userDoc.data() != null) {
          _profile = Map<String, dynamic>.from(userDoc.data()!);
        } else {
          final fbUser = FirebaseAuth.instance.currentUser;
          if (fbUser != null) {
            final parsed = _splitName(fbUser.displayName ?? '');
            _profile = {
              'name': fbUser.displayName ?? '',
              'firstName': parsed.firstName,
              'lastName': parsed.lastName,
              'email': fbUser.email ?? '',
              'homeCity': '',
            };
          }
        }

        final activitySnap = await userRef
            .collection('chargingSessions')
            .orderBy('timestamp', descending: true)
            .limit(50)
            .get();
        if (activitySnap.docs.isNotEmpty) {
          _activity = activitySnap.docs
              .map((doc) => ChargingSessionModel.fromMap(doc.data()))
              .toList(growable: false);
        }

        final bookingsSnap = await userRef
            .collection('bookings')
            .orderBy('scheduledAt', descending: true)
            .limit(50)
            .get();
        if (bookingsSnap.docs.isNotEmpty) {
          _bookings = bookingsSnap.docs
              .map((doc) => BookingModel.fromMap(doc.id, doc.data()))
              .toList(growable: false);
        }

        final tripsSnap = await userRef
            .collection('trips')
            .orderBy('createdAt', descending: true)
            .limit(50)
            .get();
        if (tripsSnap.docs.isNotEmpty) {
          _tripPlans = tripsSnap.docs
              .map(
                (doc) => TripPlanModel.fromMap({
                  ...doc.data(),
                  'tripId': doc.id,
                }),
              )
              .toList(growable: false);
        }

        final paymentMethodsSnap =
            await userRef.collection('paymentMethods').get();
        if (paymentMethodsSnap.docs.isNotEmpty) {
          _paymentMethods = paymentMethodsSnap.docs
              .map((doc) => PaymentMethodModel.fromMap(doc.data(), id: doc.id))
              .toList(growable: false);
        }

        final notificationsSnap = await userRef
            .collection('notifications')
            .orderBy('createdAt', descending: true)
            .limit(50)
            .get();
        if (notificationsSnap.docs.isNotEmpty) {
          _notifications = notificationsSnap.docs
              .map(
                (doc) => AppNotificationModel.fromMap(doc.data(), id: doc.id),
              )
              .toList(growable: false);
        }

        final favoritesSnap = await userRef
            .collection('favorites')
            .orderBy('createdAt', descending: true)
            .get();
        if (favoritesSnap.docs.isNotEmpty) {
          _favorites = favoritesSnap.docs
              .map(
                (doc) => FavoriteStationModel.fromMap({
                  ...doc.data(),
                  'favoriteId': doc.id,
                }),
              )
              .toList(growable: false);
        }
      } catch (_) {
        // Fall back to cached/local state on network or permission error.
      }
    }
    _emit(_profileController, _profile);
    _emit(_vehiclesController, _vehicles);
    _emit(_stationsController, _stations);
    _emit(_favoriteStationsController, _computeFavoriteStations());
    _emit(_activityController, _activity);
    _emit(_bookingsController, _bookings);
    _emit(_tripPlansController, _tripPlans);
    _emit(_paymentMethodsController, _paymentMethods);
    _emit(_notificationsController, _notifications);
  }

  Stream<Map<String, dynamic>> watchProfile() async* {
    yield _profile;
    yield* _profileController.stream;
  }

  Stream<List<VehicleModel>> watchVehicles() async* {
    yield _vehicles;
    yield* _vehiclesController.stream;
  }

  List<StationModel> _computeFavoriteStations() {
    if (_favorites.isEmpty) return const <StationModel>[];
    final stationById = {for (final s in _stations) s.id: s};
    return _favorites
        .map(
          (fav) =>
              stationById[fav.stationId] ??
              StationModel(
                id: fav.stationId,
                name: fav.stationName,
                address: 'Saved favorite',
                distanceKm: 0,
                latitude: AppConfig.fallbackLatitude,
                longitude: AppConfig.fallbackLongitude,
              ),
        )
        .toList(growable: false);
  }

  Stream<List<StationModel>> watchFavoriteStations() async* {
    yield _computeFavoriteStations();
    yield* _favoriteStationsController.stream;
  }

  bool isFavoriteStation(String stationId) {
    return _favorites.any((f) => f.stationId == stationId);
  }

  Future<void> addFavoriteStation(StationModel station) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    final fav = FavoriteStationModel(
      favoriteId: station.id,
      userId: uid ?? '',
      stationId: station.id,
      stationName: station.name,
      createdAt: DateTime.now(),
    );

    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('favorites')
            .doc(station.id)
            .set(fav.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    _favorites = [
      fav,
      ..._favorites.where((f) => f.stationId != station.id),
    ];
    _emit(_favoriteStationsController, _computeFavoriteStations());
  }

  Future<void> removeFavoriteStation(String stationId) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('favorites')
            .doc(stationId)
            .delete();
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    _favorites = _favorites
        .where((f) => f.stationId != stationId)
        .toList(growable: false);
    _emit(_favoriteStationsController, _computeFavoriteStations());
  }

  Future<void> toggleFavoriteStation(StationModel station) {
    if (isFavoriteStation(station.id)) {
      return removeFavoriteStation(station.id);
    }
    return addFavoriteStation(station);
  }

  Stream<List<StationModel>> watchStations() async* {
    yield _stations;
    yield* _stationsController.stream;
  }

  /// Verifies administrator privileges from Firebase Auth ID-token custom claims.
  ///
  /// Returns `false` when unauthenticated, when Firebase is unavailable, or when
  /// the `admin: true` claim is missing/expired. Pass [forceRefresh] = `true` to
  /// force an ID-token refresh from Firebase Auth.
  Future<bool> isCurrentUserAdmin({bool forceRefresh = false}) async {
    if (_claimsLoader != null) {
      try {
        final claims = await _claimsLoader(forceRefresh: forceRefresh);
        if (claims == null) return false;
        final expRaw = claims['exp'];
        if (expRaw is int) {
          final exp = DateTime.fromMillisecondsSinceEpoch(expRaw * 1000);
          if (exp.isBefore(DateTime.now())) {
            if (!forceRefresh) {
              final refreshed = await _claimsLoader(forceRefresh: true);
              if (refreshed == null) return false;
              final refreshedExp = refreshed['exp'];
              if (refreshedExp is int &&
                  DateTime.fromMillisecondsSinceEpoch(refreshedExp * 1000)
                      .isBefore(DateTime.now())) {
                return false;
              }
              return refreshed['admin'] == true;
            }
            return false;
          }
        }
        return claims['admin'] == true;
      } catch (_) {
        return false;
      }
    }

    if (Firebase.apps.isEmpty) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      var tokenResult = await user.getIdTokenResult(forceRefresh);
      final exp = tokenResult.expirationTime;
      if (exp != null && exp.isBefore(DateTime.now())) {
        if (forceRefresh) return false;
        tokenResult = await user.getIdTokenResult(true);
        if (tokenResult.expirationTime?.isBefore(DateTime.now()) == true) {
          return false;
        }
      }
      return tokenResult.claims?['admin'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Forces a fresh ID-token fetch and returns whether the current user has
  /// a valid `admin: true` custom claim.
  Future<bool> refreshAdminClaims() => isCurrentUserAdmin(forceRefresh: true);

  Future<void> updateStationAvailability({
    required String stationId,
    required int availableSlots,
    required int totalSlots,
    required String status,
  }) async {
    if (_isDisposed) return;
    final isAdmin = await isCurrentUserAdmin();
    if (!isAdmin) {
      throw StateError(
        'Administrator privileges required to update station availability.',
      );
    }

    if (_useRemoteDb && Firebase.apps.isNotEmpty) {
      await FirebaseFirestore.instance.collection('stations').doc(stationId).set(
        {
          'availableSlots': availableSlots,
          'totalSlots': totalSlots,
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    _stations = _stations
        .map(
          (station) => station.id == stationId
              ? station.copyWith(
                  availableSlots: availableSlots,
                  totalSlots: totalSlots,
                  status: status,
                )
              : station,
        )
        .toList(growable: false);
    _emit(_stationsController, _stations);
  }

  Stream<List<ChargingSessionModel>> watchChargingActivity() async* {
    yield _activity;
    yield* _activityController.stream;
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String homeCity,
  }) async {
    if (_isDisposed) return;
    final parsed = _splitName(name);
    _profile = {
      ..._profile,
      'name': name,
      'firstName': parsed.firstName,
      'lastName': parsed.lastName,
      'email': email,
      'homeCity': homeCity,
    };
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'uid': uid,
          'name': name,
          'firstName': parsed.firstName,
          'lastName': parsed.lastName,
          'email': email,
          'homeCity': homeCity,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated even if Firestore write fails offline.
      }
    }
    _emit(_profileController, _profile);
  }

  Future<void> updateHomeLocation({
    required String city,
    required double latitude,
    required double longitude,
  }) async {
    if (_isDisposed) return;
    _profile = {
      ..._profile,
      'homeCity': city,
      'homeLatitude': latitude,
      'homeLongitude': longitude,
    };
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'homeCity': city,
          'homeLatitude': latitude,
          'homeLongitude': longitude,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }
    _emit(_profileController, _profile);
  }

  Future<void> addChargingActivity({
    required String stationName,
    required double energyKwh,
  }) async {
    if (_isDisposed) return;
    final entry = ChargingSessionModel(
      stationName: stationName,
      energyKwh: energyKwh,
      timestamp: DateTime.now(),
    );

    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('chargingSessions')
            .add({
              'stationName': stationName,
              'energyKwh': energyKwh,
              'timestamp': Timestamp.fromDate(entry.timestamp),
              'createdAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    _activity = [entry, ..._activity];
    _emit(_activityController, _activity);
  }

  int _vehicleIdSeq = 0;

  String _newVehicleId() {
    _vehicleIdSeq++;
    return '${DateTime.now().microsecondsSinceEpoch}$_vehicleIdSeq';
  }

  /// Adds a vehicle as its own document under `users/{uid}/vehicles/{id}`.
  /// Returns the new document id.
  Future<String> addVehicle({
    String? userId,
    required String model,
    required String plate,
    required int batteryPercent,
    String? vehicle,
    String? vehicleType,
    String? company,
    String? battery,
    String? connector,
    String? batteryVoltage,
    String? connectorType,
  }) async {
    if (_isDisposed) return '';
    final resolvedVoltage = batteryVoltage ?? battery ?? '';
    final resolvedConnector = connectorType ?? connector ?? '';
    final resolvedBrand = (company?.trim().isNotEmpty == true)
        ? company!.trim()
        : model.trim().split(RegExp(r'\s+')).first;
    final id = _newVehicleId();

    final next = VehicleModel(
      id: id,
      model: model,
      plate: plate,
      batteryPercent: batteryPercent,
      batteryVoltage: resolvedVoltage,
      connectorType: resolvedConnector,
    );

    final uid = _activeUid ?? userId;
    if (_useRemoteDb && Firebase.apps.isNotEmpty && uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('vehicles')
          .doc(id)
          .set({
            'uid': uid,
            'vehicle': vehicle ?? model,
            'vehicleType': vehicleType ?? '',
            'brand': resolvedBrand,
            'model': model,
            'plate': plate,
            'batteryPercent': batteryPercent,
            'batteryVoltage': resolvedVoltage,
            'connectorType': resolvedConnector,
            'createdAt': DateTime.now().millisecondsSinceEpoch,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    }

    _vehicles = [..._vehicles, next];
    _emit(_vehiclesController, _vehicles);
    return id;
  }

  /// Edits a vehicle. Only the fields passed (non-null) are changed.
  Future<void> updateVehicle({
    required String vehicleId,
    String? model,
    String? plate,
    int? batteryPercent,
    String? batteryVoltage,
    String? connectorType,
  }) async {
    if (_isDisposed) return;
    final index = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (index < 0) return;

    final clampedBattery = batteryPercent?.clamp(0, 100);
    final updated = _vehicles[index].copyWith(
      model: model,
      plate: plate,
      batteryPercent: clampedBattery,
      batteryVoltage: batteryVoltage,
      connectorType: connectorType,
    );

    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('vehicles')
            .doc(vehicleId)
            .set({
              'model': updated.model,
              'plate': updated.plate,
              'batteryPercent': updated.batteryPercent,
              'batteryVoltage': updated.batteryVoltage,
              'connectorType': updated.connectorType,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    final list = [..._vehicles];
    list[index] = updated;
    _vehicles = list;
    _emit(_vehiclesController, _vehicles);
  }

  Future<void> updateVehicleBattery({
    required String vehicleId,
    required int batteryPercent,
  }) {
    return updateVehicle(vehicleId: vehicleId, batteryPercent: batteryPercent);
  }

  Future<void> deleteVehicle({required String vehicleId}) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('vehicles')
            .doc(vehicleId)
            .delete();
      } catch (_) {
        // Keep local cache updated offline.
      }
    }
    _vehicles = _vehicles
        .where((v) => v.id != vehicleId)
        .toList(growable: false);
    _emit(_vehiclesController, _vehicles);
  }

  Stream<List<BookingModel>> watchBookings() async* {
    yield _bookings;
    yield* _bookingsController.stream;
  }

  Future<void> createBooking({
    required String stationName,
    required DateTime scheduledAt,
    double amountLkr = 350,
    String status = 'reserved',
  }) async {
    if (_isDisposed) return;
    final hasDuplicate = _bookings.any(
      (b) =>
          b.stationName == stationName &&
          b.status == 'reserved' &&
          b.scheduledAt.difference(scheduledAt).abs() <
              const Duration(minutes: 5),
    );
    if (hasDuplicate) {
      throw StateError(
        'A reservation already exists for $stationName at this time.',
      );
    }

    final bookingId = DateTime.now().microsecondsSinceEpoch.toString();
    final next = BookingModel(
      id: bookingId,
      stationName: stationName,
      scheduledAt: scheduledAt,
      status: status,
      amountLkr: amountLkr,
    );
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('bookings')
            .doc(bookingId)
            .set({
              'id': bookingId,
              'stationName': stationName,
              'scheduledAt': Timestamp.fromDate(scheduledAt),
              'status': status,
              'amountLkr': amountLkr,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {
        // Keep local cache updated offline.
      }
    }
    _bookings = [next, ..._bookings];
    _emit(_bookingsController, _bookings);
  }

  Stream<List<TripPlanModel>> watchTripPlans() async* {
    yield _tripPlans;
    yield* _tripPlansController.stream;
  }

  Future<void> saveTripPlan(TripPlanModel trip) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('trips')
            .doc(trip.tripId)
            .set({
              ...trip.toMap(),
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }
    _tripPlans = [trip, ..._tripPlans.where((t) => t.tripId != trip.tripId)];
    _emit(_tripPlansController, _tripPlans);
  }

  Stream<List<PaymentMethodModel>> watchPaymentMethods() async* {
    yield _paymentMethods;
    yield* _paymentMethodsController.stream;
  }

  Future<void> addPaymentMethod(PaymentMethodModel method) async {
    if (_isDisposed) return;
    PaymentMethodModel.validateSafe(method);

    final id = method.id.isNotEmpty
        ? method.id
        : 'pm-${DateTime.now().microsecondsSinceEpoch}';
    final safeMethod = method.copyWith(
      id: id,
      createdAt: method.createdAt ?? DateTime.now(),
    );

    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('paymentMethods')
            .doc(id)
            .set(safeMethod.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    final existing = safeMethod.isDefault
        ? _paymentMethods
            .where((m) => m.id != id)
            .map((m) => m.copyWith(isDefault: false))
        : _paymentMethods.where((m) => m.id != id);
    _paymentMethods = [safeMethod, ...existing];
    _emit(_paymentMethodsController, _paymentMethods);
  }

  Future<void> removePaymentMethod(String id) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('paymentMethods')
            .doc(id)
            .delete();
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    _paymentMethods = _paymentMethods
        .where((m) => m.id != id)
        .toList(growable: false);
    _emit(_paymentMethodsController, _paymentMethods);
  }

  Stream<List<AppNotificationModel>> watchNotifications() async* {
    yield _notifications;
    yield* _notificationsController.stream;
  }

  Future<void> addNotification(AppNotificationModel notification) async {
    if (_isDisposed) return;
    final id = notification.notificationId.isNotEmpty
        ? notification.notificationId
        : 'notif-${DateTime.now().microsecondsSinceEpoch}';
    final entry = notification.copyWith(notificationId: id);
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('notifications')
            .doc(id)
            .set(entry.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }
    _notifications = [
      entry,
      ..._notifications.where((n) => n.notificationId != id),
    ];
    _emit(_notificationsController, _notifications);
  }

  Future<void> markNotificationRead(String id) async {
    if (_isDisposed) return;
    final uid = _activeUid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('notifications')
            .doc(id)
            .set({'isRead': true}, SetOptions(merge: true));
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    _notifications = _notifications
        .map((n) => n.notificationId == id ? n.copyWith(isRead: true) : n)
        .toList(growable: false);
    _emit(_notificationsController, _notifications);
  }

  Stream<List<Map<String, dynamic>>> watchStationReviews(
    String stationId,
  ) async* {
    if (_useRemoteDb &&
        Firebase.apps.isNotEmpty &&
        !_stationReviews.containsKey(stationId)) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('stations')
            .doc(stationId)
            .collection('reviews')
            .orderBy('createdAt', descending: true)
            .limit(30)
            .get()
            .timeout(const Duration(seconds: 4));
        if (snap.docs.isNotEmpty) {
          _stationReviews[stationId] = snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(growable: false);
        }
      } catch (_) {
        // Keep local cache on network/permission error.
      }
    }
    yield List<Map<String, dynamic>>.unmodifiable(
      _stationReviews[stationId] ?? const <Map<String, dynamic>>[],
    );
    yield* _stationReviewsController.stream.map(
      (all) => List<Map<String, dynamic>>.unmodifiable(
        all[stationId] ?? const <Map<String, dynamic>>[],
      ),
    );
  }

  Future<void> addStationReview({
    required String stationId,
    required int rating,
    required String comment,
    String? authorName,
  }) async {
    if (_isDisposed) return;
    final cleanComment = comment.trim();
    if (cleanComment.isEmpty) return;

    final resolvedAuthor = (authorName?.trim().isNotEmpty == true)
        ? authorName!.trim()
        : ((_profile['name'] as String?)?.trim().isNotEmpty == true
            ? (_profile['name'] as String).trim()
            : 'NexVolt Driver');

    final entry = <String, dynamic>{
      'id': 'rev-${DateTime.now().microsecondsSinceEpoch}',
      'authorName': resolvedAuthor,
      'rating': rating.clamp(1, 5),
      'comment': cleanComment,
      'createdAt': DateTime.now().toIso8601String(),
    };

    if (_useRemoteDb && Firebase.apps.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('stations')
            .doc(stationId)
            .collection('reviews')
            .doc(entry['id'] as String)
            .set({
              ...entry,
              'userId': _activeUid ?? 'guest',
              'createdAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {
        // Keep local cache updated offline.
      }
    }

    final current = _stationReviews[stationId] ?? const <Map<String, dynamic>>[];
    _stationReviews[stationId] = [entry, ...current];
    _emit(_stationReviewsController, _stationReviews);
  }
}
