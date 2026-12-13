import '../value_objects/pakistani_phone.dart';
import 'json_read.dart';
import 'user_role.dart';

/// Authenticated platform user record stored in `users/{uid}`.
final class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.city,
    required this.defaultAddress,
    required this.isBlocked,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final PakistaniPhone phone;
  final UserRole role;
  final String city;
  final String defaultAddress;
  final bool isBlocked;
  final DateTime createdAt;

  AppUser copyWith({
    String? fullName,
    UserRole? role,
    String? city,
    String? defaultAddress,
    bool? isBlocked,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone,
      role: role ?? this.role,
      city: city ?? this.city,
      defaultAddress: defaultAddress ?? this.defaultAddress,
      isBlocked: isBlocked ?? this.isBlocked,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'fullName': fullName,
        'phone': phone.e164,
        'role': role.wireName,
        'city': city,
        'defaultAddress': defaultAddress,
        'isBlocked': isBlocked,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, Object?> json) {
    return AppUser(
      id: readString(json, 'id'),
      fullName: readString(json, 'fullName'),
      phone: PakistaniPhone.parse(readString(json, 'phone')),
      role: UserRole.fromWireName(readString(json, 'role', fallback: 'customer')),
      city: readString(json, 'city', fallback: 'Faisalabad'),
      defaultAddress: readString(json, 'defaultAddress'),
      isBlocked: readBool(json, 'isBlocked'),
      createdAt: readDateTime(json, 'createdAt'),
    );
  }
}
