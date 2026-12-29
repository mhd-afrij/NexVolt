import 'dart:async';

import 'package:flutter/foundation.dart';

/// Manages automatic sign-out after a configurable inactivity duration
/// (defaulting to 15 minutes).
class SessionTimeoutService {
  SessionTimeoutService({
    this.timeout = const Duration(minutes: 15),
    this.onSessionExpired,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration timeout;
  VoidCallback? onSessionExpired;
  final DateTime Function() _clock;

  Timer? _timer;
  DateTime? _lastActivityAt;
  bool _isActive = false;

  bool get isActive => _isActive;
  DateTime? get lastActivityAt => _lastActivityAt;

  /// Begins tracking a signed-in session and schedules expiration.
  void startSession() {
    _isActive = true;
    _lastActivityAt = _clock();
    _scheduleTimer(timeout);
  }

  /// Resets the inactivity countdown when the user interacts with the app.
  void recordActivity() {
    if (!_isActive) return;
    _lastActivityAt = _clock();
    _scheduleTimer(timeout);
  }

  /// Checks whether the elapsed wall-clock time since last activity has
  /// reached [timeout] (useful when resuming from background/sleep).
  void checkExpiration() {
    if (!_isActive || _lastActivityAt == null) return;
    final elapsed = _clock().difference(_lastActivityAt!);
    if (elapsed >= timeout) {
      _expireNow();
    } else {
      _scheduleTimer(timeout - elapsed);
    }
  }

  /// Cancels any active session timer (e.g. on manual sign-out).
  void endSession() {
    _isActive = false;
    _lastActivityAt = null;
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleTimer(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, _expireNow);
  }

  void _expireNow() {
    if (!_isActive) return;
    endSession();
    onSessionExpired?.call();
  }

  void dispose() {
    endSession();
    onSessionExpired = null;
  }
}
