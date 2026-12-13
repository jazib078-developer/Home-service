import 'package:flutter/foundation.dart';
import 'package:home_service_core/home_service_core.dart';

final class AdminSessionController extends ChangeNotifier {
  AdminSessionController(this.backend);

  final HomeServiceBackend backend;
  AppUser? _adminUser;

  AppUser? get adminUser => _adminUser;
  bool get isSignedIn => _adminUser != null;

  Future<OtpChallenge> requestOtp(PakistaniPhone phone) {
    return backend.auth.sendOtp(phone: phone);
  }

  Future<AppUser> verifyAdminOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final user = await backend.auth.verifyOtp(
      verificationId: verificationId,
      smsCode: smsCode,
      preferredRole: UserRole.admin,
    );
    if (user.role != UserRole.admin) {
      await backend.auth.signOut();
      throw const AuthorizationException(
        'This account does not have Administrator privileges.',
      );
    }
    _adminUser = user;
    notifyListeners();
    return user;
  }

  Future<void> signOut() async {
    await backend.auth.signOut();
    _adminUser = null;
    notifyListeners();
  }
}
