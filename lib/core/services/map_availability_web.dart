import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('window')
external JSObject get _window;

bool isGoogleMapsReady() {
  try {
    final authFailed = _window.getProperty<JSBoolean?>('mapsAuthFailed'.toJS);
    if (authFailed != null && authFailed.toDart) {
      return false;
    }
    final apiKey = _window.getProperty<JSString?>('MAPS_API_KEY'.toJS);
    if (apiKey == null || apiKey.toDart.trim().isEmpty) {
      return false;
    }
    final google = _window.getProperty<JSObject?>('google'.toJS);
    if (google == null) return false;
    final maps = google.getProperty<JSObject?>('maps'.toJS);
    return maps != null;
  } catch (_) {
    return false;
  }
}
