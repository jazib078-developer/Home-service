import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:home_service_core/home_service_core.dart';

/// Holds the active authenticated user session and coordinates OTP sign-in.
final class SessionController extends ChangeNotifier {
  SessionController(this.backend) {
    _userSub = backend.auth.watchCurrentUser().listen(
      (user) {
        if (_currentUser?.id != user?.id ||
            _currentUser?.role != user?.role ||
            _currentUser?.fullName != user?.fullName ||
            _currentUser?.isBlocked != user?.isBlocked ||
            _currentUser?.defaultAddress != user?.defaultAddress) {
          _currentUser = user;
          notifyListeners();
        }
      },
      onError: (_) {},
    );
  }

  final HomeServiceBackend backend;
  StreamSubscription<AppUser?>? _userSub;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  bool get isAuthenticated => _currentUser != null;

  Future<OtpChallenge> requestOtp(PakistaniPhone phone) {
    return backend.auth.sendOtp(phone: phone);
  }

  Future<AppUser> completeOtpLogin({
    required String verificationId,
    required String smsCode,
    required UserRole preferredRole,
    String? fullName,
    String? defaultAddress,
  }) async {
    final user = await backend.auth.verifyOtp(
      verificationId: verificationId,
      smsCode: smsCode,
      preferredRole: preferredRole,
      fullName: fullName,
      defaultAddress: defaultAddress,
    );
    _currentUser = user;
    notifyListeners();
    return user;
  }

  Future<AppUser> updateProfile({
    required String fullName,
    required String city,
    required String defaultAddress,
  }) async {
    final updated = await backend.auth.updateCurrentUserProfile(
      fullName: fullName,
      city: city,
      defaultAddress: defaultAddress,
    );
    _currentUser = updated;
    notifyListeners();
    return updated;
  }

  Future<void> signOut() async {
    await backend.auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_userSub?.cancel());
    super.dispose();
  }
}
