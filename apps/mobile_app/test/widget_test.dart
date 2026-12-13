import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:home_service_mobile/main.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Customer can sign in, browse fixed-price services, and create booking', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final backend = LocalStoreBackend(seedInitialData: true);
    await tester.pumpWidget(HomeServiceMobileApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('Home Service'), findsOneWidget);

    await _tapVisible(tester, find.text('Customer · Usman'));

    expect(find.text('Home Service · Services'), findsOneWidget);
    expect(find.text('Pipe & Tap Leak Repair'), findsOneWidget);
    expect(find.text('PKR 800'), findsOneWidget);

    await _tapVisible(tester, find.text('Book Now').first);

    expect(find.text('Confirm Booking'), findsOneWidget);
    expect(find.text('Tariq Mahmood'), findsOneWidget);

    await _tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Confirm Booking · PKR 800'),
    );

    expect(find.text('My Bookings'), findsAtLeastNWidgets(1));
  });

  testWidgets('Pending worker is gated behind Admin CNIC verification screen', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final backend = LocalStoreBackend(seedInitialData: true);
    await tester.pumpWidget(HomeServiceMobileApp(backend: backend));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Pending Worker · Nadeem'));

    expect(find.text('Awaiting Admin Approval'), findsOneWidget);
    expect(find.text('33104-5528190-3'), findsOneWidget);
    expect(find.text('Available for New Bookings'), findsNothing);
  });

  testWidgets('Verified worker accesses active job console and earnings', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final backend = LocalStoreBackend(seedInitialData: true);
    await tester.pumpWidget(HomeServiceMobileApp(backend: backend));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Verified Plumber · Tariq'));

    expect(find.text('Available for New Bookings'), findsOneWidget);
    expect(find.text('Completed Jobs'), findsOneWidget);
  });
}
