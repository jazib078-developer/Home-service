import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import 'app/admin_session.dart';
import 'app/admin_theme.dart';
import 'app/backend_factory.dart';
import 'features/auth/admin_login_screen.dart';
import 'features/dashboard/admin_portal_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(HomeServiceAdminApp(backend: AdminBackendFactory.create()));
}

class HomeServiceAdminApp extends StatefulWidget {
  const HomeServiceAdminApp({
    required this.backend,
    super.key,
  });

  final HomeServiceBackend backend;

  @override
  State<HomeServiceAdminApp> createState() => _HomeServiceAdminAppState();
}

class _HomeServiceAdminAppState extends State<HomeServiceAdminApp> {
  late final AdminSessionController _session;

  @override
  void initState() {
    super.initState();
    _session = AdminSessionController(widget.backend);
  }

  @override
  void dispose() {
    _session.dispose();
    unawaited(widget.backend.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AdminSessionController>.value(
      value: _session,
      child: MaterialApp(
        title: 'Home Service · Admin Portal',
        debugShowCheckedModeBanner: false,
        theme: buildAdminTheme(),
        home: Consumer<AdminSessionController>(
          builder: (context, session, _) {
            return session.isSignedIn
                ? const AdminPortalShell()
                : const AdminLoginScreen();
          },
        ),
      ),
    );
  }
}
