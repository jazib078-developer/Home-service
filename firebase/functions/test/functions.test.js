'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {
  buildBookingCreatedNotification,
  buildBookingStatusNotification,
  buildWorkerVerificationNotification,
} = require('../notification_builders');

test('buildBookingCreatedNotification targets worker with price and slot', () => {
  const notif = buildBookingCreatedNotification('bk-101', {
    workerId: 'w-1',
    customerName: 'Usman Ali',
    serviceTitle: 'Water Pipe Leak Repair',
    scheduledDate: '2026-12-14',
    timeSlot: '10:00 AM - 12:00 PM',
    fixedPricePkr: 1200,
  });

  assert.equal(notif.recipientId, 'w-1');
  assert.equal(notif.bookingId, 'bk-101');
  assert.equal(notif.type, 'booking_created');
  assert.match(notif.body, /PKR 1200/);
  assert.match(notif.body, /Usman Ali/);
  assert.equal(notif.isRead, false);
});

test('buildBookingStatusNotification emits notification only on actual status transition', () => {
  const unchanged = buildBookingStatusNotification('bk-101', 'pending', {
    status: 'pending',
    customerId: 'c-1',
    workerId: 'w-1',
  });
  assert.equal(unchanged, null);

  const accepted = buildBookingStatusNotification('bk-101', 'pending', {
    status: 'accepted',
    customerId: 'c-1',
    workerId: 'w-1',
    workerName: 'Tariq Mahmood',
    serviceTitle: 'AC Gas Refill',
  });
  assert.equal(accepted.recipientId, 'c-1');
  assert.equal(accepted.type, 'booking_accepted');

  const cancelled = buildBookingStatusNotification('bk-101', 'pending', {
    status: 'cancelled',
    customerId: 'c-1',
    workerId: 'w-1',
    customerName: 'Bilal',
    serviceTitle: 'AC Gas Refill',
  });
  assert.equal(cancelled.recipientId, 'w-1');
  assert.equal(cancelled.type, 'booking_cancelled');
});

test('buildWorkerVerificationNotification handles approval and rejection reasons', () => {
  const approved = buildWorkerVerificationNotification('w-55', 'pending', {
    verificationStatus: 'approved',
  });
  assert.equal(approved.recipientId, 'w-55');
  assert.equal(approved.type, 'worker_verified');

  const rejected = buildWorkerVerificationNotification('w-55', 'pending', {
    verificationStatus: 'rejected',
    rejectionReason: 'CNIC photo blurred',
  });
  assert.equal(rejected.type, 'worker_rejected');
  assert.match(rejected.body, /CNIC photo blurred/);
});
