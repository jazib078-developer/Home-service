# System Architecture

## Overview

Home Service uses a **3-tier repository-isolated architecture** so UI features never depend directly on storage mechanics or hardcoded screen arrays:

1. **Shared Domain Core (`packages/home_service_core`)**:
   - **Value Objects**: `CnicNumber` (13-digit NADRA `XXXXX-XXXXXXX-X` + province check), `PakistaniPhone` (normalizes `03XX` / `+92` to E.164), `MoneyPkr` (non-negative integer currency).
   - **Booking State Machine (`BookingStatus`)**: Enforces legal transitions (`pending -> accepted | rejected | cancelled`, `accepted -> completed | cancelled`) in `Booking.transitionTo(...)` and throws `InvalidStateTransitionException` on illegal jumps.
   - **Repository Contracts**: `AuthRepository`, `ServiceCatalogRepository`, `WorkerRepository`, `BookingRepository`, `NotificationRepository`, grouped under `HomeServiceBackend`.

2. **Pluggable Data Backends**:
   - `LocalStoreBackend`: Rule-enforcing in-memory backend with JSON snapshot import/export for deterministic unit/widget tests and standalone demos.
   - `HttpApiBackend` + `tools/dev_api`: Pure Dart REST server (`DevApiRouter`) that persists state to `tools/dev_api/data/dev_db.json`, allowing `mobile_app` and `admin_web` to share live updates across processes on a single development machine.
   - `FirebaseHomeServiceBackend` (`packages/home_service_firebase`): Production implementation targeting Firebase Phone Auth + Cloud Firestore + Cloud Functions (`firebase/`).

3. **Presentation Applications**:
   - `apps/mobile_app`: Single Flutter codebase serving both Customer and Worker roles based on `AppUser.role`. Unverified workers are gated behind `WorkerVerificationGate` until Admin approves their CNIC.
   - `apps/admin_web`: Responsive Flutter Web portal using `NavigationRail` on desktop and `NavigationBar` on narrower viewports.

## Security & Trust Boundaries

- **No guest access**: `RootGate` routes unauthenticated sessions strictly to `OtpLoginScreen`.
- **CNIC gate**: `BookingRepository.createBooking` rejects any worker whose `verificationStatus != approved` or `isBlocked == true`.
- **Fixed-price integrity**: Bookings snapshot `service.fixedPrice` at creation time and Firestore rules validate that `fixedPricePkr` equals the catalog document's `fixedPricePkr`.
- **Customer isolation**: Firestore rules (`firebase/firestore.rules`) restrict `/users/{uid}` and `/bookings/{bookingId}` reads to the owning customer, assigned worker, or verified admin.
