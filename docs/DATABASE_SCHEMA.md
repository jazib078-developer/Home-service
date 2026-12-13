# Firestore & Domain Data Schema

## Collections

### `users/{uid}`
- `id` (string): Firebase Auth UID
- `fullName` (string)
- `phone` (string, E.164 `+923XXXXXXXXX`)
- `role` (`customer` | `worker` | `admin`)
- `city` (string, default `Faisalabad`)
- `defaultAddress` (string)
- `isBlocked` (boolean)
- `createdAt` (ISO-8601 string / Firestore Timestamp)

### `services/{serviceId}`
- `id` (string)
- `title` (string)
- `category` (`plumber` | `electrician` | `ac` | `cleaning` | `carpenter`)
- `fixedPricePkr` (integer > 0)
- `estimatedDurationMinutes` (integer >= 15)
- `description` (string)
- `isActive` (boolean)

### `workers/{workerId}` (document ID matches `users/{uid}`)
- `id` (string)
- `fullName` (string)
- `phone` (string)
- `cnic` (string, canonical `XXXXX-XXXXXXX-X`)
- `primaryCategory` (`plumber` | `electrician` | `ac` | `cleaning` | `carpenter`)
- `experienceYears` (integer)
- `serviceArea` (string)
- `bio` (string)
- `photoReference` (string)
- `verificationStatus` (`pending` | `approved` | `rejected`)
- `rejectionReason` (string | null)
- `isAvailable` (boolean)
- `isBlocked` (boolean)
- `ratingAverage` (number)
- `ratingCount` (integer)
- `completedJobsCount` (integer)
- `createdAt` / `updatedAt` (ISO-8601 strings)

### `bookings/{bookingId}`
- `id`, `customerId`, `customerName`, `customerPhone`
- `workerId`, `workerName`
- `serviceId`, `serviceTitle`, `category`
- `fixedPricePkr` (integer snapshotted from catalog)
- `scheduledDate` (`YYYY-MM-DD`), `timeSlot`, `address`, `notes`
- `paymentMethod` (`Cash on Delivery`)
- `status` (`pending` | `accepted` | `completed` | `rejected` | `cancelled`)
- `rejectionOrCancelReason` (string | null)
- `createdAt`, `updatedAt`

### `notifications/{notificationId}`
- `id`, `recipientId`, `bookingId` (nullable), `type`, `title`, `body`, `isRead`, `createdAt`

## Planned Milestone 2 Collections (Remaining 55%)
- `reviews/{reviewId}`: 1–5 star customer ratings + comment updating `workers/{workerId}` averages via Cloud Function.
- `complaints/{complaintId}`: Customer complaints tied to `bookingId` with admin auto-block threshold enforcement.
