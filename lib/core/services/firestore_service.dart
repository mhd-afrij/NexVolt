import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../models/booking_model.dart';
import '../../models/charging_session_model.dart';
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

  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  final _profileController = StreamController<Map<String, dynamic>>.broadcast();
  final _vehiclesController = StreamController<List<VehicleModel>>.broadcast();
  final _stationsController = StreamController<List<StationModel>>.broadcast();
  final _activityController =
      StreamController<List<ChargingSessionModel>>.broadcast();
  final _bookingsController = StreamController<List<BookingModel>>.broadcast();
  final _tripPlansController =
      StreamController<List<TripPlanModel>>.broadcast();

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

    _emit(_profileController, _profile);
    _emit(_vehiclesController, _vehicles);
    _emit(_activityController, _activity);
    _emit(_bookingsController, _bookings);
    _emit(_tripPlansController, _tripPlans);
  }

  /// Releases local broadcast stream controllers when the repository is no longer needed.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await Future.wait([
      _profileController.close(),
      _vehiclesController.close(),
      _stationsController.close(),
      _activityController.close(),
      _bookingsController.close(),
      _tripPlansController.close(),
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
        final stationsSnap =
            await FirebaseFirestore.instance.collection('stations').get();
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
      } catch (_) {
        // Fall back to cached/local state on network or permission error.
      }
    }
    _emit(_profileController, _profile);
    _emit(_vehiclesController, _vehicles);
    _emit(_stationsController, _stations);
    _emit(_activityController, _activity);
    _emit(_bookingsController, _bookings);
    _emit(_tripPlansController, _tripPlans);
  }

  Stream<Map<String, dynamic>> watchProfile() async* {
    yield _profile;
    yield* _profileController.stream;
  }

  Stream<List<VehicleModel>> watchVehicles() async* {
    yield _vehicles;
    yield* _vehiclesController.stream;
  }

  Stream<List<StationModel>> watchFavoriteStations() async* {
    yield _stations;
    yield* _stationsController.stream;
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
}
