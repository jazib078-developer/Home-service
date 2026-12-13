import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/domain_exception.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/json_read.dart';
import '../models/service_category.dart';
import '../models/service_item.dart';
import '../models/user_role.dart';
import '../models/worker_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/home_service_backend.dart';
import '../repositories/notification_repository.dart';
import '../repositories/service_catalog_repository.dart';
import '../repositories/worker_repository.dart';
import '../value_objects/cnic_number.dart';
import '../value_objects/money_pkr.dart';
import '../value_objects/pakistani_phone.dart';

/// HTTP client backend targeting the local Dart persistence server (`tools/dev_api`)
/// so Mobile App and Admin Web Portal share live database state across processes.
final class HttpApiBackend
    implements
        HomeServiceBackend,
        AuthRepository,
        ServiceCatalogRepository,
        WorkerRepository,
        BookingRepository,
        NotificationRepository {
  HttpApiBackend({
    required Uri baseUrl,
    http.Client? client,
    Duration pollInterval = const Duration(seconds: 2),
  })  : _baseUrl = baseUrl,
        _client = client ?? http.Client(),
        _pollInterval = pollInterval;

  final Uri _baseUrl;
  final http.Client _client;
  final Duration _pollInterval;
  final StreamController<int> _refreshSignals =
      StreamController<int>.broadcast();

  AppUser? _currentUser;
  int _signalSeq = 0;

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

  void _notifyMutated() {
    _signalSeq += 1;
    if (!_refreshSignals.isClosed) {
      _refreshSignals.add(_signalSeq);
    }
  }

  Stream<T> _poll<T>(Future<T> Function() loader) {
    return Stream<T>.multi((controller) {
      var closed = false;
      var inFlight = false;

      Future<void> tick() async {
        if (closed || inFlight) return;
        inFlight = true;
        try {
          final value = await loader();
          if (!closed && !controller.isClosed) {
            controller.add(value);
          }
        } catch (err, st) {
          if (!closed && !controller.isClosed) {
            controller.addError(err, st);
          }
        } finally {
          inFlight = false;
        }
      }

      unawaited(tick());
      final timer = Timer.periodic(_pollInterval, (_) => unawaited(tick()));
      final sub = _refreshSignals.stream.listen((_) => unawaited(tick()));

      controller.onCancel = () {
        closed = true;
        timer.cancel();
        sub.cancel();
      };
    });
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = _baseUrl.toString().endsWith('/')
        ? _baseUrl.toString().substring(0, _baseUrl.toString().length - 1)
        : _baseUrl.toString();
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Future<Map<String, Object?>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, Object?>? body,
  }) async {
    final uri = _uri(path, query);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (_currentUser != null) 'X-User-Id': _currentUser!.id,
    };

    late final http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
        case 'POST':
          response = await _client.post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? const <String, Object?>{}),
          );
        case 'PATCH':
          response = await _client.patch(
            uri,
            headers: headers,
            body: jsonEncode(body ?? const <String, Object?>{}),
          );
        default:
          throw UnsupportedError('Unsupported HTTP method: $method');
      }
    } catch (err) {
      throw BackendUnavailableException(
        'Cannot reach local API at $_baseUrl ($err). Ensure dev server is running.',
      );
    }

    Map<String, Object?> decoded;
    try {
      decoded = response.body.trim().isEmpty
          ? const <String, Object?>{}
          : toStringObjectMap(jsonDecode(response.body));
    } on FormatException {
      throw BackendUnavailableException(
        'Unexpected non-JSON response (${response.statusCode}) from $_baseUrl.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final message = readString(
      decoded,
      'message',
      fallback: 'Request failed with status ${response.statusCode}.',
    );
    final code = readString(decoded, 'code', fallback: 'api_error');

    switch (response.statusCode) {
      case 401:
        throw AuthenticationException(message, code: code);
      case 403:
        throw AuthorizationException(message, code: code);
      case 404:
        throw NotFoundException(message, code: code);
      case 409:
        throw InvalidStateTransitionException(message, code: code);
      default:
        throw ValidationException(message, code: code);
    }
  }

  List<Map<String, Object?>> _extractList(Map<String, Object?> data) {
    final items = data['items'];
    if (items is! List) return const [];
    return items.map(toStringObjectMap).toList();
  }

  // ---------------------------------------------------------------------------
  // AuthRepository
  // ---------------------------------------------------------------------------

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> watchCurrentUser() => _poll(() async {
        final user = _currentUser;
        if (user == null) return null;
        final data = await _request('GET', '/users/${user.id}');
        final refreshed = AppUser.fromJson(toStringObjectMap(data['item']));
        _currentUser = refreshed;
        return refreshed;
      });

  @override
  Future<OtpChallenge> sendOtp({required PakistaniPhone phone}) async {
    final data = await _request(
      'POST',
      '/auth/send-otp',
      body: {'phone': phone.e164},
    );
    final devCode = data['devCodeHint'];
    return OtpChallenge(
      verificationId: readString(data, 'verificationId'),
      phone: phone,
      devCodeHint: devCode is String ? devCode : null,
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
    final data = await _request(
      'POST',
      '/auth/verify-otp',
      body: {
        'verificationId': verificationId,
        'smsCode': smsCode,
        'preferredRole': preferredRole.wireName,
        'fullName': fullName,
        'defaultAddress': defaultAddress,
      },
    );
    final user = AppUser.fromJson(toStringObjectMap(data['item']));
    _currentUser = user;
    _notifyMutated();
    return user;
  }

  @override
  Future<AppUser> updateCurrentUserProfile({
    required String fullName,
    required String city,
    required String defaultAddress,
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw const AuthenticationException('Sign in required.');
    }
    final data = await _request(
      'PATCH',
      '/users/${user.id}',
      body: {
        'fullName': fullName,
        'city': city,
        'defaultAddress': defaultAddress,
      },
    );
    final updated = AppUser.fromJson(toStringObjectMap(data['item']));
    _currentUser = updated;
    _notifyMutated();
    return updated;
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final data = await _request('GET', '/users');
    return _extractList(data).map(AppUser.fromJson).toList();
  }

  @override
  Future<AppUser> setUserBlocked({
    required String userId,
    required bool isBlocked,
  }) async {
    final data = await _request(
      'PATCH',
      '/users/$userId/block',
      body: {'isBlocked': isBlocked},
    );
    final updated = AppUser.fromJson(toStringObjectMap(data['item']));
    if (_currentUser?.id == userId) {
      _currentUser = updated;
    }
    _notifyMutated();
    return updated;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _notifyMutated();
  }

  // ---------------------------------------------------------------------------
  // ServiceCatalogRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<ServiceItem>> watchServices({bool activeOnly = true}) =>
      _poll(() => listServices(activeOnly: activeOnly));

  @override
  Future<List<ServiceItem>> listServices({bool activeOnly = true}) async {
    final data = await _request(
      'GET',
      '/services',
      query: {'activeOnly': activeOnly.toString()},
    );
    return _extractList(data).map(ServiceItem.fromJson).toList();
  }

  @override
  Future<ServiceItem> createService({
    required String title,
    required ServiceCategory category,
    required MoneyPkr fixedPrice,
    required int estimatedDurationMinutes,
    required String description,
  }) async {
    final data = await _request(
      'POST',
      '/services',
      body: {
        'title': title,
        'category': category.wireName,
        'fixedPricePkr': fixedPrice.amount,
        'estimatedDurationMinutes': estimatedDurationMinutes,
        'description': description,
      },
    );
    _notifyMutated();
    return ServiceItem.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<ServiceItem> updateService(ServiceItem service) async {
    final data = await _request(
      'PATCH',
      '/services/${service.id}',
      body: service.toJson(),
    );
    _notifyMutated();
    return ServiceItem.fromJson(toStringObjectMap(data['item']));
  }

  // ---------------------------------------------------------------------------
  // WorkerRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<WorkerProfile>> watchEligibleWorkers({
    ServiceCategory? category,
  }) =>
      _poll(() async {
        final data = await _request(
          'GET',
          '/workers/eligible',
          query: category == null ? null : {'category': category.wireName},
        );
        return _extractList(data).map(WorkerProfile.fromJson).toList();
      });

  @override
  Stream<List<WorkerProfile>> watchAllWorkers() => _poll(() async {
        final data = await _request('GET', '/workers');
        return _extractList(data).map(WorkerProfile.fromJson).toList();
      });

  @override
  Stream<WorkerProfile?> watchWorkerById(String workerId) =>
      _poll(() => getWorkerById(workerId));

  @override
  Future<WorkerProfile?> getWorkerById(String workerId) async {
    try {
      final data = await _request('GET', '/workers/$workerId');
      return WorkerProfile.fromJson(toStringObjectMap(data['item']));
    } on NotFoundException {
      return null;
    }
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
    final data = await _request(
      'POST',
      '/workers',
      body: {
        'userId': userId,
        'fullName': fullName,
        'cnic': cnic.formatted,
        'primaryCategory': primaryCategory.wireName,
        'experienceYears': experienceYears,
        'serviceArea': serviceArea,
        'bio': bio,
        'photoReference': photoReference,
      },
    );
    _notifyMutated();
    return WorkerProfile.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<WorkerProfile> setAvailability({
    required String workerId,
    required bool isAvailable,
  }) async {
    final data = await _request(
      'PATCH',
      '/workers/$workerId/availability',
      body: {'isAvailable': isAvailable},
    );
    _notifyMutated();
    return WorkerProfile.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<WorkerProfile> approveWorker(String workerId) async {
    final data = await _request('POST', '/workers/$workerId/approve');
    _notifyMutated();
    return WorkerProfile.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<WorkerProfile> rejectWorker({
    required String workerId,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/workers/$workerId/reject',
      body: {'reason': reason},
    );
    _notifyMutated();
    return WorkerProfile.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<WorkerProfile> setWorkerBlocked({
    required String workerId,
    required bool isBlocked,
  }) async {
    final data = await _request(
      'PATCH',
      '/workers/$workerId/block',
      body: {'isBlocked': isBlocked},
    );
    _notifyMutated();
    return WorkerProfile.fromJson(toStringObjectMap(data['item']));
  }

  // ---------------------------------------------------------------------------
  // BookingRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) =>
      _poll(() async {
        final data = await _request(
          'GET',
          '/bookings',
          query: {'customerId': customerId},
        );
        return _extractList(data).map(Booking.fromJson).toList();
      });

  @override
  Stream<List<Booking>> watchWorkerBookings(String workerId) => _poll(() async {
        final data = await _request(
          'GET',
          '/bookings',
          query: {'workerId': workerId},
        );
        return _extractList(data).map(Booking.fromJson).toList();
      });

  @override
  Stream<List<Booking>> watchAllBookings() => _poll(() async {
        final data = await _request('GET', '/bookings');
        return _extractList(data).map(Booking.fromJson).toList();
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
    final data = await _request(
      'POST',
      '/bookings',
      body: {
        'customerId': customerId,
        'workerId': workerId,
        'serviceId': serviceId,
        'scheduledDate': scheduledDate,
        'timeSlot': timeSlot,
        'address': address,
        'notes': notes,
      },
    );
    _notifyMutated();
    return Booking.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<Booking> acceptBooking({
    required String bookingId,
    required String workerId,
  }) async {
    final data = await _request(
      'POST',
      '/bookings/$bookingId/accept',
      body: {'workerId': workerId},
    );
    _notifyMutated();
    return Booking.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required String workerId,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/bookings/$bookingId/reject',
      body: {'workerId': workerId, 'reason': reason},
    );
    _notifyMutated();
    return Booking.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<Booking> completeBooking({
    required String bookingId,
    required String workerId,
  }) async {
    final data = await _request(
      'POST',
      '/bookings/$bookingId/complete',
      body: {'workerId': workerId},
    );
    _notifyMutated();
    return Booking.fromJson(toStringObjectMap(data['item']));
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required String customerId,
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/bookings/$bookingId/cancel',
      body: {'customerId': customerId, 'reason': reason},
    );
    _notifyMutated();
    return Booking.fromJson(toStringObjectMap(data['item']));
  }

  // ---------------------------------------------------------------------------
  // NotificationRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<AppNotification>> watchUserNotifications(String userId) =>
      _poll(() async {
        final data = await _request(
          'GET',
          '/notifications',
          query: {'recipientId': userId},
        );
        return _extractList(data).map(AppNotification.fromJson).toList();
      });

  @override
  Future<void> markAsRead(String notificationId) async {
    await _request('POST', '/notifications/$notificationId/read');
    _notifyMutated();
  }

  @override
  Future<void> dispose() async {
    await _refreshSignals.close();
    _client.close();
  }
}
