# Home Service — On-Demand Trusted Home Services Platform

**University of Agriculture Faisalabad (UAF) · Department of Information Technology · FYP 2026**  
**Team:** Saqlain Abbas (Leader) & Usman Haider  
**Current Milestone:** ~45% Functional Implementation (Mid-Evaluation Deliverable)

---

## Repository Structure

```text
fyp/
├── packages/
│   ├── home_service_core/      # Shared Dart domain models, Pakistani CNIC & phone value objects,
│   │                           # booking state machine, repository interfaces, LocalStore + HTTP client
│   └── home_service_firebase/  # Production Firebase Auth + Cloud Firestore repository adapter
├── apps/
│   ├── mobile_app/             # Flutter (Dart) Customer & Worker mobile application
│   └── admin_web/              # Flutter Web (Dart) Admin verification & management portal
├── tools/
│   └── dev_api/                # Local Dart REST server with JSON persistence (dev_db.json)
├── firebase/
│   ├── firestore.rules         # Role-based Firestore security rules (SRS Section 12)
│   ├── firestore.indexes.json  # Composite query indexes
│   └── functions/              # Node.js Cloud Functions for booking/verification notifications
├── docs/                       # Architecture, schema, SRS traceability, and 40% milestone notes
└── scripts/                    # Helper scripts for multi-app local evaluation demos
```

---

## Quick Start (Multi-App Demo with Shared Live State)

To demonstrate the **Admin Web Portal approving a worker CNIC** and the **Customer/Worker Mobile App reacting in real time** without requiring paid SMS OTP billing:

1. **Start the local persistence API server** (port `8085`):
   ```powershell
   dart run tools/dev_api/bin/server.dart
   ```
2. **Launch the Admin Web Portal** (in Chrome):
   ```powershell
   cd apps/admin_web
   flutter run -d chrome --dart-define=API_URL=http://localhost:8085
   ```
3. **Launch the Customer + Worker Mobile App** (Windows desktop, Chrome, or Android emulator):
   ```powershell
   cd apps/mobile_app
   flutter run -d windows --dart-define=API_URL=http://localhost:8085
   # On Android emulator, use 10.0.2.2:
   # flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8085
   ```

> **Standalone mode:** Running `flutter run` in either app without `--dart-define=API_URL=...` boots with an isolated in-memory seeded store (`LocalStoreBackend`) so every screen works immediately out of the box.

### Seeded Demo Accounts (Local OTP: `123456`)

| Role | Name | Mobile | Notes |
|---|---|---|---|
| Admin | Saqlain Abbas | `0307-9441652` | Admin Web Portal login |
| Customer | Usman Haider | `0300-1112233` | Pre-seeded Faisalabad address & sample bookings |
| Worker (Verified) | Tariq Mahmood | `0321-7778899` | Plumber · CNIC `33100-4829103-1` (Approved) |
| Worker (Verified) | Kashif Raza | `0333-4445566` | Electrician · CNIC `33102-7193024-5` (Approved) |
| Worker (Verified) | Bilal Ahmed | `0345-6667788` | AC Technician · CNIC `33100-9012345-7` (Approved) |
| Worker (Pending) | Nadeem Akram | `0301-9998877` | Carpenter · CNIC `33104-5528190-3` (Awaiting Admin Review) |

---

## Verification & Automated Tests

```powershell
# 1. Core domain, CNIC/phone value objects, and booking state machine
cd packages/home_service_core && dart analyze && dart test

# 2. Local HTTP API & JSON persistence round-trip
cd tools/dev_api && dart analyze && dart test

# 3. Mobile app static analysis & widget tests
cd apps/mobile_app && flutter analyze && flutter test

# 4. Admin web portal static analysis & widget tests
cd apps/admin_web && flutter analyze && flutter test

# 5. Firebase Cloud Functions notification builder tests
cd firebase/functions && npm test
```
