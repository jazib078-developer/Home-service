import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/backend_factory.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/error_banner.dart';

/// Mobile + OTP entry screen matching SRS Sections 7 & 12 (no guest access).
class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({super.key});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();

  UserRole _selectedRole = UserRole.customer;
  OtpChallenge? _challenge;
  bool _isBusy = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _errorMessage = null;
      _isBusy = true;
    });
    try {
      final phone = PakistaniPhone.parse(_phoneController.text);
      final challenge = await context.read<SessionController>().requestOtp(phone);
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        if (challenge.devCodeHint != null) {
          _otpController.text = challenge.devCodeHint!;
        }
      });
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.message);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final challenge = _challenge;
    if (challenge == null) return;

    setState(() {
      _errorMessage = null;
      _isBusy = true;
    });

    try {
      await context.read<SessionController>().completeOtpLogin(
            verificationId: challenge.verificationId,
            smsCode: _otpController.text,
            preferredRole: _selectedRole,
            fullName: _nameController.text,
            defaultAddress: _addressController.text,
          );
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.message);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _quickDemoLogin(String phoneRaw, UserRole role) async {
    _phoneController.text = phoneRaw;
    _selectedRole = role;
    setState(() {
      _errorMessage = null;
      _isBusy = true;
    });
    try {
      final phone = PakistaniPhone.parse(phoneRaw);
      final session = context.read<SessionController>();
      final challenge = await session.requestOtp(phone);
      await session.completeOtpLogin(
        verificationId: challenge.verificationId,
        smsCode: challenge.devCodeHint ?? LocalStoreBackend.devOtpCode,
        preferredRole: role,
      );
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.message);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  _BrandHeader(),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _challenge == null
                                ? 'Sign in with Mobile Number'
                                : 'Enter Verification Code',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _challenge == null
                                ? 'Verified access only. Select your role and enter your Pakistani mobile number.'
                                : 'Code sent to ${_challenge!.phone.localFormatted}.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_errorMessage != null) ...[
                            ErrorBanner(message: _errorMessage!),
                            const SizedBox(height: 14),
                          ],
                          if (_challenge == null) ...[
                            SegmentedButton<UserRole>(
                              segments: const [
                                ButtonSegment(
                                  value: UserRole.customer,
                                  label: Text('Customer'),
                                  icon: Icon(Icons.home_repair_service_outlined),
                                ),
                                ButtonSegment(
                                  value: UserRole.worker,
                                  label: Text('Worker'),
                                  icon: Icon(Icons.engineering_outlined),
                                ),
                              ],
                              selected: {_selectedRole},
                              onSelectionChanged: _isBusy
                                  ? null
                                  : (selection) {
                                      setState(() => _selectedRole = selection.first);
                                    },
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              enabled: !_isBusy,
                              decoration: const InputDecoration(
                                labelText: 'Mobile Number',
                                hintText: '0300-1112233',
                                prefixIcon: Icon(Icons.phone_android_rounded),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _nameController,
                              enabled: !_isBusy,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Full Name (required for new users)',
                                hintText: 'e.g. Hamza Tariq',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            if (_selectedRole == UserRole.customer) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _addressController,
                                enabled: !_isBusy,
                                decoration: const InputDecoration(
                                  labelText: 'Home Address (optional)',
                                  hintText: 'Peoples Colony, Faisalabad',
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _isBusy ? null : _sendOtp,
                              child: _isBusy
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Send OTP'),
                            ),
                          ] else ...[
                            if (_challenge!.devCodeHint != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.infoSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Local demo OTP: ${_challenge!.devCodeHint}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.info,
                                  ),
                                ),
                              ),
                            TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              enabled: !_isBusy,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: '6-Digit OTP Code',
                                hintText: '123456',
                                prefixIcon: Icon(Icons.lock_outline_rounded),
                                counterText: '',
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _isBusy ? null : _verifyOtp,
                              child: _isBusy
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Verify & Continue'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _isBusy
                                  ? null
                                  : () => setState(() {
                                        _challenge = null;
                                        _errorMessage = null;
                                      }),
                              child: const Text('Change Mobile Number'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DemoQuickAccess(
                    isBusy: _isBusy,
                    onSelect: _quickDemoLogin,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    BackendFactory.modeLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'UAF · DEPT. OF IT · FYP 2026',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.9,
              fontWeight: FontWeight.w600,
              color: Color(0xFF93C5FD),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Home Service',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Trusted CNIC-verified technicians with transparent fixed pricing.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFFCBD5E1),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoQuickAccess extends StatelessWidget {
  const _DemoQuickAccess({
    required this.isBusy,
    required this.onSelect,
  });

  final bool isBusy;
  final Future<void> Function(String phone, UserRole role) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Seeded Demo Accounts (OTP: 123456)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.person_outline, size: 16),
                label: const Text('Customer · Usman'),
                onPressed: isBusy
                    ? null
                    : () => onSelect('0300-1112233', UserRole.customer),
              ),
              ActionChip(
                avatar: const Icon(Icons.verified_user_outlined, size: 16),
                label: const Text('Verified Plumber · Tariq'),
                onPressed: isBusy
                    ? null
                    : () => onSelect('0321-7778899', UserRole.worker),
              ),
              ActionChip(
                avatar: const Icon(Icons.hourglass_empty_rounded, size: 16),
                label: const Text('Pending Worker · Nadeem'),
                onPressed: isBusy
                    ? null
                    : () => onSelect('0301-9998877', UserRole.worker),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
