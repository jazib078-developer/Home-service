import '../models/app_user.dart';
import '../models/user_role.dart';
import '../value_objects/pakistani_phone.dart';

/// Result of requesting an OTP challenge.
final class OtpChallenge {
  const OtpChallenge({
    required this.verificationId,
    required this.phone,
    this.devCodeHint,
  });

  final String verificationId;
  final PakistaniPhone phone;

  /// Populated only in local/dev mode; always `null` in production Firebase Auth.
  final String? devCodeHint;
}

abstract interface class AuthRepository {
  AppUser? get currentUser;

  Stream<AppUser?> watchCurrentUser();

  Future<OtpChallenge> sendOtp({required PakistaniPhone phone});

  Future<AppUser> verifyOtp({
    required String verificationId,
    required String smsCode,
    required UserRole preferredRole,
    String? fullName,
    String? defaultAddress,
  });

  Future<AppUser> updateCurrentUserProfile({
    required String fullName,
    required String city,
    required String defaultAddress,
  });

  Future<List<AppUser>> listAllUsers();

  Future<AppUser> setUserBlocked({
    required String userId,
    required bool isBlocked,
  });

  Future<void> signOut();
}
