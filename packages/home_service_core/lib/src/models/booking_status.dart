import '../errors/domain_exception.dart';

/// Booking lifecycle enforcing legal state transitions across Customer and Worker apps.
enum BookingStatus {
  pending('pending', 'Pending'),
  accepted('accepted', 'Accepted'),
  completed('completed', 'Completed'),
  rejected('rejected', 'Rejected'),
  cancelled('cancelled', 'Cancelled');

  const BookingStatus(this.wireName, this.displayLabel);

  final String wireName;
  final String displayLabel;

  static const Map<BookingStatus, Set<BookingStatus>> _allowedTransitions = {
    BookingStatus.pending: {
      BookingStatus.accepted,
      BookingStatus.rejected,
      BookingStatus.cancelled,
    },
    BookingStatus.accepted: {
      BookingStatus.completed,
      BookingStatus.cancelled,
    },
    BookingStatus.completed: <BookingStatus>{},
    BookingStatus.rejected: <BookingStatus>{},
    BookingStatus.cancelled: <BookingStatus>{},
  };

  bool get isTerminal => _allowedTransitions[this]!.isEmpty;

  bool get isActive =>
      this == BookingStatus.pending || this == BookingStatus.accepted;

  bool canTransitionTo(BookingStatus next) =>
      _allowedTransitions[this]!.contains(next);

  void requireTransitionTo(BookingStatus next) {
    if (!canTransitionTo(next)) {
      throw InvalidStateTransitionException(
        'Cannot change booking status from $displayLabel to ${next.displayLabel}.',
      );
    }
  }

  static BookingStatus fromWireName(String raw) {
    return BookingStatus.values.firstWhere(
      (status) => status.wireName == raw,
      orElse: () => BookingStatus.pending,
    );
  }
}
