import 'package:home_service_core/home_service_core.dart';
import 'package:test/test.dart';

void main() {
  group('BookingStatus transitions', () {
    test('allows valid lifecycle transitions', () {
      expect(BookingStatus.pending.canTransitionTo(BookingStatus.accepted), isTrue);
      expect(BookingStatus.pending.canTransitionTo(BookingStatus.rejected), isTrue);
      expect(BookingStatus.pending.canTransitionTo(BookingStatus.cancelled), isTrue);
      expect(BookingStatus.accepted.canTransitionTo(BookingStatus.completed), isTrue);
      expect(BookingStatus.accepted.canTransitionTo(BookingStatus.cancelled), isTrue);
    });

    test('blocks illegal jumps and transitions out of terminal states', () {
      expect(BookingStatus.pending.canTransitionTo(BookingStatus.completed), isFalse);
      expect(BookingStatus.completed.canTransitionTo(BookingStatus.pending), isFalse);
      expect(BookingStatus.rejected.canTransitionTo(BookingStatus.accepted), isFalse);
      expect(BookingStatus.cancelled.isTerminal, isTrue);

      expect(
        () => BookingStatus.completed.requireTransitionTo(BookingStatus.pending),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });
  });
}
