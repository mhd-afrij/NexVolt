// Shared EV catalog used by onboarding and the vehicle edit screen.
const List<Map<String, String>> vehicleCatalog = [
  {
    'vehicle': 'Tesla Model 3',
    'type': 'Car',
    'battery_voltage': '350-400V',
    'connector': 'Type 2 / CCS',
    'image': 'assets/vehicles/ev_sedan.jpg',
  },
  {
    'vehicle': 'Nissan Leaf',
    'type': 'Car',
    'battery_voltage': '350V',
    'connector': 'CHAdeMO',
    'image': 'assets/vehicles/ev_hatchback.jpg',
  },
  {
    'vehicle': 'Hyundai Kona Electric',
    'type': 'Car',
    'battery_voltage': '356V',
    'connector': 'Type 2 / CCS',
    'image': 'assets/vehicles/ev_hatchback.jpg',
  },
  {
    'vehicle': 'MG ZS EV',
    'type': 'Car',
    'battery_voltage': '350V',
    'connector': 'Type 2 / CCS',
    'image': 'assets/vehicles/ev_suv.jpg',
  },
  {
    'vehicle': 'BYD Atto 3',
    'type': 'Car',
    'battery_voltage': '400V',
    'connector': 'Type 2 / CCS',
    'image': 'assets/vehicles/ev_suv.jpg',
  },
  {
    'vehicle': 'Tata Nexon EV',
    'type': 'Car',
    'battery_voltage': '300-400V',
    'connector': 'Type 2 / CCS',
    'image': 'assets/vehicles/ev_suv.jpg',
  },
  {
    'vehicle': 'Ather 450X',
    'type': 'Bike',
    'battery_voltage': '51V',
    'connector': 'Proprietary',
    'image': 'assets/vehicles/ev_scooter.jpg',
  },
  {
    'vehicle': 'Ola S1 Pro',
    'type': 'Bike',
    'battery_voltage': '48V',
    'connector': 'Proprietary',
    'image': 'assets/vehicles/ev_scooter.jpg',
  },
  {
    'vehicle': 'TVS iQube',
    'type': 'Bike',
    'battery_voltage': '48V',
    'connector': 'Portable Charger',
    'image': 'assets/vehicles/ev_scooter.jpg',
  },
];

/// Catalog model names, sorted, for dropdowns.
List<String> catalogModels() {
  final names = <String>{for (final spec in vehicleCatalog) spec['vehicle']!};
  return names.toList()..sort();
}

/// Catalog connector types, sorted, for dropdowns.
List<String> catalogConnectors() {
  final connectors = <String>{
    for (final spec in vehicleCatalog)
      if ((spec['connector'] ?? '').isNotEmpty) spec['connector']!,
  };
  return connectors.toList()..sort();
}

/// Catalog spec for a model name, or null when the model is not in the catalog.
Map<String, String>? catalogSpecFor(String model) {
  for (final spec in vehicleCatalog) {
    if (spec['vehicle'] == model) return spec;
  }
  return null;
}
