import 'dart:convert';
import 'dart:io';

import 'package:home_service_core/home_service_core.dart';

/// Structured HTTP response produced by [DevApiRouter] independent of transport.
final class ApiResponse {
  const ApiResponse(this.statusCode, this.body);

  final int statusCode;
  final Map<String, Object?> body;
}

/// Pure request router backed by [LocalStoreBackend].
final class DevApiRouter {
  DevApiRouter({
    File? storageFile,
    bool seedInitialData = true,
  }) : _storageFile = storageFile {
    _store = LocalStoreBackend(
      seedInitialData: seedInitialData,
      onMutated: _persistSnapshot,
    );
    if (storageFile != null && storageFile.existsSync()) {
      final raw = storageFile.readAsStringSync();
      if (raw.trim().isNotEmpty) {
        final decoded = toStringObjectMap(jsonDecode(raw));
        _store.importSnapshot(decoded);
      }
    }
  }

  final File? _storageFile;
  late final LocalStoreBackend _store;

  void _persistSnapshot(Map<String, Object?> snapshot) {
    final file = _storageFile;
    if (file == null) return;
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(snapshot),
    );
  }

  Future<ApiResponse> handle({
    required String method,
    required List<String> segments,
    Map<String, String> query = const {},
    Map<String, Object?> body = const {},
  }) async {
    try {
      final result = await _dispatch(method, segments, query, body);
      return ApiResponse(HttpStatus.ok, result);
    } on DomainException catch (err) {
      return ApiResponse(_statusForException(err), {
        'code': err.code,
        'message': err.message,
      });
    } on FormatException catch (err) {
      return ApiResponse(HttpStatus.badRequest, {
        'code': 'invalid_json',
        'message': err.message,
      });
    } catch (err) {
      return ApiResponse(HttpStatus.internalServerError, {
        'code': 'internal_error',
        'message': err.toString(),
      });
    }
  }

  Future<Map<String, Object?>> _dispatch(
    String method,
    List<String> segments,
    Map<String, String> query,
    Map<String, Object?> body,
  ) async {
    if (method == 'GET' && segments.length == 1 && segments[0] == 'health') {
      return {'status': 'ok'};
    }

    if (method == 'POST' && segments.length == 2 && segments[0] == 'auth') {
      if (segments[1] == 'send-otp') {
        final challenge = await _store.sendOtp(
          phone: PakistaniPhone.parse(readString(body, 'phone')),
        );
        return {
          'verificationId': challenge.verificationId,
          'devCodeHint': challenge.devCodeHint,
        };
      }
      if (segments[1] == 'verify-otp') {
        final user = await _store.verifyOtp(
          verificationId: readString(body, 'verificationId'),
          smsCode: readString(body, 'smsCode'),
          preferredRole: UserRole.fromWireName(
            readString(body, 'preferredRole', fallback: 'customer'),
          ),
          fullName: body['fullName'] as String?,
          defaultAddress: body['defaultAddress'] as String?,
        );
        return {'item': user.toJson()};
      }
    }

    if (segments.isNotEmpty && segments[0] == 'users') {
      if (method == 'GET' && segments.length == 1) {
        final users = await _store.listAllUsers();
        return {'items': users.map((u) => u.toJson()).toList()};
      }
      if (method == 'GET' && segments.length == 2) {
        final users = await _store.listAllUsers();
        final match = users.where((u) => u.id == segments[1]).firstOrNull;
        if (match == null) throw const NotFoundException('User not found.');
        return {'item': match.toJson()};
      }
      if (method == 'PATCH' && segments.length == 2) {
        final users = await _store.listAllUsers();
        final existing = users.where((u) => u.id == segments[1]).firstOrNull;
        if (existing == null) throw const NotFoundException('User not found.');
        final challenge = await _store.sendOtp(phone: existing.phone);
        await _store.verifyOtp(
          verificationId: challenge.verificationId,
          smsCode: LocalStoreBackend.devOtpCode,
          preferredRole: existing.role,
        );
        final updated = await _store.updateCurrentUserProfile(
          fullName: readString(body, 'fullName', fallback: existing.fullName),
          city: readString(body, 'city', fallback: existing.city),
          defaultAddress: readString(
            body,
            'defaultAddress',
            fallback: existing.defaultAddress,
          ),
        );
        return {'item': updated.toJson()};
      }
      if (method == 'PATCH' && segments.length == 3 && segments[2] == 'block') {
        final updated = await _store.setUserBlocked(
          userId: segments[1],
          isBlocked: readBool(body, 'isBlocked'),
        );
        return {'item': updated.toJson()};
      }
    }

    if (segments.isNotEmpty && segments[0] == 'services') {
      if (method == 'GET' && segments.length == 1) {
        final activeOnly = query['activeOnly'] != 'false';
        final list = await _store.listServices(activeOnly: activeOnly);
        return {'items': list.map((s) => s.toJson()).toList()};
      }
      if (method == 'POST' && segments.length == 1) {
        final item = await _store.createService(
          title: readString(body, 'title'),
          category: ServiceCategory.fromWireName(readString(body, 'category')),
          fixedPrice: MoneyPkr.fromInt(readInt(body, 'fixedPricePkr')),
          estimatedDurationMinutes: readInt(
            body,
            'estimatedDurationMinutes',
            fallback: 60,
          ),
          description: readString(body, 'description'),
        );
        return {'item': item.toJson()};
      }
      if (method == 'PATCH' && segments.length == 2) {
        final updated = await _store.updateService(
          ServiceItem.fromJson({...body, 'id': segments[1]}),
        );
        return {'item': updated.toJson()};
      }
    }

    if (segments.isNotEmpty && segments[0] == 'workers') {
      if (method == 'GET' && segments.length == 1) {
        final list = await _store.watchAllWorkers().first;
        return {'items': list.map((w) => w.toJson()).toList()};
      }
      if (method == 'GET' && segments.length == 2 && segments[1] == 'eligible') {
        final catRaw = query['category'];
        final category = catRaw == null || catRaw.isEmpty
            ? null
            : ServiceCategory.fromWireName(catRaw);
        final list =
            await _store.watchEligibleWorkers(category: category).first;
        return {'items': list.map((w) => w.toJson()).toList()};
      }
      if (method == 'GET' && segments.length == 2) {
        final worker = await _store.getWorkerById(segments[1]);
        if (worker == null) {
          throw const NotFoundException('Worker profile not found.');
        }
        return {'item': worker.toJson()};
      }
      if (method == 'POST' && segments.length == 1) {
        final worker = await _store.submitWorkerProfile(
          userId: readString(body, 'userId'),
          fullName: readString(body, 'fullName'),
          cnic: CnicNumber.parse(readString(body, 'cnic')),
          primaryCategory: ServiceCategory.fromWireName(
            readString(body, 'primaryCategory'),
          ),
          experienceYears: readInt(body, 'experienceYears'),
          serviceArea: readString(body, 'serviceArea'),
          bio: readString(body, 'bio'),
          photoReference: readString(body, 'photoReference'),
        );
        return {'item': worker.toJson()};
      }
      if (method == 'PATCH' &&
          segments.length == 3 &&
          segments[2] == 'availability') {
        final worker = await _store.setAvailability(
          workerId: segments[1],
          isAvailable: readBool(body, 'isAvailable'),
        );
        return {'item': worker.toJson()};
      }
      if (method == 'POST' && segments.length == 3 && segments[2] == 'approve') {
        final worker = await _store.approveWorker(segments[1]);
        return {'item': worker.toJson()};
      }
      if (method == 'POST' && segments.length == 3 && segments[2] == 'reject') {
        final worker = await _store.rejectWorker(
          workerId: segments[1],
          reason: readString(body, 'reason'),
        );
        return {'item': worker.toJson()};
      }
      if (method == 'PATCH' && segments.length == 3 && segments[2] == 'block') {
        final worker = await _store.setWorkerBlocked(
          workerId: segments[1],
          isBlocked: readBool(body, 'isBlocked'),
        );
        return {'item': worker.toJson()};
      }
    }

    if (segments.isNotEmpty && segments[0] == 'bookings') {
      if (method == 'GET' && segments.length == 1) {
        final customerId = query['customerId'];
        final workerId = query['workerId'];
        final List<Booking> list;
        if (customerId != null && customerId.isNotEmpty) {
          list = await _store.watchCustomerBookings(customerId).first;
        } else if (workerId != null && workerId.isNotEmpty) {
          list = await _store.watchWorkerBookings(workerId).first;
        } else {
          list = await _store.watchAllBookings().first;
        }
        return {'items': list.map((b) => b.toJson()).toList()};
      }
      if (method == 'POST' && segments.length == 1) {
        final booking = await _store.createBooking(
          customerId: readString(body, 'customerId'),
          workerId: readString(body, 'workerId'),
          serviceId: readString(body, 'serviceId'),
          scheduledDate: readString(body, 'scheduledDate'),
          timeSlot: readString(body, 'timeSlot'),
          address: readString(body, 'address'),
          notes: readString(body, 'notes'),
        );
        return {'item': booking.toJson()};
      }
      if (method == 'POST' && segments.length == 3) {
        final id = segments[1];
        switch (segments[2]) {
          case 'accept':
            final b = await _store.acceptBooking(
              bookingId: id,
              workerId: readString(body, 'workerId'),
            );
            return {'item': b.toJson()};
          case 'reject':
            final b = await _store.rejectBooking(
              bookingId: id,
              workerId: readString(body, 'workerId'),
              reason: readString(body, 'reason'),
            );
            return {'item': b.toJson()};
          case 'complete':
            final b = await _store.completeBooking(
              bookingId: id,
              workerId: readString(body, 'workerId'),
            );
            return {'item': b.toJson()};
          case 'cancel':
            final b = await _store.cancelBooking(
              bookingId: id,
              customerId: readString(body, 'customerId'),
              reason: readString(body, 'reason'),
            );
            return {'item': b.toJson()};
        }
      }
    }

    if (segments.isNotEmpty && segments[0] == 'notifications') {
      if (method == 'GET' && segments.length == 1) {
        final recipientId = query['recipientId'] ?? '';
        final list = await _store.watchUserNotifications(recipientId).first;
        return {'items': list.map((n) => n.toJson()).toList()};
      }
      if (method == 'POST' && segments.length == 3 && segments[2] == 'read') {
        await _store.markAsRead(segments[1]);
        return {'ok': true};
      }
    }

    throw NotFoundException('Endpoint $method /${segments.join('/')} not found.');
  }

  static int _statusForException(DomainException err) {
    return switch (err) {
      ValidationException() => HttpStatus.badRequest,
      AuthenticationException() => HttpStatus.unauthorized,
      AuthorizationException() => HttpStatus.forbidden,
      NotFoundException() => HttpStatus.notFound,
      InvalidStateTransitionException() => HttpStatus.conflict,
      BackendUnavailableException() => HttpStatus.serviceUnavailable,
    };
  }

  Future<void> dispose() => _store.dispose();
}

