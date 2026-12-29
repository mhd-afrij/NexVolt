import 'dart:async';

import '../../models/booking_model.dart';
import '../../models/charging_session_model.dart';
import '../../models/station_model.dart';
import '../../models/trip_plan_model.dart';
import '../../models/vehicle_model.dart';

class AppRepository {
  AppRepository({bool useRemoteDb = false});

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

  Future<bool> isCurrentUserAdmin() async => true;

  Future<void> updateStationAvailability({
    required String stationId,
    required int availableSlots,
    required int totalSlots,
    required String status,
  }) async {
    if (_isDisposed) return;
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

    _activity = [entry, ..._activity];
    _emit(_activityController, _activity);
  }

  Future<void> addVehicle({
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
    if (_isDisposed) return;
    final next = VehicleModel(
      model: model,
      plate: plate,
      batteryPercent: batteryPercent,
      batteryVoltage: batteryVoltage ?? battery ?? '',
      connectorType: connectorType ?? connector ?? '',
    );
    _vehicles = [next, ..._vehicles];
    _emit(_vehiclesController, _vehicles);
  }

  Future<void> updateVehicleBattery({
    required String plate,
    required int batteryPercent,
  }) async {
    if (_isDisposed) return;
    final clamped = batteryPercent.clamp(0, 100);
    _vehicles = _vehicles
        .map(
          (v) => v.plate == plate
              ? VehicleModel(
                  model: v.model,
                  plate: v.plate,
                  batteryPercent: clamped,
                  batteryVoltage: v.batteryVoltage,
                  connectorType: v.connectorType,
                )
              : v,
        )
        .toList(growable: false);
    _emit(_vehiclesController, _vehicles);
  }

  Future<void> deleteVehicle({required String plate}) async {
    if (_isDisposed) return;
    _vehicles = _vehicles
        .where((v) => v.plate != plate)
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
    final next = BookingModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      stationName: stationName,
      scheduledAt: scheduledAt,
      status: status,
      amountLkr: amountLkr,
    );
    _bookings = [next, ..._bookings];
    _emit(_bookingsController, _bookings);
  }

  Stream<List<TripPlanModel>> watchTripPlans() async* {
    yield _tripPlans;
    yield* _tripPlansController.stream;
  }

  Future<void> saveTripPlan(TripPlanModel trip) async {
    if (_isDisposed) return;
    _tripPlans = [trip, ..._tripPlans];
    _emit(_tripPlansController, _tripPlans);
  }
}
