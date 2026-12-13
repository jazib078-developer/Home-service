import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';
import '../../app/backend_factory.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _phoneController = TextEditingController(text: '0307-9441652');
  final _otpController = TextEditingController();

  OtpChallenge? _challenge;
  bool _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _error = null;
      _isBusy = true;
    });
    try {
      final phone = PakistaniPhone.parse(_phoneController.text);
      final challenge =
          await context.read<AdminSessionController>().requestOtp(phone);
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        if (challenge.devCodeHint != null) {
          _otpController.text = challenge.devCodeHint!;
        }
      });
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _verify() async {
    final challenge = _challenge;
    if (challenge == null) return;
    setState(() {
      _error = null;
      _isBusy = true;
    });
    try {
      await context.read<AdminSessionController>().verifyAdminOtp(
            verificationId: challenge.verificationId,
            smsCode: _otpController.text,
          );
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _quickAdminSignIn() async {
    _phoneController.text = '0307-9441652';
    setState(() {
      _error = null;
      _isBusy = true;
    });
    try {
      final session = context.read<AdminSessionController>();
      final challenge =
          await session.requestOtp(PakistaniPhone.parse('0307-9441652'));
      await session.verifyAdminOtp(
        verificationId: challenge.verificationId,
        smsCode: challenge.devCodeHint ?? LocalStoreBackend.devOtpCode,
      );
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AdminColors.navy,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HOME SERVICE · ADMIN PORTAL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.9,
                              color: Color(0xFF93C5FD),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Supervisor & Operations Console',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminColors.dangerSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AdminColors.danger,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: _phoneController,
                      enabled: !_isBusy && _challenge == null,
                      decoration: const InputDecoration(
                        labelText: 'Admin Mobile Number',
                        hintText: '0307-9441652',
                        prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                      ),
                    ),
                    if (_challenge != null) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _otpController,
                        enabled: !_isBusy,
                        decoration: const InputDecoration(
                          labelText: '6-Digit OTP',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _isBusy
                          ? null
                          : (_challenge == null ? _sendOtp : _verify),
                      child: Text(
                        _challenge == null ? 'Request Admin OTP' : 'Verify & Open Portal',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _isBusy ? null : _quickAdminSignIn,
                      child: const Text('Quick Sign In (Seeded Admin · OTP 123456)'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AdminBackendFactory.modeLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AdminColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
