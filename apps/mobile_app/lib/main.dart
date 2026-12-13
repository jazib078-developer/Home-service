import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import 'app/app_theme.dart';
import 'app/backend_factory.dart';
import 'app/session_controller.dart';
import 'features/auth/otp_login_screen.dart';
import 'features/customer/customer_shell.dart';
import 'features/worker/worker_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(HomeServiceMobileApp(backend: BackendFactory.create()));
}

class HomeServiceMobileApp extends StatefulWidget {
  const HomeServiceMobileApp({
    required this.backend,
    super.key,
  });

  final HomeServiceBackend backend;

  @override
  State<HomeServiceMobileApp> createState() => _HomeServiceMobileAppState();
}

class _HomeServiceMobileAppState extends State<HomeServiceMobileApp> {
  late final SessionController _sessionController;

  @override
  void initState() {
    super.initState();
    _sessionController = SessionController(widget.backend);
  }

  @override
  void dispose() {
    _sessionController.dispose();
    unawaited(widget.backend.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionController>.value(
      value: _sessionController,
      child: MaterialApp(
        title: 'Home Service',
        debugShowCheckedModeBanner: false,
        theme: buildHomeServiceTheme(),
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().currentUser;
    if (user == null) {
      return const OtpLoginScreen();
    }

    return switch (user.role) {
      UserRole.worker => const WorkerShell(),
      UserRole.customer => const CustomerShell(),
      UserRole.admin => const _AdminNoticeScreen(),
    };
  }
}

class _AdminNoticeScreen extends StatelessWidget {
  const _AdminNoticeScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Account')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.computer_rounded, size: 48, color: AppColors.navy),
              const SizedBox(height: 12),
              const Text(
                'Use the Admin Web Portal on your browser to verify worker CNICs, manage services, and review bookings.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.read<SessionController>().signOut(),
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
