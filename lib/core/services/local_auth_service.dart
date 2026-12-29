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

  static LocalUser? get currentUser => _currentUser;

  static bool get isSignedIn => _currentUser != null;

  static String? get currentUserId => _currentUser?.uid;

  static Future<void> register({
    required String email,
    required String password,
  }) async {
    _currentUser = LocalUser(
      uid: 'local-${DateTime.now().millisecondsSinceEpoch}',
      email: email.trim(),
    );
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _currentUser = LocalUser(
      uid: 'local-${email.trim().hashCode.abs()}',
      email: email.trim(),
      displayName: _currentUser?.displayName,
    );
  }

  static Future<void> updateDisplayName(String name) async {
    if (_currentUser != null) {
      _currentUser!.displayName = name.trim();
    }
  }

  static Future<void> sendPasswordResetEmail({required String email}) async {
    // No-op in local mode.
  }

  static Future<String> requestOtp({
    required String phoneNumber,
    int? forceResendingToken,
    void Function(int? resendToken)? onResendToken,
  }) async {
    onResendToken?.call(1);
    return 'local-verification-${DateTime.now().millisecondsSinceEpoch}';
  }

  static Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
    String? phoneNumber,
  }) async {
    _currentUser = LocalUser(
      uid: 'local-${DateTime.now().millisecondsSinceEpoch}',
      phoneNumber: phoneNumber,
    );
  }

  static Future<bool> hasVehicle() async => _hasVehicle;

  static void markHasVehicle([bool value = true]) {
    _hasVehicle = value;
  }

  static Future<void> signOut() async {
    _currentUser = null;
    _hasVehicle = false;
  }
}
