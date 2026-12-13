'use strict';

const admin = require('firebase-admin');
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require('firebase-functions/v2/firestore');
const {
  buildBookingCreatedNotification,
  buildBookingStatusNotification,
  buildWorkerVerificationNotification,
} = require('./notification_builders');

admin.initializeApp();
const db = admin.firestore();

async function dispatchNotification(payload) {
  if (!payload || !payload.recipientId) {
    return null;
  }

  const notificationRecord = {
    ...payload,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection('notifications').add(notificationRecord);

  // Best-effort FCM push if the recipient registered a device token.
  const userSnap = await db.collection('users').doc(payload.recipientId).get();
  const fcmToken = userSnap.exists ? userSnap.get('fcmToken') : null;
  if (typeof fcmToken === 'string' && fcmToken.length > 0) {
    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: payload.title,
          body: payload.body,
        },
        data: {
          type: String(payload.type || ''),
          bookingId: String(payload.bookingId || ''),
        },
      });
    } catch (err) {
      // Stale tokens should not break notification persistence.
      console.warn('FCM send failed:', err.message);
    }
  }

  return notificationRecord;
}

exports.onBookingCreated = onDocumentCreated('bookings/{bookingId}', async (event) => {
  const snapshot = event.data;
  if (!snapshot) return null;

  const payload = buildBookingCreatedNotification(event.params.bookingId, snapshot.data());
  return dispatchNotification(payload);
});

exports.onBookingStatusUpdated = onDocumentUpdated('bookings/{bookingId}', async (event) => {
  if (!event.data) return null;

  const before = event.data.before.data();
  const after = event.data.after.data();
  const payload = buildBookingStatusNotification(
    event.params.bookingId,
    before ? before.status : null,
    after,
  );

  // Atomically increment worker's completed job counter when booking completes.
  if (before && before.status !== 'completed' && after && after.status === 'completed') {
    await db
      .collection('workers')
      .doc(after.workerId)
      .update({
        completedJobsCount: admin.firestore.FieldValue.increment(1),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
  }

  return dispatchNotification(payload);
});

exports.onWorkerVerificationUpdated = onDocumentUpdated('workers/{workerId}', async (event) => {
  if (!event.data) return null;

  const before = event.data.before.data();
  const after = event.data.after.data();
  const payload = buildWorkerVerificationNotification(
    event.params.workerId,
    before ? before.verificationStatus : null,
    after,
  );

  return dispatchNotification(payload);
});
