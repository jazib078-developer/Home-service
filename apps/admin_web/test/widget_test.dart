import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_service_admin/main.dart';
import 'package:home_service_core/home_service_core.dart';

void main() {
  testWidgets('Admin signs in, approves pending worker CNIC, and views services', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final backend = LocalStoreBackend(seedInitialData: true);
    await tester.pumpWidget(HomeServiceAdminApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('Supervisor & Operations Console'), findsOneWidget);

    await tester.tap(find.text('Quick Sign In (Seeded Admin · OTP 123456)'));
    await tester.pumpAndSettle();

    expect(find.text('Platform Overview'), findsOneWidget);
    expect(find.text('Pending CNIC Reviews'), findsOneWidget);

    // Navigate to Verify Workers, filter to Pending, and approve Nadeem Akram
    await tester.tap(find.text('Verify Workers'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pending Verification').first);
    await tester.pumpAndSettle();

    expect(find.text('Nadeem Akram'), findsOneWidget);
    final approveBtn = find.text('Approve CNIC').first;
    await tester.ensureVisible(approveBtn);
    await tester.pumpAndSettle();
    await tester.tap(approveBtn);
    await tester.pumpAndSettle();

    final nadeem = await backend.workers.getWorkerById('usr-wrk-4');
    expect(nadeem?.verificationStatus, VerificationStatus.approved);

    // Navigate to Services Catalog
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.text('Fixed-Price Service Catalog'), findsOneWidget);
    expect(find.text('Pipe & Tap Leak Repair'), findsOneWidget);
  });
}
