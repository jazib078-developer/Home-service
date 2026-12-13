import 'auth_repository.dart';
import 'booking_repository.dart';
import 'notification_repository.dart';
import 'service_catalog_repository.dart';
import 'worker_repository.dart';

/// Unified service locator contract implemented by local, HTTP dev, and Firebase backends.
abstract interface class HomeServiceBackend {
  AuthRepository get auth;
  ServiceCatalogRepository get services;
  WorkerRepository get workers;
  BookingRepository get bookings;
  NotificationRepository get notifications;

  Future<void> dispose();
}
