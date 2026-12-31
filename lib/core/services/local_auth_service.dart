import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'session_timeout_service.dart';

class LocalUser {
  LocalUser({
    required this.uid,
    this.email,
    this.displayName,
    this.phoneNumber,
  });

  final String uid;
  final String? email;
  String? displayName;
  final String? phoneNumber;
}

class LocalAuthService {
  LocalAuthService._();

  static LocalUser? _currentUser;
  static bool _hasVehicle = false;
  static bool _googleInitialized = false;
  static SessionTimeoutService? _sessionTimeout;
  static StreamSubscription<User?>? _authSub;

  static final ValueNotifier<bool> authStateNotifier =
      ValueNotifier<bool>(false);

  static bool get _firebaseReady => Firebase.apps.isNotEmpty;

  static void attachSessionTimeout(SessionTimeoutService? service) {
    _sessionTimeout = service;
    _initAuthListener();
    if (service != null && isSignedIn) {
      service.startSession();
    }
  }

  static void _initAuthListener() {
    if (!_firebaseReady || _authSub != null) return;
    try {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        authStateNotifier.value = user != null;
        if (user != null) {
          _sessionTimeout?.startSession();
        } else {
          _hasVehicle = false;
          _sessionTimeout?.endSession();
        }
      });
    } catch (_) {
      // Fall back to local auth state if FirebaseAuth is misconfigured.
    }
  }

  static LocalUser? get currentUser {
    if (_firebaseReady) {
      try {
        final fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser == null) return null;
        return LocalUser(
          uid: fbUser.uid,
          email: fbUser.email,
          displayName: fbUser.displayName,
          phoneNumber: fbUser.phoneNumber,
        );
      } catch (_) {
        // Fall back to local user if FirebaseAuth is unavailable.
      }
    }
    return _currentUser;
  }

  static bool get isSignedIn => currentUser != null;

  static String? get currentUserId => currentUser?.uid;

  /// Restores persisted Firebase Auth state on cold start (including Web
  /// IndexedDB persistence) and returns whether a user is signed in.
  static Future<bool> restoreSession() async {
    if (!_firebaseReady) return isSignedIn;
    if (kIsWeb) {
      try {
        await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
      } catch (_) {
        // Ignore if persistence is already configured or unsupported.
      }
    }
    if (FirebaseAuth.instance.currentUser == null) {
      try {
        await FirebaseAuth.instance
            .authStateChanges()
            .first
            .timeout(const Duration(milliseconds: 1500));
      } catch (_) {
        // Timed out or offline; rely on currentUser state.
      }
    }
    final signedIn = isSignedIn;
    authStateNotifier.value = signedIn;
    if (signedIn) {
      _sessionTimeout?.startSession();
    }
    return signedIn;
  }

  static Future<void> register({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (_firebaseReady) {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
    } else {
      _currentUser = LocalUser(
        uid: 'local-${DateTime.now().millisecondsSinceEpoch}',
        email: trimmedEmail,
      );
    }
    authStateNotifier.value = true;
    _sessionTimeout?.startSession();
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (_firebaseReady) {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
    } else {
      _currentUser = LocalUser(
        uid: 'local-${trimmedEmail.hashCode.abs()}',
        email: trimmedEmail,
        displayName: _currentUser?.displayName,
      );
    }
    authStateNotifier.value = true;
    _sessionTimeout?.startSession();
  }

  static Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (_firebaseReady) {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(trimmed);
      await FirebaseAuth.instance.currentUser?.reload();
    } else if (_currentUser != null) {
      _currentUser!.displayName = trimmed;
    }
  }

  static Future<void> sendPasswordResetEmail({required String email}) async {
    final trimmedEmail = email.trim();
    if (_firebaseReady) {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: trimmedEmail);
    }
  }

  static Future<String> requestOtp({
    required String phoneNumber,
    int? forceResendingToken,
    void Function(int? resendToken)? onResendToken,
  }) async {
    if (_firebaseReady) {
      final completer = Completer<String>();
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        forceResendingToken: forceResendingToken,
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          authStateNotifier.value = true;
          _sessionTimeout?.startSession();
          if (!completer.isCompleted) completer.complete('');
        },
        verificationFailed: (e) {
          if (!completer.isCompleted) completer.completeError(e);
        },
        codeSent: (verificationId, resendToken) {
          onResendToken?.call(resendToken);
          if (!completer.isCompleted) completer.complete(verificationId);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          if (!completer.isCompleted) completer.complete(verificationId);
        },
      );
      return completer.future;
    }
    onResendToken?.call(1);
    return 'local-verification-${DateTime.now().millisecondsSinceEpoch}';
  }

  static Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
    String? phoneNumber,
  }) async {
    if (_firebaseReady) {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    } else {
      _currentUser = LocalUser(
        uid: 'local-${DateTime.now().millisecondsSinceEpoch}',
        phoneNumber: phoneNumber,
      );
    }
    authStateNotifier.value = true;
    _sessionTimeout?.startSession();
  }

  static Future<void> signInWithGoogle() async {
    if (_firebaseReady) {
      UserCredential credential;
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..setCustomParameters({'prompt': 'select_account'});
        credential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize();
          _googleInitialized = true;
        }
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw StateError('Google sign-in did not return an ID token.');
        }
        final oauthCredential = GoogleAuthProvider.credential(idToken: idToken);
        credential = await FirebaseAuth.instance.signInWithCredential(
          oauthCredential,
        );
      }
      final user = credential.user;
      if (user == null) {
        throw StateError('Google sign-in did not return a user.');
      }
    } else {
      _currentUser = LocalUser(
        uid: 'local-google-${DateTime.now().millisecondsSinceEpoch}',
        email: 'driver@nexvolt.app',
        displayName: 'Google Driver',
      );
    }
    authStateNotifier.value = true;
    _sessionTimeout?.startSession();
  }

  /// Checks whether the authenticated user has at least one persisted vehicle
  /// in Firestore (`users/{uid}/vehicles`), falling back to local flag in tests.
  static Future<bool> hasVehicle() async {
    if (_hasVehicle) return true;
    final uid = currentUserId;
    if (uid == null) return false;

    if (_firebaseReady) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('vehicles')
            .limit(1)
            .get();
        _hasVehicle = snap.docs.isNotEmpty;
        return _hasVehicle;
      } catch (_) {
        return _hasVehicle;
      }
    }
    return _hasVehicle;
  }

  static void markHasVehicle([bool value = true]) {
    _hasVehicle = value;
  }

  static Future<void> signOut() async {
    if (_firebaseReady) {
      if (!kIsWeb && _googleInitialized) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Ignore Google sign-out errors.
        }
      }
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {
        // Ignore Firebase sign-out errors in offline mode.
      }
    }
    _currentUser = null;
    _hasVehicle = false;
    authStateNotifier.value = false;
    _sessionTimeout?.endSession();
  }
}
