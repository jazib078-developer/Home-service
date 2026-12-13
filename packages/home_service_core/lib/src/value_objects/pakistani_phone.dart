import '../errors/domain_exception.dart';

/// Validated Pakistani mobile phone number normalized to E.164 (`+923XXXXXXXXX`).
final class PakistaniPhone {
  PakistaniPhone._(this.e164);

  /// Canonical E.164 format, e.g. `+923001234567`.
  final String e164;

  static final RegExp _e164Mobile = RegExp(r'^\+923\d{9}$');

  /// Accepts `03001234567`, `0300-1234567`, `+923001234567`, `923001234567`,
  /// or `3001234567` and normalizes to `+923XXXXXXXXX`.
  factory PakistaniPhone.parse(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    String candidate;
    if (cleaned.startsWith('+92')) {
      candidate = cleaned;
    } else if (cleaned.startsWith('92') && cleaned.length == 12) {
      candidate = '+$cleaned';
    } else if (cleaned.startsWith('03') && cleaned.length == 11) {
      candidate = '+92${cleaned.substring(1)}';
    } else if (cleaned.startsWith('3') && cleaned.length == 10) {
      candidate = '+92$cleaned';
    } else {
      throw const ValidationException(
        'Enter a valid Pakistani mobile number (03XX-XXXXXXX).',
        code: 'invalid_phone',
      );
    }

    if (!_e164Mobile.hasMatch(candidate)) {
      throw const ValidationException(
        'Enter a valid Pakistani mobile number (03XX-XXXXXXX).',
        code: 'invalid_phone',
      );
    }

    return PakistaniPhone._(candidate);
  }

  static PakistaniPhone? tryParse(String raw) {
    try {
      return PakistaniPhone.parse(raw);
    } on ValidationException {
      return null;
    }
  }

  /// Local display format: `0300-1234567`.
  String get localFormatted {
    final national = '0${e164.substring(3)}';
    return '${national.substring(0, 4)}-${national.substring(4)}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is PakistaniPhone && other.e164 == e164;

  @override
  int get hashCode => e164.hashCode;

  @override
  String toString() => e164;
}
