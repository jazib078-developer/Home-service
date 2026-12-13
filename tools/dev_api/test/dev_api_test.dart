import 'dart:convert';
import 'dart:io';

import 'package:home_service_core/home_service_core.dart';
import 'package:home_service_dev_api/dev_api_server.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('DevApiRouter + HttpApiBackend wire integration', () {
    late DevApiRouter router;
    late HttpApiBackend api;
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('home_service_api_test_');
      final dbFile = File('${tempDir.path}/dev_db.json');
      router = DevApiRouter(storageFile: dbFile, seedInitialData: true);

      final client = MockClient((http.Request request) async {
        final decodedBody = request.body.trim().isEmpty
            ? const <String, Object?>{}
            : toStringObjectMap(jsonDecode(request.body));
        final response = await router.handle(
          method: request.method,
          segments: request.url.pathSegments,
          query: request.url.queryParameters,
          body: decodedBody,
        );
        return http.Response(
          jsonEncode(response.body),
          response.statusCode,
          headers: {'content-type': 'application/json'},
        );
      });

      api = HttpApiBackend(
        baseUrl: Uri.parse('http://localhost:8085'),
        client: client,
        pollInterval: const Duration(milliseconds: 50),
      );
    });

    tearDown(() async {
      await api.dispose();
      await router.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('end-to-end OTP login, admin worker approval, booking, completion, and JSON reload', () async {
      final otp = await api.sendOtp(phone: PakistaniPhone.parse('03091234567'));
      final workerUser = await api.verifyOtp(
        verificationId: otp.verificationId,
        smsCode: LocalStoreBackend.devOtpCode,
        preferredRole: UserRole.worker,
        fullName: 'Salman Tariq',
      );

      final pendingProfile = await api.submitWorkerProfile(
        userId: workerUser.id,
        fullName: 'Salman Tariq',
        cnic: CnicNumber.parse('33100-7766554-1'),
        primaryCategory: ServiceCategory.cleaning,
        experienceYears: 3,
        serviceArea: 'Gulberg, Faisalabad',
        bio: 'Home and water tank cleaning.',
        photoReference: 'salman_photo',
      );
      expect(pendingProfile.verificationStatus, VerificationStatus.pending);

      await expectLater(
        api.createBooking(
          customerId: 'usr-cust-1',
          workerId: workerUser.id,
          serviceId: 'svc-clean-sofa',
          scheduledDate: '2026-12-18',
          timeSlot: '10:00 AM - 12:00 PM',
          address: 'House 9, Canal View, Faisalabad',
        ),
        throwsA(isA<AuthorizationException>()),
      );

      final approved = await api.approveWorker(workerUser.id);
      expect(approved.verificationStatus, VerificationStatus.approved);

      final booking = await api.createBooking(
        customerId: 'usr-cust-1',
        workerId: workerUser.id,
        serviceId: 'svc-clean-sofa',
        scheduledDate: '2026-12-18',
        timeSlot: '10:00 AM - 12:00 PM',
        address: 'House 9, Canal View, Faisalabad',
      );
      expect(booking.fixedPrice.amount, 1800);

      final accepted = await api.acceptBooking(
        bookingId: booking.id,
        workerId: workerUser.id,
      );
      expect(accepted.status, BookingStatus.accepted);

      final completed = await api.completeBooking(
        bookingId: booking.id,
        workerId: workerUser.id,
      );
      expect(completed.status, BookingStatus.completed);

      // Verify JSON file persistence round-trip on fresh router instance.
      final reloaded = DevApiRouter(
        storageFile: File('${tempDir.path}/dev_db.json'),
        seedInitialData: false,
      );
      final bookingsRes = await reloaded.handle(
        method: 'GET',
        segments: ['bookings'],
        query: {'workerId': workerUser.id},
      );
      expect(bookingsRes.statusCode, 200);
      final items = bookingsRes.body['items'] as List<Object?>;
      expect(items.length, 1);
      await reloaded.dispose();
    });
  });
}
