import 'package:home_service_core/home_service_core.dart';
import 'package:test/test.dart';

void main() {
  group('LocalStoreBackend business invariants', () {
    late LocalStoreBackend store;

    setUp(() {
      store = LocalStoreBackend(
        seedInitialData: true,
        clock: () => DateTime(2026, 12, 12, 14, 0),
      );
    });

    tearDown(() async {
      await store.dispose();
    });

    test('OTP login signs in existing customer and blocks invalid OTP', () async {
      final challenge = await store.sendOtp(
        phone: PakistaniPhone.parse('0300-1112233'),
      );
      expect(challenge.devCodeHint, LocalStoreBackend.devOtpCode);

      await expectLater(
        store.verifyOtp(
          verificationId: challenge.verificationId,
          smsCode: '000000',
          preferredRole: UserRole.customer,
        ),
        throwsA(isA<AuthenticationException>()),
      );

      final user = await store.verifyOtp(
        verificationId: challenge.verificationId,
        smsCode: LocalStoreBackend.devOtpCode,
        preferredRole: UserRole.customer,
      );
      expect(user.id, 'usr-cust-1');
      expect(store.currentUser?.id, 'usr-cust-1');
    });

    test('customer cannot book an unverified worker until admin approves CNIC', () async {
      // usr-wrk-4 (Nadeem Akram) starts pending verification as a carpenter
      await expectLater(
        store.createBooking(
          customerId: 'usr-cust-1',
          workerId: 'usr-wrk-4',
          serviceId: 'svc-carp-door',
          scheduledDate: '2026-12-15',
          timeSlot: '10:00 AM - 12:00 PM',
          address: 'House 22, Jinnah Colony, Faisalabad',
        ),
        throwsA(isA<AuthorizationException>()),
      );

      await store.approveWorker('usr-wrk-4');

      final booking = await store.createBooking(
        customerId: 'usr-cust-1',
        workerId: 'usr-wrk-4',
        serviceId: 'svc-carp-door',
        scheduledDate: '2026-12-15',
        timeSlot: '10:00 AM - 12:00 PM',
        address: 'House 22, Jinnah Colony, Faisalabad',
      );

      expect(booking.status, BookingStatus.pending);
      expect(booking.fixedPrice.amount, 1000);
    });

    test('completing booking notifies customer and increments worker job count', () async {
      final beforeWorker = await store.getWorkerById('usr-wrk-1');
      final initialJobs = beforeWorker!.completedJobsCount;

      final booking = await store.createBooking(
        customerId: 'usr-cust-1',
        workerId: 'usr-wrk-1',
        serviceId: 'svc-plumb-leak',
        scheduledDate: '2026-12-15',
        timeSlot: '12:00 PM - 02:00 PM',
        address: 'House 14-B, Peoples Colony, Faisalabad',
      );

      await store.acceptBooking(bookingId: booking.id, workerId: 'usr-wrk-1');
      final completed = await store.completeBooking(
        bookingId: booking.id,
        workerId: 'usr-wrk-1',
      );

      expect(completed.status, BookingStatus.completed);
      final afterWorker = await store.getWorkerById('usr-wrk-1');
      expect(afterWorker!.completedJobsCount, initialJobs + 1);

      final customerNotifications =
          await store.watchUserNotifications('usr-cust-1').first;
      expect(
        customerNotifications.any((n) => n.bookingId == booking.id && n.type == 'booking_completed'),
        isTrue,
      );
    });

    test('snapshot round-trip preserves state accurately', () async {
      await store.createService(
        title: 'Water Tank Float Valve Fix',
        category: ServiceCategory.plumber,
        fixedPrice: MoneyPkr.fromInt(750),
        estimatedDurationMinutes: 30,
        description: 'Replace faulty ball valve.',
      );

      final snapshot = store.exportSnapshot();
      final restored = LocalStoreBackend(seedInitialData: false);
      restored.importSnapshot(snapshot);

      final services = await restored.listServices();
      expect(services.any((s) => s.title == 'Water Tank Float Valve Fix'), isTrue);
      await restored.dispose();
    });
  });
}
