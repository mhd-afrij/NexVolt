import 'map_availability_stub.dart'
    if (dart.library.js_interop) 'map_availability_web.dart' as impl;

/// Checks whether Google Maps is configured and ready to render on the current platform.
class MapAvailability {
  MapAvailability._();

  static bool get isSupported => impl.isGoogleMapsReady();
}
