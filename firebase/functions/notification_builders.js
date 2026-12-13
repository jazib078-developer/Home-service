'use strict';

/**
 * Pure domain notification builders used by Cloud Functions triggers.
 * Keeping message composition pure enables deterministic unit testing without emulator boot.
 */

function buildBookingCreatedNotification(bookingId, booking) {
  if (!booking || !booking.workerId) {
    return null;
  }
  const serviceTitle = booking.serviceTitle || 'Home Service';
  const customerName = booking.customerName || 'A customer';
  const slot = [booking.scheduledDate, booking.timeSlot].filter(Boolean).join(' at ');

  return {
    recipientId: booking.workerId,
    bookingId,
    type: 'booking_created',
    title: 'New Service Request',
    body: `${customerName} requested ${serviceTitle}${slot ? ` (${slot})` : ''}. Fixed price: PKR ${booking.fixedPricePkr ?? 0}.`,
    isRead: false,
  };
}

function buildBookingStatusNotification(bookingId, previousStatus, nextBooking) {
  if (!nextBooking || previousStatus === nextBooking.status) {
    return null;
  }

  const serviceTitle = nextBooking.serviceTitle || 'Home Service';
  const workerName = nextBooking.workerName || 'Your assigned technician';
  const customerName = nextBooking.customerName || 'Customer';

  switch (nextBooking.status) {
    case 'accepted':
      return {
        recipientId: nextBooking.customerId,
        bookingId,
        type: 'booking_accepted',
        title: 'Booking Accepted',
        body: `${workerName} accepted your ${serviceTitle} request.`,
        isRead: false,
      };
    case 'rejected':
      return {
        recipientId: nextBooking.customerId,
        bookingId,
        type: 'booking_rejected',
        title: 'Booking Declined',
        body: `${workerName} could not take your ${serviceTitle} request. Please select another verified worker.`,
        isRead: false,
      };
    case 'completed':
      return {
        recipientId: nextBooking.customerId,
        bookingId,
        type: 'booking_completed',
        title: 'Work Marked Complete',
        body: `${workerName} completed ${serviceTitle}. Payable cash on delivery: PKR ${nextBooking.fixedPricePkr ?? 0}.`,
        isRead: false,
      };
    case 'cancelled':
      return {
        recipientId: nextBooking.workerId,
        bookingId,
        type: 'booking_cancelled',
        title: 'Booking Cancelled',
        body: `${customerName} cancelled the ${serviceTitle} request.`,
        isRead: false,
      };
    default:
      return null;
  }
}

function buildWorkerVerificationNotification(workerId, previousStatus, nextWorker) {
  if (!nextWorker || previousStatus === nextWorker.verificationStatus) {
    return null;
  }

  if (nextWorker.verificationStatus === 'approved') {
    return {
      recipientId: workerId,
      bookingId: null,
      type: 'worker_verified',
      title: 'CNIC Verified',
      body: 'Your CNIC has been approved by the admin team. You can now receive customer bookings.',
      isRead: false,
    };
  }

  if (nextWorker.verificationStatus === 'rejected') {
    const reason = nextWorker.rejectionReason
      ? ` Reason: ${nextWorker.rejectionReason}`
      : '';
    return {
      recipientId: workerId,
      bookingId: null,
      type: 'worker_rejected',
      title: 'Verification Requires Attention',
      body: `Your worker verification was rejected.${reason}`,
      isRead: false,
    };
  }

  return null;
}

module.exports = {
  buildBookingCreatedNotification,
  buildBookingStatusNotification,
  buildWorkerVerificationNotification,
};
