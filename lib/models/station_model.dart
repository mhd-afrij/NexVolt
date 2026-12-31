import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_tokens.dart';

/// Consistent availability vocabulary across station list, map, and details.
enum StationAvailabilityStatus {
  available,
  limited,
  full,
  offline,
  unknown;

  String get label {
    switch (this) {
      case StationAvailabilityStatus.available:
        return 'Available';
      case StationAvailabilityStatus.limited:
        return 'Limited';
      case StationAvailabilityStatus.full:
        return 'Full';
      case StationAvailabilityStatus.offline:
        return 'Offline';
      case StationAvailabilityStatus.unknown:
        return 'Unknown';
    }
  }

  Color get color {
    switch (this) {
      case StationAvailabilityStatus.available:
        return NexvoltColors.success;
      case StationAvailabilityStatus.limited:
        return NexvoltColors.warning;
      case StationAvailabilityStatus.full:
        return NexvoltColors.error;
      case StationAvailabilityStatus.offline:
        return NexvoltColors.darkMutedText;
      case StationAvailabilityStatus.unknown:
        return NexvoltColors.info;
    }
  }
}

class StationModel {
  const StationModel({
    required this.id,
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.latitude,
    required this.longitude,
    this.availableSlots,
    this.totalSlots,
    this.status,
  });

  final String id;
  final String name;
  final String address;
  final double distanceKm;
  final double latitude;
  final double longitude;
  final int? availableSlots;
  final int? totalSlots;
  final String? status;

  bool get hasAvailability => availableSlots != null || totalSlots != null;

  StationAvailabilityStatus get availabilityStatus {
    final normalized = status?.trim().toLowerCase();
    if (normalized == 'offline' ||
        normalized == 'inactive' ||
        normalized == 'maintenance') {
      return StationAvailabilityStatus.offline;
    }

    if (availableSlots == null && totalSlots == null) {
      if (normalized == 'available' || normalized == 'active') {
        return StationAvailabilityStatus.available;
      }
      if (normalized == 'limited' || normalized == 'busy') {
        return StationAvailabilityStatus.limited;
      }
      if (normalized == 'full' || normalized == 'unavailable') {
        return StationAvailabilityStatus.full;
      }
      return StationAvailabilityStatus.unknown;
    }

    final available = availableSlots ?? 0;
    if (available <= 0) {
      return StationAvailabilityStatus.full;
    }
    if (totalSlots != null &&
        totalSlots! > 0 &&
        available < totalSlots! &&
        available <= (totalSlots! / 3).ceil()) {
      return StationAvailabilityStatus.limited;
    }
    return StationAvailabilityStatus.available;
  }

  bool get isAvailable =>
      availabilityStatus == StationAvailabilityStatus.available ||
      availabilityStatus == StationAvailabilityStatus.limited;

  String get availabilityLabel {
    if (availabilityStatus == StationAvailabilityStatus.offline) {
      return 'Offline';
    }
    if (availableSlots == null && totalSlots == null) {
      return availabilityStatus == StationAvailabilityStatus.unknown
          ? 'Availability unknown'
          : availabilityStatus.label;
    }

    if (totalSlots != null && totalSlots! > 0) {
      return '${availableSlots ?? 0} / $totalSlots slots · ${availabilityStatus.label}';
    }

    return availableSlots == null
        ? 'Availability unknown'
        : '${availableSlots!} slots · ${availabilityStatus.label}';
  }

  StationModel copyWith({
    String? id,
    String? name,
    String? address,
    double? distanceKm,
    double? latitude,
    double? longitude,
    int? availableSlots,
    int? totalSlots,
    String? status,
  }) {
    return StationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      distanceKm: distanceKm ?? this.distanceKm,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      availableSlots: availableSlots ?? this.availableSlots,
      totalSlots: totalSlots ?? this.totalSlots,
      status: status ?? this.status,
    );
  }

  factory StationModel.fromMap(String id, Map<String, dynamic> map) {
    return StationModel(
      id: id,
      name: map['name'] as String? ?? 'Station',
      address: map['address'] as String? ?? 'Address not set',
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0,
      latitude:
          (map['latitude'] as num?)?.toDouble() ?? AppConfig.fallbackLatitude,
      longitude:
          (map['longitude'] as num?)?.toDouble() ?? AppConfig.fallbackLongitude,
      availableSlots: (map['availableSlots'] as num?)?.toInt(),
      totalSlots: (map['totalSlots'] as num?)?.toInt(),
      status: map['status'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'distanceKm': distanceKm,
      'latitude': latitude,
      'longitude': longitude,
      if (availableSlots != null) 'availableSlots': availableSlots,
      if (totalSlots != null) 'totalSlots': totalSlots,
      if (status != null) 'status': status,
    };
  }
}
