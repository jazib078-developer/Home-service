import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/error_banner.dart';

/// Formats 13 numeric digits into Pakistani CNIC `XXXXX-XXXXXXX-X`.
class CnicInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clamped =
        digitsOnly.length > 13 ? digitsOnly.substring(0, 13) : digitsOnly;

    final buffer = StringBuffer();
    for (var i = 0; i < clamped.length; i++) {
      if (i == 5 || i == 12) buffer.write('-');
      buffer.write(clamped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class WorkerRegistrationScreen extends StatefulWidget {
  const WorkerRegistrationScreen({
    this.existingProfile,
    this.onSubmitted,
    super.key,
  });

  final WorkerProfile? existingProfile;
  final VoidCallback? onSubmitted;

  @override
  State<WorkerRegistrationScreen> createState() =>
      _WorkerRegistrationScreenState();
}

class _WorkerRegistrationScreenState extends State<WorkerRegistrationScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _cnicController;
  late final TextEditingController _experienceController;
  late final TextEditingController _areaController;
  late final TextEditingController _bioController;
  late ServiceCategory _category;

  bool _photoAttached = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final session = context.read<SessionController>();
    final profile = widget.existingProfile;
    _nameController = TextEditingController(
      text: profile?.fullName ?? session.currentUser?.fullName ?? '',
    );
    _cnicController = TextEditingController(
      text: profile?.cnic.formatted ?? '',
    );
    _experienceController = TextEditingController(
      text: profile != null ? profile.experienceYears.toString() : '2',
    );
    _areaController = TextEditingController(
      text: profile?.serviceArea ?? 'Peoples Colony, Faisalabad',
    );
    _bioController = TextEditingController(text: profile?.bio ?? '');
    _category = profile?.primaryCategory ?? ServiceCategory.plumber;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cnicController.dispose();
    _experienceController.dispose();
    _areaController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = context.read<SessionController>();
    final user = session.currentUser;
    if (user == null) return;

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final cnic = CnicNumber.parse(_cnicController.text);
      final experience = int.tryParse(_experienceController.text.trim());
      if (experience == null) {
        throw const ValidationException('Enter valid years of experience.');
      }
      if (!_photoAttached) {
        throw const ValidationException(
          'Attach your profile & CNIC verification reference.',
        );
      }

      await session.backend.workers.submitWorkerProfile(
        userId: user.id,
        fullName: _nameController.text,
        cnic: cnic,
        primaryCategory: _category,
        experienceYears: experience,
        serviceArea: _areaController.text,
        bio: _bioController.text,
        photoReference: 'cnic_verified_upload_${user.id}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Worker profile submitted for Admin CNIC review.'),
        ),
      );
      widget.onSubmitted?.call();
    } on DomainException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Worker CNIC Registration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Only CNIC-verified technicians appear to customers. Admin will review your CNIC before activating job requests.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null) ...[
                    ErrorBanner(message: _errorMessage!),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: _nameController,
                    enabled: !_isSubmitting,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name (as on CNIC)',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cnicController,
                    enabled: !_isSubmitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CnicInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'CNIC Number',
                      hintText: '33100-1234567-1',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ServiceCategory>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Primary Trade / Skill',
                      prefixIcon: Icon(Icons.build_outlined),
                    ),
                    items: [
                      for (final cat in ServiceCategory.values)
                        DropdownMenuItem(
                          value: cat,
                          child: Text(cat.displayLabel),
                        ),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            if (val != null) setState(() => _category = val);
                          },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _experienceController,
                          enabled: !_isSubmitting,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Experience (Yrs)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _areaController,
                          enabled: !_isSubmitting,
                          decoration: const InputDecoration(
                            labelText: 'Service Area',
                            hintText: 'D Ground, Faisalabad',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bioController,
                    enabled: !_isSubmitting,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Work Summary / Tools',
                      hintText: 'Brief summary of your skills...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'CNIC Front & Profile Photo Confirmed',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Admin inspects CNIC during verification.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _photoAttached,
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _photoAttached = v),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.existingProfile == null
                                ? 'Submit for Admin Verification'
                                : 'Resubmit for Verification',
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
