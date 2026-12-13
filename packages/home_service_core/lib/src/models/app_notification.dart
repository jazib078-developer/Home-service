import 'json_read.dart';

/// In-app and push notification record (`notifications/{id}`).
final class AppNotification {
  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.bookingId,
  });

  final String id;
  final String recipientId;
  final String? bookingId;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      recipientId: recipientId,
      bookingId: bookingId,
      type: type,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'recipientId': recipientId,
        'bookingId': bookingId,
        'type': type,
        'title': title,
        'body': body,
        'isRead': isRead,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppNotification.fromJson(Map<String, Object?> json) {
    final bookingRaw = json['bookingId'];
    return AppNotification(
      id: readString(json, 'id'),
      recipientId: readString(json, 'recipientId'),
      bookingId: bookingRaw is String && bookingRaw.isNotEmpty
          ? bookingRaw
          : null,
      type: readString(json, 'type'),
      title: readString(json, 'title'),
      body: readString(json, 'body'),
      isRead: readBool(json, 'isRead'),
      createdAt: readDateTime(json, 'createdAt'),
    );
  }
}
