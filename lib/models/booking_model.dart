class BookingModel {
  const BookingModel({
    required this.id,
    required this.stationName,
    required this.scheduledAt,
    required this.status,
    this.amountLkr = 350,
    this.energyKwh,
  });

  final String id;
  final String stationName;
  final DateTime scheduledAt;
  final String status; // reserved | completed | cancelled
  final double amountLkr;
  final double? energyKwh;

  BookingModel copyWith({
    String? id,
    String? stationName,
    DateTime? scheduledAt,
    String? status,
    double? amountLkr,
    double? energyKwh,
  }) {
    return BookingModel(
      id: id ?? this.id,
      stationName: stationName ?? this.stationName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      amountLkr: amountLkr ?? this.amountLkr,
      energyKwh: energyKwh ?? this.energyKwh,
    );
  }

  factory BookingModel.fromMap(String id, Map<String, dynamic> map) {
    final raw = map['scheduledAt'];
    DateTime parsed;
    if (raw is DateTime) {
      parsed = raw;
    } else if (raw is int) {
      parsed = DateTime.fromMillisecondsSinceEpoch(raw);
    } else if (raw is String) {
      parsed = DateTime.tryParse(raw) ?? DateTime.now();
    } else {
      parsed = DateTime.now();
    }

    return BookingModel(
      id: id,
      stationName: map['stationName'] as String? ?? 'Charging Station',
      scheduledAt: parsed,
      status: map['status'] as String? ?? 'reserved',
      amountLkr: (map['amountLkr'] as num?)?.toDouble() ?? 350,
      energyKwh: (map['energyKwh'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stationName': stationName,
      'scheduledAt': scheduledAt.toIso8601String(),
      'status': status,
      'amountLkr': amountLkr,
      if (energyKwh != null) 'energyKwh': energyKwh,
    };
  }
}
