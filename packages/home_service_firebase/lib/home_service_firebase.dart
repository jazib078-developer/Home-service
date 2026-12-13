import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:home_service_core/home_service_core.dart';

/// Production Firebase Auth + Cloud Firestore implementation of [HomeServiceBackend].
///
/// Requires `firebase_options.dart` generated via `flutterfire configure`
/// and matching security rules from `firebase/firestore.rules`.
final class FirebaseHomeServiceBackend
    implements
        HomeServiceBackend,
        AuthRepository,
        ServiceCatalogRepository,
        WorkerRepository,
        BookingRepository,
        NotificationRepository {
  FirebaseHomeServiceBackend({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AppUser? _cachedUser;

  CollectionReference<Map<String, Object?>> get _usersCol =>
      _db.collection('users');
  CollectionReference<Map<String, Object?>> get _servicesCol =>
      _db.collection('services');
  CollectionReference<Map<String, Object?>> get _workersCol =>
      _db.collection('workers');
  CollectionReference<Map<String, Object?>> get _bookingsCol =>
      _db.collection('bookings');
  CollectionReference<Map<String, Object?>> get _notificationsCol =>
      _db.collection('notifications');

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

  @override
  AppUser? get currentUser => _cachedUser;

  @override
  Stream<AppUser?> watchCurrentUser() {
    return _auth.authStateChanges().asyncExpand((fbUser) {
      if (fbUser == null) {
        _cachedUser = null;
        return Stream<AppUser?>.value(null);
      }
      return _usersCol.doc(fbUser.uid).snapshots().map((doc) {
        if (!doc.exists || doc.data() == null) {
          _cachedUser = null;
          return null;
        }
        final user = AppUser.fromJson({...doc.data()!, 'id': doc.id});
        _cachedUser = user;
        return user;
      });
    });
  }

  @override
  Future<OtpChallenge> sendOtp({required PakistaniPhone phone}) {
    final completer = Completer<OtpChallenge>();
    unawaited(
      _auth.verifyPhoneNumber(
        phoneNumber: phone.e164,
        verificationCompleted: (_) {},
        verificationFailed: (FirebaseAuthException err) {
          if (!completer.isCompleted) {
            completer.completeError(
              AuthenticationException(
                err.message ?? 'OTP verification failed.',
                code: err.code,
              ),
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!completer.isCompleted) {
            completer.complete(
              OtpChallenge(verificationId: verificationId, phone: phone),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!completer.isCompleted) {
            completer.complete(
              OtpChallenge(verificationId: verificationId, phone: phone),
            );
          }
        },
      ),
    );
    return completer.future;
  }

  @override
  Future<AppUser> verifyOtp({
    required String verificationId,
    required String smsCode,
    required UserRole preferredRole,
    String? fullName,
    String? defaultAddress,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    final result = await _auth.signInWithCredential(credential);
    final fbUser = result.user;
    if (fbUser == null) {
      throw const AuthenticationException('Unable to complete Firebase sign-in.');
    }

    final docRef = _usersCol.doc(fbUser.uid);
    final snap = await docRef.get();
    if (snap.exists && snap.data() != null) {
      final user = AppUser.fromJson({...snap.data()!, 'id': snap.id});
      if (user.isBlocked) {
        await _auth.signOut();
        throw const AuthorizationException('Account blocked by administrator.');
      }
      _cachedUser = user;
      return user;
    }

    if (preferredRole == UserRole.admin) {
      await _auth.signOut();
      throw const AuthorizationException('Admin accounts cannot self-register.');
    }

    final user = AppUser(
      id: fbUser.uid,
      fullName: (fullName ?? '').trim(),
      phone: PakistaniPhone.parse(fbUser.phoneNumber ?? ''),
      role: preferredRole,
      city: 'Faisalabad',
      defaultAddress: (defaultAddress ?? '').trim(),
      isBlocked: false,
      createdAt: DateTime.now(),
    );
    await docRef.set(user.toJson());
    _cachedUser = user;
    return user;
  }

  @override
  Future<AppUser> updateCurrentUserProfile({
    required String fullName,
    required String city,
    required String defaultAddress,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const AuthenticationException('Sign in required.');
    await _usersCol.doc(uid).update({
      'fullName': fullName.trim(),
      'city': city.trim(),
      'defaultAddress': defaultAddress.trim(),
    });
    final snap = await _usersCol.doc(uid).get();
    final updated = AppUser.fromJson({...snap.data()!, 'id': snap.id});
    _cachedUser = updated;
    return updated;
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final query = await _usersCol.orderBy('createdAt', descending: true).get();
    return query.docs
        .map((doc) => AppUser.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<AppUser> setUserBlocked({
    required String userId,
    required bool isBlocked,
  }) async {
    await _usersCol.doc(userId).update({'isBlocked': isBlocked});
    final workerSnap = await _workersCol.doc(userId).get();
    if (workerSnap.exists) {
      await _workersCol.doc(userId).update({'isBlocked': isBlocked});
    }
    final snap = await _usersCol.doc(userId).get();
    return AppUser.fromJson({...snap.data()!, 'id': snap.id});
  }

  @override
  Future<void> signOut() async {
    _cachedUser = null;
    await _auth.signOut();
  }

  @override
  Stream<List<ServiceItem>> watchServices({bool activeOnly = true}) {
    Query<Map<String, Object?>> query = _servicesCol;
    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((doc) => ServiceItem.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  @override
  Future<List<ServiceItem>> listServices({bool activeOnly = true}) async {
    Query<Map<String, Object?>> query = _servicesCol;
    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }
    final snap = await query.get();
    return snap.docs
        .map((doc) => ServiceItem.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<ServiceItem> createService({
    required String title,
    required ServiceCategory category,
    required MoneyPkr fixedPrice,
    required int estimatedDurationMinutes,
    required String description,
  }) async {
    final doc = _servicesCol.doc();
    final item = ServiceItem(
      id: doc.id,
      title: title.trim(),
      category: category,
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
      description: description.trim(),
      isActive: true,
    );
    await doc.set(item.toJson());
    return item;
  }

  @override
  Future<ServiceItem> updateService(ServiceItem service) async {
    await _servicesCol.doc(service.id).update(service.toJson());
    return service;
  }

  @override
  Stream<List<WorkerProfile>> watchEligibleWorkers({ServiceCategory? category}) {
    Query<Map<String, Object?>> query = _workersCol
        .where('verificationStatus', isEqualTo: VerificationStatus.approved.wireName)
        .where('isBlocked', isEqualTo: false);
    if (category != null) {
      query = query.where('primaryCategory', isEqualTo: category.wireName);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((doc) => WorkerProfile.fromJson({...doc.data(), 'id': doc.id}))
              .where((w) => w.isAvailable)
              .toList(),
        );
  }

  @override
  Stream<List<WorkerProfile>> watchAllWorkers() {
    return _workersCol.orderBy('updatedAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => WorkerProfile.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  @override
  Stream<WorkerProfile?> watchWorkerById(String workerId) {
    return _workersCol.doc(workerId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return WorkerProfile.fromJson({...doc.data()!, 'id': doc.id});
    });
  }

  @override
  Future<WorkerProfile?> getWorkerById(String workerId) async {
    final doc = await _workersCol.doc(workerId).get();
    if (!doc.exists || doc.data() == null) return null;
    return WorkerProfile.fromJson({...doc.data()!, 'id': doc.id});
  }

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
    final userSnap = await _usersCol.doc(userId).get();
    final user = AppUser.fromJson({...userSnap.data()!, 'id': userSnap.id});
    final now = DateTime.now();
    final profile = WorkerProfile(
      id: userId,
      fullName: fullName.trim(),
      phone: user.phone,
      cnic: cnic,
      primaryCategory: primaryCategory,
      experienceYears: experienceYears,
      serviceArea: serviceArea.trim(),
      bio: bio.trim(),
      photoReference: photoReference.trim(),
      verificationStatus: VerificationStatus.pending,
      isAvailable: true,
      isBlocked: false,
      ratingAverage: 0,
      ratingCount: 0,
      completedJobsCount: 0,
      createdAt: now,
      updatedAt: now,
    );
    await _workersCol.doc(userId).set(profile.toJson());
    return profile;
  }

  @override
  Future<WorkerProfile> setAvailability({
    required String workerId,
    required bool isAvailable,
  }) async {
    await _workersCol.doc(workerId).update({
      'isAvailable': isAvailable,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    return (await getWorkerById(workerId))!;
  }

  @override
  Future<WorkerProfile> approveWorker(String workerId) async {
    await _workersCol.doc(workerId).update({
      'verificationStatus': VerificationStatus.approved.wireName,
      'rejectionReason': null,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    return (await getWorkerById(workerId))!;
  }

  @override
  Future<WorkerProfile> rejectWorker({
    required String workerId,
    required String reason,
  }) async {
    await _workersCol.doc(workerId).update({
      'verificationStatus': VerificationStatus.rejected.wireName,
      'rejectionReason': reason.trim(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
    return (await getWorkerById(workerId))!;
  }

  @override
  Future<WorkerProfile> setWorkerBlocked({
    required String workerId,
    required bool isBlocked,
  }) async {
    await _workersCol.doc(workerId).update({
      'isBlocked': isBlocked,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    return (await getWorkerById(workerId))!;
  }

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) {
    return _bookingsCol
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Booking.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  @override
  Stream<List<Booking>> watchWorkerBookings(String workerId) {
    return _bookingsCol
        .where('workerId', isEqualTo: workerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Booking.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  @override
  Stream<List<Booking>> watchAllBookings() {
    return _bookingsCol.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => Booking.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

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
    final customerSnap = await _usersCol.doc(customerId).get();
    final workerSnap = await _workersCol.doc(workerId).get();
    final serviceSnap = await _servicesCol.doc(serviceId).get();

    final customer = AppUser.fromJson({...customerSnap.data()!, 'id': customerSnap.id});
    final worker = WorkerProfile.fromJson({...workerSnap.data()!, 'id': workerSnap.id});
    final service = ServiceItem.fromJson({...serviceSnap.data()!, 'id': serviceSnap.id});

    if (!worker.isEligibleForBooking) {
      throw const AuthorizationException('Selected worker is not CNIC-verified.');
    }

    final doc = _bookingsCol.doc();
    final now = DateTime.now();
    final booking = Booking(
      id: doc.id,
      customerId: customer.id,
      customerName: customer.fullName,
      customerPhone: customer.phone,
      workerId: worker.id,
      workerName: worker.fullName,
      serviceId: service.id,
      serviceTitle: service.title,
      category: service.category,
      fixedPrice: service.fixedPrice,
      scheduledDate: scheduledDate,
      timeSlot: timeSlot,
      address: address.trim(),
      notes: notes.trim(),
      paymentMethod: 'Cash on Delivery',
      status: BookingStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(booking.toJson());
    return booking;
  }

  @override
  Future<Booking> acceptBooking({
    required String bookingId,
    required String workerId,
  }) =>
      _transitionBooking(bookingId, BookingStatus.accepted);

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required String workerId,
    required String reason,
  }) =>
      _transitionBooking(bookingId, BookingStatus.rejected, reason: reason);

  @override
  Future<Booking> completeBooking({
    required String bookingId,
    required String workerId,
  }) =>
      _transitionBooking(bookingId, BookingStatus.completed);

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required String customerId,
    required String reason,
  }) =>
      _transitionBooking(bookingId, BookingStatus.cancelled, reason: reason);

  Future<Booking> _transitionBooking(
    String bookingId,
    BookingStatus nextStatus, {
    String? reason,
  }) async {
    final docRef = _bookingsCol.doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) {
      throw const NotFoundException('Booking not found.');
    }
    final current = Booking.fromJson({...snap.data()!, 'id': snap.id});
    final updated = current.transitionTo(
      nextStatus,
      at: DateTime.now(),
      reason: reason,
    );
    await docRef.update({
      'status': updated.status.wireName,
      'rejectionOrCancelReason': updated.rejectionOrCancelReason,
      'updatedAt': updated.updatedAt.toIso8601String(),
    });
    return updated;
  }

  @override
  Stream<List<AppNotification>> watchUserNotifications(String userId) {
    return _notificationsCol
        .where('recipientId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AppNotification.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  @override
  Future<void> markAsRead(String notificationId) {
    return _notificationsCol.doc(notificationId).update({'isRead': true});
  }

  @override
  Future<void> dispose() async {}
}
