# SRS Traceability Matrix (Proposal Pages 1–4)

| Proposal Requirement | Status | Code Location |
|---|---|---|
| Sec 7: Mobile + OTP Sign Up / Login | Implemented | `apps/mobile_app/lib/features/auth/otp_login_screen.dart` |
| Sec 7: Browse Services (Plumber, Electrician, AC, Cleaning, Carpenter) | Implemented | `apps/mobile_app/lib/features/customer/services_catalog_tab.dart` |
| Sec 7: Book Service (service, date, time, address, COD) | Implemented | `apps/mobile_app/lib/features/customer/book_service_screen.dart` |
| Sec 7: View Verified Workers (photo, rating, experience, fixed price) | Implemented | `apps/mobile_app/lib/features/customer/verified_workers_tab.dart` |
| Sec 7: Track Booking (Pending / Accepted / Completed) & History | Implemented | `apps/mobile_app/lib/features/customer/customer_bookings_tab.dart` |
| Sec 7: Rate & Review (1–5 stars + comment) | Milestone 2 | Planned in `docs/MILESTONE_40_PERCENT.md` |
| Sec 8: Worker Register (Name, CNIC, Skill, Experience, Photo) | Implemented | `apps/mobile_app/lib/features/worker/worker_registration_screen.dart` |
| Sec 8: Wait for Admin Verification Gate | Implemented | `apps/mobile_app/lib/features/worker/worker_verification_gate.dart` |
| Sec 8: Accept / Reject / Complete Work & View Earnings | Implemented | `apps/mobile_app/lib/features/worker/worker_jobs_dashboard.dart` |
| Sec 9: Admin Verify Workers (Check CNIC & Approve/Reject) | Implemented | `apps/admin_web/lib/features/dashboard/worker_verification_page.dart` |
| Sec 9: Admin Manage Users & Block | Implemented | `apps/admin_web/lib/features/dashboard/users_directory_page.dart` |
| Sec 9: Admin Manage Bookings | Implemented | `apps/admin_web/lib/features/dashboard/bookings_monitor_page.dart` |
| Sec 9: Admin Manage Services & Fixed Price | Implemented | `apps/admin_web/lib/features/dashboard/services_catalog_page.dart` |
| Sec 9: Complaints Auto/Manual Blocking | Milestone 2 | Planned in `docs/MILESTONE_40_PERCENT.md` |
| Sec 10: Cloud Functions Auto Notification on Booking | Implemented | `firebase/functions/index.js` & `local_store_backend.dart` |
| Sec 12: Role-Based Security & Firestore Rules | Implemented | `firebase/firestore.rules` |
