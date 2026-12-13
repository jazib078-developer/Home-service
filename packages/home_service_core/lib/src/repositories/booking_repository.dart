import '../models/booking.dart';

abstract interface class BookingRepository {
  Stream<List<Booking>> watchCustomerBookings(String customerId);

  Stream<List<Booking>> watchWorkerBookings(String workerId);

  Stream<List<Booking>> watchAllBookings();

  Future<Booking> createBooking({
    required String customerId,
    required String workerId,
    required String serviceId,
    required String scheduledDate,
    required String timeSlot,
    required String address,
    String notes = '',
  });

  Future<Booking> acceptBooking({
    required String bookingId,
    required String workerId,
  });

  Future<Booking> rejectBooking({
    required String bookingId,
    required String workerId,
    required String reason,
  });

  Future<Booking> completeBooking({
    required String bookingId,
    required String workerId,
  });

  Future<Booking> cancelBooking({
    required String bookingId,
    required String customerId,
    required String reason,
  });
}