/// HTTP server wrapping [DevApiRouter] over `dart:io` [HttpServer].
final class DevApiServer {
  DevApiServer({
    File? storageFile,
    bool seedInitialData = true,
  }) : router = DevApiRouter(
          storageFile: storageFile,
          seedInitialData: seedInitialData,
        );

  final DevApiRouter router;
  HttpServer? _server;

  int get port => _server?.port ?? 0;

  Future<void> start({InternetAddress? address, int port = 8085}) async {
    _server = await HttpServer.bind(
      address ?? InternetAddress.loopbackIPv4,
      port,
    );
    _server!.listen(_handleRequest);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    await router.dispose();
  }

  Future<void> _handleRequest(HttpRequest req) async {
    _applyCors(req.response);
    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      return;
    }

    Map<String, Object?> body;
    try {
      body = await _readJsonBody(req);
    } on FormatException catch (err) {
      await _sendJson(req.response, HttpStatus.badRequest, {
        'code': 'invalid_json',
        'message': err.message,
      });
      return;
    }

    final result = await router.handle(
      method: req.method,
      segments: req.uri.pathSegments,
      query: req.uri.queryParameters,
      body: body,
    );
    await _sendJson(req.response, result.statusCode, result.body);
  }

  static void _applyCors(HttpResponse res) {
    res.headers.set('Access-Control-Allow-Origin', '*');
    res.headers.set('Access-Control-Allow-Methods', 'GET, POST, PATCH, OPTIONS');
    res.headers.set(
      'Access-Control-Allow-Headers',
      'Origin, Content-Type, X-User-Id',
    );
  }

  static Future<Map<String, Object?>> _readJsonBody(HttpRequest req) async {
    if (req.method == 'GET' || req.method == 'OPTIONS') {
      return const <String, Object?>{};
    }
    final raw = await utf8.decoder.bind(req).join();
    if (raw.trim().isEmpty) return const <String, Object?>{};
    return toStringObjectMap(jsonDecode(raw));
  }

  static Future<void> _sendJson(
    HttpResponse res,
    int statusCode,
    Map<String, Object?> payload,
  ) async {
    res.statusCode = statusCode;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(payload));
    await res.close();
  }
}
