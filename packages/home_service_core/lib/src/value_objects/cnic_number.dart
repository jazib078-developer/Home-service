import '../errors/domain_exception.dart';

/// Validated Pakistani National Identity Card (CNIC) number.
///
/// Enforces the 13-digit NADRA structure `XXXXX-XXXXXXX-X` and rejects
/// degenerate patterns such as repeated identical digits.
final class CnicNumber {
  CnicNumber._(this.digits);

  /// 13 raw numeric digits without hyphens.
  final String digits;

  static final RegExp _digitsOnly = RegExp(r'^\d{13}$');
  static final RegExp _repeatedDigits = RegExp(r'^(\d)\1{12}$');

  /// Parses and validates [raw] CNIC (with or without hyphens/spaces).
  factory CnicNumber.parse(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[\s-]'), '');
    if (!_digitsOnly.hasMatch(normalized)) {
      throw const ValidationException(
        'CNIC must contain exactly 13 digits (XXXXX-XXXXXXX-X).',
        code: 'invalid_cnic_length',
      );
    }
    if (_repeatedDigits.hasMatch(normalized)) {
      throw const ValidationException(
        'Enter a valid CNIC number.',
        code: 'invalid_cnic_pattern',
      );
    }
    final provinceDigit = int.parse(normalized[0]);
    if (provinceDigit < 1 || provinceDigit > 7) {
      throw const ValidationException(
        'CNIC must begin with a valid NADRA region code (1-7).',
        code: 'invalid_cnic_region',
      );
    }
    return CnicNumber._(normalized);
  }

  /// Returns `null` instead of throwing when [raw] is invalid.
  static CnicNumber? tryParse(String raw) {
    try {
      return CnicNumber.parse(raw);
    } on ValidationException {
      return null;
    }
  }

  /// Canonical dashed format: `33100-1234567-1`.
  String get formatted =>
      '${digits.substring(0, 5)}-${digits.substring(5, 12)}-${digits.substring(12)}';

  /// Privacy-preserving mask for customer-facing cards: `33100-*******-1`.
  String get masked =>
      '${digits.substring(0, 5)}-*******-${digits.substring(12)}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CnicNumber && other.digits == digits;

  @override
  int get hashCode => digits.hashCode;

  @override
  String toString() => formatted;
}
