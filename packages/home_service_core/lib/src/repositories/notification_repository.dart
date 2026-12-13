import '../models/app_notification.dart';

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watchUserNotifications(String userId);

  Future<void> markAsRead(String notificationId);
}
