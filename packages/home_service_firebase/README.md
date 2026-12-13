# home_service_firebase

Production Firebase implementation of `HomeServiceBackend` (`AuthRepository`,
`ServiceCatalogRepository`, `WorkerRepository`, `BookingRepository`, and
`NotificationRepository`) from `home_service_core`.

## Wiring to a live Firebase project

1. Ensure outbound `pub.dev` access is available and run `flutterfire configure`
   inside `apps/mobile_app` and `apps/admin_web`.
2. Add `home_service_firebase` as a dependency in `apps/mobile_app/pubspec.yaml`
   and `apps/admin_web/pubspec.yaml`.
3. Initialize Firebase (`Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`)
   and return `FirebaseHomeServiceBackend()` when `--dart-define=BACKEND=firebase`.
4. Deploy `firebase/firestore.rules`, `firebase/firestore.indexes.json`, and
   `firebase/functions` via `firebase deploy`.
