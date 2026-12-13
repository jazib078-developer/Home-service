import '../value_objects/money_pkr.dart';
import '../value_objects/pakistani_phone.dart';
import 'booking_status.dart';
import 'json_read.dart';
import 'service_category.dart';

/// Service booking document stored in `bookings/{id}`.
final class Booking {
  const Booking({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.workerId,
    required this.workerName,
    required this.serviceId,
    required this.serviceTitle,
    required this.category,
    required this.fixedPrice,
    required this.scheduledDate,
    required this.timeSlot,
    required this.address,
    required this.notes,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.rejectionOrCancelReason,
  });

  final String id;
  final String customerId;
  final String customerName;
  final PakistaniPhone customerPhone;
  final String workerId;
  final String workerName;
  final String serviceId;
  final String serviceTitle;
  final ServiceCategory category;
  final MoneyPkr fixedPrice;
  final String scheduledDate;
  final String timeSlot;
  final String address;
  final String notes;
  final String paymentMethod;
  final BookingStatus status;
  final String? rejectionOrCancelReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  Booking transitionTo(
    BookingStatus nextStatus, {
    required DateTime at,
    String? reason,
  }) {
    status.requireTransitionTo(nextStatus);
    return Booking(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      workerId: workerId,
      workerName: workerName,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      category: category,
      fixedPrice: fixedPrice,
      scheduledDate: scheduledDate,
      timeSlot: timeSlot,
      address: address,
      notes: notes,
      paymentMethod: paymentMethod,
      status: nextStatus,
      rejectionOrCancelReason: reason ?? rejectionOrCancelReason,
      createdAt: createdAt,
      updatedAt: at,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone.e164,
        'workerId': workerId,
        'workerName': workerName,
        'serviceId': serviceId,
        'serviceTitle': serviceTitle,
        'category': category.wireName,
        'fixedPricePkr': fixedPrice.amount,
        'scheduledDate': scheduledDate,
        'timeSlot': timeSlot,
        'address': address,
        'notes': notes,
        'paymentMethod': paymentMethod,
        'status': status.wireName,
        'rejectionOrCancelReason': rejectionOrCancelReason,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Booking.fromJson(Map<String, Object?> json) {
    final reasonRaw = json['rejectionOrCancelReason'];
    return Booking(
      id: readString(json, 'id'),
      customerId: readString(json, 'customerId'),
      customerName: readString(json, 'customerName'),
      customerPhone: PakistaniPhone.parse(readString(json, 'customerPhone')),
      workerId: readString(json, 'workerId'),
      workerName: readString(json, 'workerName'),
      serviceId: readString(json, 'serviceId'),
      serviceTitle: readString(json, 'serviceTitle'),
      category: ServiceCategory.fromWireName(readString(json, 'category')),
      fixedPrice: MoneyPkr.fromInt(readInt(json, 'fixedPricePkr')),
      scheduledDate: readString(json, 'scheduledDate'),
      timeSlot: readString(json, 'timeSlot'),
      address: readString(json, 'address'),
      notes: readString(json, 'notes'),
      paymentMethod: readString(
        json,
        'paymentMethod',
        fallback: 'Cash on Delivery',
      ),
      status: BookingStatus.fromWireName(
        readString(json, 'status', fallback: 'pending'),
      ),
      rejectionOrCancelReason: reasonRaw is String && reasonRaw.isNotEmpty
          ? reasonRaw
          : null,
      createdAt: readDateTime(json, 'createdAt'),
      updatedAt: readDateTime(json, 'updatedAt'),
    );
  }
}
