import '../value_objects/cnic_number.dart';
import '../value_objects/pakistani_phone.dart';
import 'json_read.dart';
import 'service_category.dart';
import 'verification_status.dart';

/// Registered technician profile stored in `workers/{uid}`.
final class WorkerProfile {
  const WorkerProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.cnic,
    required this.primaryCategory,
    required this.experienceYears,
    required this.serviceArea,
    required this.bio,
    required this.photoReference,
    required this.verificationStatus,
    required this.isAvailable,
    required this.isBlocked,
    required this.ratingAverage,
    required this.ratingCount,
    required this.completedJobsCount,
    required this.createdAt,
    required this.updatedAt,
    this.rejectionReason,
  });

  final String id;
  final String fullName;
  final PakistaniPhone phone;
  final CnicNumber cnic;
  final ServiceCategory primaryCategory;
  final int experienceYears;
  final String serviceArea;
  final String bio;
  final String photoReference;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final bool isAvailable;
  final bool isBlocked;
  final double ratingAverage;
  final int ratingCount;
  final int completedJobsCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Only admin-approved, unblocked, available workers may appear in booking search.
  bool get isEligibleForBooking =>
      verificationStatus == VerificationStatus.approved &&
      !isBlocked &&
      isAvailable;

  /// Approved and unblocked workers can accept/complete assigned orders.
  bool get canOperate =>
      verificationStatus == VerificationStatus.approved && !isBlocked;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'W';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  WorkerProfile copyWith({
    String? fullName,
    CnicNumber? cnic,
    ServiceCategory? primaryCategory,
    int? experienceYears,
    String? serviceArea,
    String? bio,
    String? photoReference,
    VerificationStatus? verificationStatus,
    String? rejectionReason,
    bool clearRejectionReason = false,
    bool? isAvailable,
    bool? isBlocked,
    double? ratingAverage,
    int? ratingCount,
    int? completedJobsCount,
    DateTime? updatedAt,
  }) {
    return WorkerProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone,
      cnic: cnic ?? this.cnic,
      primaryCategory: primaryCategory ?? this.primaryCategory,
      experienceYears: experienceYears ?? this.experienceYears,
      serviceArea: serviceArea ?? this.serviceArea,
      bio: bio ?? this.bio,
      photoReference: photoReference ?? this.photoReference,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
      isAvailable: isAvailable ?? this.isAvailable,
      isBlocked: isBlocked ?? this.isBlocked,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      completedJobsCount: completedJobsCount ?? this.completedJobsCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'fullName': fullName,
        'phone': phone.e164,
        'cnic': cnic.formatted,
        'primaryCategory': primaryCategory.wireName,
        'experienceYears': experienceYears,
        'serviceArea': serviceArea,
        'bio': bio,
        'photoReference': photoReference,
        'verificationStatus': verificationStatus.wireName,
        'rejectionReason': rejectionReason,
        'isAvailable': isAvailable,
        'isBlocked': isBlocked,
        'ratingAverage': ratingAverage,
        'ratingCount': ratingCount,
        'completedJobsCount': completedJobsCount,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WorkerProfile.fromJson(Map<String, Object?> json) {
    final reasonRaw = json['rejectionReason'];
    return WorkerProfile(
      id: readString(json, 'id'),
      fullName: readString(json, 'fullName'),
      phone: PakistaniPhone.parse(readString(json, 'phone')),
      cnic: CnicNumber.parse(readString(json, 'cnic')),
      primaryCategory: ServiceCategory.fromWireName(
        readString(json, 'primaryCategory'),
      ),
      experienceYears: readInt(json, 'experienceYears'),
      serviceArea: readString(json, 'serviceArea', fallback: 'Faisalabad'),
      bio: readString(json, 'bio'),
      photoReference: readString(json, 'photoReference'),
      verificationStatus: VerificationStatus.fromWireName(
        readString(json, 'verificationStatus', fallback: 'pending'),
      ),
      rejectionReason: reasonRaw is String && reasonRaw.isNotEmpty
          ? reasonRaw
          : null,
      isAvailable: readBool(json, 'isAvailable', fallback: true),
      isBlocked: readBool(json, 'isBlocked'),
      ratingAverage: readDouble(json, 'ratingAverage', fallback: 0),
      ratingCount: readInt(json, 'ratingCount'),
      completedJobsCount: readInt(json, 'completedJobsCount'),
      createdAt: readDateTime(json, 'createdAt'),
      updatedAt: readDateTime(json, 'updatedAt'),
    );
  }
}
