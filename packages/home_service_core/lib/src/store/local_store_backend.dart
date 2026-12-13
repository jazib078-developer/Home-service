import 'dart:async';

import '../errors/domain_exception.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/booking_status.dart';
import '../models/json_read.dart';
import '../models/service_category.dart';
import '../models/service_item.dart';
import '../models/user_role.dart';
import '../models/verification_status.dart';
import '../models/worker_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/home_service_backend.dart';
import '../repositories/notification_repository.dart';
import '../repositories/service_catalog_repository.dart';
import '../repositories/worker_repository.dart';
import '../seed/initial_seed_data.dart';
import '../value_objects/cnic_number.dart';
import '../value_objects/money_pkr.dart';
import '../value_objects/pakistani_phone.dart';

/// Deterministic, rule-enforcing repository backend backed by in-memory collections
/// with JSON snapshot export/import for tests and local HTTP dev server persistence.
final class LocalStoreBackend
    implements
        HomeServiceBackend,
        AuthRepository,
        ServiceCatalogRepository,
        WorkerRepository,
        BookingRepository,
        NotificationRepository {
  LocalStoreBackend({
    bool seedInitialData = true,
    DateTime Function()? clock,
    void Function(Map<String, Object?> snapshot)? onMutated,
  })  : _clock = clock ?? DateTime.now,
        _onMutated = onMutated {
    if (seedInitialData) {
      for (final s in InitialSeedData.services()) {
        _services[s.id] = s;
      }
      for (final u in InitialSeedData.users()) {
        _users[u.id] = u;
      }
      for (final w in InitialSeedData.workers()) {
        _workers[w.id] = w;
      }
      for (final b in InitialSeedData.bookings()) {
        _bookings[b.id] = b;
      }
      for (final n in InitialSeedData.notifications()) {
        _notifications[n.id] = n;
      }
    }
  }

  /// Dev OTP accepted for local simulation when SMS billing is disabled.
  static const String devOtpCode = '123456';

  final DateTime Function() _clock;
  final void Function(Map<String, Object?> snapshot)? _onMutated;
  final StreamController<int> _changes = StreamController<int>.broadcast();

  final Map<String, AppUser> _users = <String, AppUser>{};
  final Map<String, ServiceItem> _services = <String, ServiceItem>{};
  final Map<String, WorkerProfile> _workers = <String, WorkerProfile>{};
  final Map<String, Booking> _bookings = <String, Booking>{};
  final Map<String, AppNotification> _notifications =
      <String, AppNotification>{};
  final Map<String, PakistaniPhone> _pendingChallenges =
      <String, PakistaniPhone>{};

  String? _currentUserId;
  int _idCounter = 100;
  int _revision = 0;

  @override
  AuthRepository get auth => this;
  @override
  ServiceCatalogRepository get services => this;
  @override
  WorkerRepository get workers => this;
  @override
  BookingRepository get bookings => this;
  @override
  NotificationRepository get notifications => this;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '$prefix-${_clock().millisecondsSinceEpoch}-$_idCounter';
  }

  void _emitChange() {
    _revision += 1;
    if (!_changes.isClosed) {
      _changes.add(_revision);
    }
    _onMutated?.call(exportSnapshot());
  }

  Stream<T> _watchState<T>(T Function() selector) {
    return Stream<T>.multi((controller) {
      controller.add(selector());
      final sub = _changes.stream.listen((_) {
        if (!controller.isClosed) {
          controller.add(selector());
        }
      });
      controller.onCancel = sub.cancel;
    });
  }

  // ---------------------------------------------------------------------------
  // Snapshot import / export
  // ---------------------------------------------------------------------------

  Map<String, Object?> exportSnapshot() => {
        'users': _users.values.map((e) => e.toJson()).toList(),
        'services': _services.values.map((e) => e.toJson()).toList(),
        'workers': _workers.values.map((e) => e.toJson()).toList(),
        'bookings': _bookings.values.map((e) => e.toJson()).toList(),
        'notifications': _notifications.values.map((e) => e.toJson()).toList(),
      };

  void importSnapshot(Map<String, Object?> snapshot) {
    _users.clear();
    _services.clear();
    _workers.clear();
    _bookings.clear();
    _notifications.clear();

    for (final raw in _listOfMaps(snapshot['users'])) {
      final user = AppUser.fromJson(raw);
      _users[user.id] = user;
    }
    for (final raw in _listOfMaps(snapshot['services'])) {
      final service = ServiceItem.fromJson(raw);
      _services[service.id] = service;
    }
    for (final raw in _listOfMaps(snapshot['workers'])) {
      final worker = WorkerProfile.fromJson(raw);
      _workers[worker.id] = worker;
    }
    for (final raw in _listOfMaps(snapshot['bookings'])) {
      final booking = Booking.fromJson(raw);
      _bookings[booking.id] = booking;
    }
    for (final raw in _listOfMaps(snapshot['notifications'])) {
      final notification = AppNotification.fromJson(raw);
      _notifications[notification.id] = notification;
    }

    _revision += 1;
    if (!_changes.isClosed) {
      _changes.add(_revision);
    }
  }

  static List<Map<String, Object?>> _listOfMaps(Object? raw) {
    if (raw is! List) return const [];
    return raw.map(toStringObjectMap).toList();
  }

  // ---------------------------------------------------------------------------
  // AuthRepository
  // ---------------------------------------------------------------------------

  @override
  AppUser? get currentUser =>
      _currentUserId == null ? null : _users[_currentUserId];

  @override
  Stream<AppUser?> watchCurrentUser() => _watchState(() => currentUser);

  @override
  Future<OtpChallenge> sendOtp({required PakistaniPhone phone}) async {
    final verificationId = _nextId('otp');
    _pendingChallenges[verificationId] = phone;
    return OtpChallenge(
      verificationId: verificationId,
      phone: phone,
      devCodeHint: devOtpCode,
    );
  }

  @override
  Future<AppUser> verifyOtp({
    required String verificationId,
    required String smsCode,
    required UserRole preferredRole,
    String? fullName,
    String? defaultAddress,
  }) async {
    final phone = _pendingChallenges[verificationId];
    if (phone == null) {
      throw const AuthenticationException(
        'OTP session expired. Request a new code.',
        code: 'otp_expired',
      );
    }
    if (smsCode.trim() != devOtpCode) {
      throw const AuthenticationException(
        'Invalid OTP code. Enter the 6-digit code sent to your mobile.',
        code: 'invalid_otp',
      );
    }
    _pendingChallenges.remove(verificationId);

    final existing = _users.values
        .where((u) => u.phone == phone)
        .cast<AppUser?>()
        .firstOrNull;

    if (existing != null) {
      if (existing.isBlocked) {
        throw const AuthorizationException(
          'Your account has been blocked by the administrator.',
          code: 'account_blocked',
        );
      }
      _currentUserId = existing.id;
      _emitChange();
      return existing;
    }

    if (preferredRole == UserRole.admin) {
      throw const AuthorizationException(
        'Admin accounts cannot be self-registered.',
        code: 'admin_signup_forbidden',
      );
    }

    final trimmedName = (fullName ?? '').trim();
    if (trimmedName.length < 2) {
      throw const ValidationException(
        'Enter your full name to complete registration.',
      );
    }

    final user = AppUser(
      id: _nextId('usr'),
      fullName: trimmedName,
      phone: phone,
      role: preferredRole,
      city: 'Faisalabad',
      defaultAddress: (defaultAddress ?? '').trim(),
      isBlocked: false,
      createdAt: _clock(),
    );
    _users[user.id] = user;
    _currentUserId = user.id;
    _emitChange();
    return user;
  }

  @override
  Future<AppUser> updateCurrentUserProfile({
    required String fullName,
    required String city,
    required String defaultAddress,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw const AuthenticationException('Sign in required.');
    }
    final cleanName = fullName.trim();
    if (cleanName.length < 2) {
      throw const ValidationException('Name must be at least 2 characters.');
    }
    final updated = user.copyWith(
      fullName: cleanName,
      city: city.trim().isEmpty ? 'Faisalabad' : city.trim(),
      defaultAddress: defaultAddress.trim(),
    );
    _users[updated.id] = updated;
    _emitChange();
    return updated;
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final items = _users.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Future<AppUser> setUserBlocked({
    required String userId,
    required bool isBlocked,
  }) async {
    final user = _users[userId];
    if (user == null) {
      throw const NotFoundException('User not found.');
    }
    if (user.role == UserRole.admin && isBlocked) {
      throw const ValidationException('Admin account cannot be blocked.');
    }
    final updated = user.copyWith(isBlocked: isBlocked);
    _users[userId] = updated;

    final worker = _workers[userId];
    if (worker != null) {
      _workers[userId] = worker.copyWith(
        isBlocked: isBlocked,
        updatedAt: _clock(),
      );
    }
    _emitChange();
    return updated;
  }

  @override
  Future<void> signOut() async {
    _currentUserId = null;
    _emitChange();
  }

  // ---------------------------------------------------------------------------
  // ServiceCatalogRepository
  // ---------------------------------------------------------------------------

  List<ServiceItem> _selectServices({required bool activeOnly}) {
    final list = _services.values
        .where((s) => !activeOnly || s.isActive)
        .toList()
      ..sort((a, b) {
        final catCmp = a.category.index.compareTo(b.category.index);
        return catCmp != 0 ? catCmp : a.title.compareTo(b.title);
      });
    return list;
  }

  @override
  Stream<List<ServiceItem>> watchServices({bool activeOnly = true}) =>
      _watchState(() => _selectServices(activeOnly: activeOnly));

  @override
  Future<List<ServiceItem>> listServices({bool activeOnly = true}) async =>
      _selectServices(activeOnly: activeOnly);

  @override
  Future<ServiceItem> createService({
    required String title,
    required ServiceCategory category,
    required MoneyPkr fixedPrice,
    required int estimatedDurationMinutes,
    required String description,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.length < 3) {
      throw const ValidationException('Service title must be at least 3 characters.');
    }
    if (fixedPrice.amount <= 0) {
      throw const ValidationException('Fixed price must be greater than PKR 0.');
    }
    if (estimatedDurationMinutes < 15) {
      throw const ValidationException('Duration must be at least 15 minutes.');
    }

    final item = ServiceItem(
      id: _nextId('svc'),
      title: cleanTitle,
      category: category,
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
      description: description.trim(),
      isActive: true,
    );
    _services[item.id] = item;
    _emitChange();
    return item;
  }

  @override
  Future<ServiceItem> updateService(ServiceItem service) async {
    if (!_services.containsKey(service.id)) {
      throw const NotFoundException('Service not found.');
    }
    if (service.title.trim().length < 3) {
      throw const ValidationException('Service title must be at least 3 characters.');
    }
    if (service.fixedPrice.amount <= 0) {
      throw const ValidationException('Fixed price must be greater than PKR 0.');
    }
    _services[service.id] = service;
    _emitChange();
    return service;
  }

  // ---------------------------------------------------------------------------
  // WorkerRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<WorkerProfile>> watchEligibleWorkers({
    ServiceCategory? category,
  }) =>
      _watchState(() {
        final list = _workers.values.where((w) {
          if (!w.isEligibleForBooking) return false;
          if (category != null && w.primaryCategory != category) return false;
          return true;
        }).toList()
          ..sort((a, b) => b.ratingAverage.compareTo(a.ratingAverage));
        return list;
      });

  @override
  Stream<List<WorkerProfile>> watchAllWorkers() => _watchState(() {
        final list = _workers.values.toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return list;
      });

  @override
  Stream<WorkerProfile?> watchWorkerById(String workerId) =>
      _watchState(() => _workers[workerId]);

  @override
  Future<WorkerProfile?> getWorkerById(String workerId) async =>
      _workers[workerId];

  @override
  Future<WorkerProfile> submitWorkerProfile({
    required String userId,
    required String fullName,
    required CnicNumber cnic,
    required ServiceCategory primaryCategory,
    required int experienceYears,
    required String serviceArea,
    required String bio,
    required String photoReference,
  }) async {
    final user = _users[userId];
    if (user == null) {
      throw const NotFoundException('User account not found.');
    }
    if (user.isBlocked) {
      throw const AuthorizationException('Blocked accounts cannot apply as workers.');
    }
    final cleanName = fullName.trim();
    if (cleanName.length < 2) {
      throw const ValidationException('Enter your full name.');
    }
    if (experienceYears < 0 || experienceYears > 60) {
      throw const ValidationException('Experience years must be between 0 and 60.');
    }
    if (serviceArea.trim().length < 3) {
      throw const ValidationException('Specify your service area in Faisalabad.');
    }

    // Prevent duplicate CNIC registration across different accounts.
    final cnicConflict = _workers.values.any(
      (w) => w.id != userId && w.cnic == cnic,
    );
    if (cnicConflict) {
      throw const ValidationException(
        'This CNIC is already registered to another worker account.',
        code: 'duplicate_cnic',
      );
    }

    final now = _clock();
    final existing = _workers[userId];
    final nextProfile = WorkerProfile(
      id: userId,
      fullName: cleanName,
      phone: user.phone,
      cnic: cnic,
      primaryCategory: primaryCategory,
      experienceYears: experienceYears,
      serviceArea: serviceArea.trim(),
      bio: bio.trim(),
      photoReference: photoReference.trim().isEmpty
          ? 'worker_photo_$userId'
          : photoReference.trim(),
      // Editing CNIC/category resets verification back to pending for admin check.
      verificationStatus: existing != null &&
              existing.verificationStatus == VerificationStatus.approved &&
              existing.cnic == cnic &&
              existing.primaryCategory == primaryCategory
          ? VerificationStatus.approved
          : VerificationStatus.pending,
      rejectionReason: null,
      isAvailable: existing?.isAvailable ?? true,
      isBlocked: existing?.isBlocked ?? false,
      ratingAverage: existing?.ratingAverage ?? 0,
      ratingCount: existing?.ratingCount ?? 0,
      completedJobsCount: existing?.completedJobsCount ?? 0,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    _workers[userId] = nextProfile;
    if (user.role == UserRole.customer) {
      _users[userId] = user.copyWith(role: UserRole.worker, fullName: cleanName);
    }
    _emitChange();
    return nextProfile;
  }

  @override
  Future<WorkerProfile> setAvailability({
    required String workerId,
    required bool isAvailable,
  }) async {
    final worker = _workers[workerId];
    if (worker == null) {
      throw const NotFoundException('Worker profile not found.');
    }
    if (!worker.canOperate) {
      throw const AuthorizationException(
        'Only CNIC-verified active workers can toggle availability.',
      );
    }
    final updated = worker.copyWith(
      isAvailable: isAvailable,
      updatedAt: _clock(),
    );
    _workers[workerId] = updated;
    _emitChange();
    return updated;
  }

  @override
  Future<WorkerProfile> approveWorker(String workerId) async {
    final worker = _workers[workerId];
    if (worker == null) {
      throw const NotFoundException('Worker profile not found.');
    }
    final now = _clock();
    final updated = worker.copyWith(
      verificationStatus: VerificationStatus.approved,
      clearRejectionReason: true,
      updatedAt: now,
    );
    _workers[workerId] = updated;
    _addNotification(
      recipientId: workerId,
      type: 'worker_verified',
      title: 'CNIC Verified',
      body: 'Your CNIC has been approved by Admin. You can now receive bookings.',
      at: now,
    );
    _emitChange();
    return updated;
  }

  @override
  Future<WorkerProfile> rejectWorker({
    required String workerId,
    required String reason,
  }) async {
    final worker = _workers[workerId];
    if (worker == null) {
      throw const NotFoundException('Worker profile not found.');
    }
    final cleanReason = reason.trim();
    if (cleanReason.length < 4) {
      throw const ValidationException('Provide a clear rejection reason.');
    }
    final now = _clock();
    final updated = worker.copyWith(
      verificationStatus: VerificationStatus.rejected,
      rejectionReason: cleanReason,
      updatedAt: now,
    );
    _workers[workerId] = updated;
    _addNotification(
      recipientId: workerId,
      type: 'worker_rejected',
      title: 'Verification Requires Attention',
      body: 'Your worker verification was rejected. Reason: $cleanReason',
      at: now,
    );
    _emitChange();
    return updated;
  }

  @override
  Future<WorkerProfile> setWorkerBlocked({
    required String workerId,
    required bool isBlocked,
  }) async {
    final worker = _workers[workerId];
    if (worker == null) {
      throw const NotFoundException('Worker profile not found.');
    }
    final updated = worker.copyWith(
      isBlocked: isBlocked,
      updatedAt: _clock(),
    );
    _workers[workerId] = updated;

    final user = _users[workerId];
    if (user != null) {
      _users[workerId] = user.copyWith(isBlocked: isBlocked);
    }
    _emitChange();
    return updated;
  }

  // ---------------------------------------------------------------------------
  // BookingRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) =>
      _watchState(() {
        final list = _bookings.values
            .where((b) => b.customerId == customerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Stream<List<Booking>> watchWorkerBookings(String workerId) =>
      _watchState(() {
        final list = _bookings.values
            .where((b) => b.workerId == workerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Stream<List<Booking>> watchAllBookings() => _watchState(() {
        final list = _bookings.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<Booking> createBooking({
    required String customerId,
    required String workerId,
    required String serviceId,
    required String scheduledDate,
    required String timeSlot,
    required String address,
    String notes = '',
  }) async {
    final customer = _users[customerId];
    if (customer == null) {
      throw const NotFoundException('Customer account not found.');
    }
    if (customer.isBlocked) {
      throw const AuthorizationException('Blocked accounts cannot create bookings.');
    }
    if (customerId == workerId) {
      throw const ValidationException('You cannot book yourself.');
    }

    final service = _services[serviceId];
    if (service == null || !service.isActive) {
      throw const NotFoundException('Selected service is unavailable.');
    }

    final worker = _workers[workerId];
    if (worker == null) {
      throw const NotFoundException('Selected worker does not exist.');
    }
    if (worker.verificationStatus != VerificationStatus.approved) {
      throw const AuthorizationException(
        'Only CNIC-verified workers can be booked.',
        code: 'worker_not_verified',
      );
    }
    if (worker.isBlocked) {
      throw const AuthorizationException(
        'Selected worker account is currently blocked.',
        code: 'worker_blocked',
      );
    }
    if (!worker.isAvailable) {
      throw const ValidationException(
        'Selected worker is currently unavailable.',
        code: 'worker_unavailable',
      );
    }
    if (worker.primaryCategory != service.category) {
      throw ValidationException(
        '${worker.fullName} specializes in ${worker.primaryCategory.displayLabel}, not ${service.category.displayLabel}.',
      );
    }

    final cleanAddress = address.trim();
    if (cleanAddress.length < 6) {
      throw const ValidationException('Enter a complete house/street address.');
    }
    if (scheduledDate.trim().isEmpty || timeSlot.trim().isEmpty) {
      throw const ValidationException('Select both date and time slot.');
    }

    final now = _clock();
    final booking = Booking(
      id: _nextId('bk'),
      customerId: customer.id,
      customerName: customer.fullName,
      customerPhone: customer.phone,
      workerId: worker.id,
      workerName: worker.fullName,
      serviceId: service.id,
      serviceTitle: service.title,
      category: service.category,
      fixedPrice: service.fixedPrice,
      scheduledDate: scheduledDate.trim(),
      timeSlot: timeSlot.trim(),
      address: cleanAddress,
      notes: notes.trim(),
      paymentMethod: 'Cash on Delivery',
      status: BookingStatus.pending,
      createdAt: now,
      updatedAt: now,
    );

    _bookings[booking.id] = booking;
    _addNotification(
      recipientId: worker.id,
      bookingId: booking.id,
      type: 'booking_created',
      title: 'New Service Request',
      body:
          '${customer.fullName} requested ${service.title} (${booking.scheduledDate} at ${booking.timeSlot}). Fixed price: ${service.fixedPrice.formatted}.',
      at: now,
    );
    _emitChange();
    return booking;
  }

  @override
  Future<Booking> acceptBooking({
    required String bookingId,
    required String workerId,
  }) async {
    return _workerTransition(
      bookingId: bookingId,
      workerId: workerId,
      nextStatus: BookingStatus.accepted,
      notificationType: 'booking_accepted',
      notificationTitle: 'Booking Accepted',
      notificationBody: (b) =>
          '${b.workerName} accepted your ${b.serviceTitle} request.',
    );
  }

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required String workerId,
    required String reason,
  }) async {
    final cleanReason = reason.trim();
    if (cleanReason.length < 3) {
      throw const ValidationException('Enter a brief reason for declining.');
    }
    return _workerTransition(
      bookingId: bookingId,
      workerId: workerId,
      nextStatus: BookingStatus.rejected,
      reason: cleanReason,
      notificationType: 'booking_rejected',
      notificationTitle: 'Booking Declined',
      notificationBody: (b) =>
          '${b.workerName} declined ${b.serviceTitle}. Reason: $cleanReason',
    );
  }

  @override
  Future<Booking> completeBooking({
    required String bookingId,
    required String workerId,
  }) async {
    final updated = await _workerTransition(
      bookingId: bookingId,
      workerId: workerId,
      nextStatus: BookingStatus.completed,
      notificationType: 'booking_completed',
      notificationTitle: 'Work Marked Complete',
      notificationBody: (b) =>
          '${b.workerName} completed ${b.serviceTitle}. Payable cash on delivery: ${b.fixedPrice.formatted}.',
    );

    final worker = _workers[workerId];
    if (worker != null) {
      _workers[workerId] = worker.copyWith(
        completedJobsCount: worker.completedJobsCount + 1,
        updatedAt: _clock(),
      );
      _emitChange();
    }
    return updated;
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required String customerId,
    required String reason,
  }) async {
    final booking = _bookings[bookingId];
    if (booking == null) {
      throw const NotFoundException('Booking not found.');
    }
    if (booking.customerId != customerId) {
      throw const AuthorizationException(
        'Only the booking owner can cancel this request.',
      );
    }

    final now = _clock();
    final updated = booking.transitionTo(
      BookingStatus.cancelled,
      at: now,
      reason: reason.trim().isEmpty ? 'Cancelled by customer' : reason.trim(),
    );
    _bookings[bookingId] = updated;
    _addNotification(
      recipientId: booking.workerId,
      bookingId: bookingId,
      type: 'booking_cancelled',
      title: 'Booking Cancelled',
      body: '${booking.customerName} cancelled ${booking.serviceTitle}.',
      at: now,
    );
    _emitChange();
    return updated;
  }

  Future<Booking> _workerTransition({
    required String bookingId,
    required String workerId,
    required BookingStatus nextStatus,
    required String notificationType,
    required String notificationTitle,
    required String Function(Booking) notificationBody,
    String? reason,
  }) async {
    final booking = _bookings[bookingId];
    if (booking == null) {
      throw const NotFoundException('Booking not found.');
    }
    if (booking.workerId != workerId) {
      throw const AuthorizationException(
        'You are not assigned to this booking.',
      );
    }
    final worker = _workers[workerId];
    if (worker == null || !worker.canOperate) {
      throw const AuthorizationException(
        'Worker account must be CNIC-verified and active.',
      );
    }

    final now = _clock();
    final updated = booking.transitionTo(nextStatus, at: now, reason: reason);
    _bookings[bookingId] = updated;
    _addNotification(
      recipientId: booking.customerId,
      bookingId: bookingId,
      type: notificationType,
      title: notificationTitle,
      body: notificationBody(updated),
      at: now,
    );
    _emitChange();
    return updated;
  }

  // ---------------------------------------------------------------------------
  // NotificationRepository
  // ---------------------------------------------------------------------------

  void _addNotification({
    required String recipientId,
    required String type,
    required String title,
    required String body,
    required DateTime at,
    String? bookingId,
  }) {
    final id = _nextId('ntf');
    _notifications[id] = AppNotification(
      id: id,
      recipientId: recipientId,
      bookingId: bookingId,
      type: type,
      title: title,
      body: body,
      isRead: false,
      createdAt: at,
    );
  }

  @override
  Stream<List<AppNotification>> watchUserNotifications(String userId) =>
      _watchState(() {
        final list = _notifications.values
            .where((n) => n.recipientId == userId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<void> markAsRead(String notificationId) async {
    final item = _notifications[notificationId];
    if (item == null || item.isRead) return;
    _notifications[notificationId] = item.copyWith(isRead: true);
    _emitChange();
  }

  @override
  Future<void> dispose() async {
    await _changes.close();
  }
}
