class VehicleModel {
  const VehicleModel({
    this.id = '',
    required this.model,
    required this.plate,
    required this.batteryPercent,
    this.batteryVoltage = '',
    this.connectorType = '',
  });

  /// Firestore document id under `users/{uid}/vehicles/{id}`.
  /// Legacy single-vehicle data lives at `vehicles/primary`, so id 'primary'
  /// is valid. Empty only for in-memory placeholders.
  final String id;
  final String model;

  /// Registration plate. `'-'` means "not set yet".
  final String plate;
  final int batteryPercent;
  final String batteryVoltage;
  final String connectorType;

  bool get hasPlate => plate.trim().isNotEmpty && plate.trim() != '-';

  factory VehicleModel.fromMap(Map<String, dynamic> map, {String id = ''}) {
    final batteryText = (map['battery'] as String?)?.trim() ?? '';
    final parsedBattery = int.tryParse(
      batteryText.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    final derivedPlate = (map['plate'] as String?)?.trim().isNotEmpty == true
        ? (map['plate'] as String).trim()
        : [
            (map['vehicleType'] as String?)?.trim(),
            (map['company'] as String?)?.trim(),
          ].whereType<String>().where((v) => v.isNotEmpty).join(' ');

    return VehicleModel(
      id: id,
      model: map['model'] as String? ?? 'Unknown Vehicle',
      plate: derivedPlate.isEmpty ? '-' : derivedPlate,
      batteryPercent:
          (map['batteryPercent'] as num?)?.toInt() ?? parsedBattery ?? 0,
      batteryVoltage:
          (map['batteryVoltage'] as String?)?.trim().isNotEmpty == true
          ? (map['batteryVoltage'] as String).trim()
          : (map['battery'] as String?)?.trim() ?? '',
      connectorType:
          (map['connectorType'] as String?)?.trim().isNotEmpty == true
          ? (map['connectorType'] as String).trim()
          : (map['connector'] as String?)?.trim() ?? '',
    );
  }

  VehicleModel copyWith({
    String? model,
    String? plate,
    int? batteryPercent,
    String? batteryVoltage,
    String? connectorType,
  }) {
    return VehicleModel(
      id: id,
      model: model ?? this.model,
      plate: plate ?? this.plate,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      batteryVoltage: batteryVoltage ?? this.batteryVoltage,
      connectorType: connectorType ?? this.connectorType,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'model': model,
      'plate': plate,
      'batteryPercent': batteryPercent,
      'batteryVoltage': batteryVoltage,
      'connectorType': connectorType,
    };
  }
}
