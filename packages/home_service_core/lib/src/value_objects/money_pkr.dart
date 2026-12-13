import 'package:intl/intl.dart';

import '../errors/domain_exception.dart';

/// Immutable non-negative PKR amount used for fixed-price service listings.
final class MoneyPkr {
  const MoneyPkr._(this.amount);

  final int amount;

  static final NumberFormat _commaFormat = NumberFormat('#,##0', 'en_US');

  factory MoneyPkr.fromInt(int value) {
    if (value < 0) {
      throw const ValidationException(
        'Price cannot be negative.',
        code: 'negative_amount',
      );
    }
    return MoneyPkr._(value);
  }

  /// Formats as `PKR 1,500`.
  String get formatted => 'PKR ${_commaFormat.format(amount)}';

  MoneyPkr operator +(MoneyPkr other) => MoneyPkr._(amount + other.amount);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MoneyPkr && other.amount == amount;

  @override
  int get hashCode => amount.hashCode;

  @override
  String toString() => formatted;
}
