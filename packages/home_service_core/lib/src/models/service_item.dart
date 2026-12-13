import '../value_objects/money_pkr.dart';
import 'json_read.dart';
import 'service_category.dart';

/// Fixed-price service catalog entry managed by Admin (`services/{id}`).
final class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.title,
    required this.category,
    required this.fixedPrice,
    required this.estimatedDurationMinutes,
    required this.description,
    required this.isActive,
  });

  final String id;
  final String title;
  final ServiceCategory category;
  final MoneyPkr fixedPrice;
  final int estimatedDurationMinutes;
  final String description;
  final bool isActive;

  ServiceItem copyWith({
    String? title,
    ServiceCategory? category,
    MoneyPkr? fixedPrice,
    int? estimatedDurationMinutes,
    String? description,
    bool? isActive,
  }) {
    return ServiceItem(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      fixedPrice: fixedPrice ?? this.fixedPrice,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'category': category.wireName,
        'fixedPricePkr': fixedPrice.amount,
        'estimatedDurationMinutes': estimatedDurationMinutes,
        'description': description,
        'isActive': isActive,
      };

  factory ServiceItem.fromJson(Map<String, Object?> json) {
    return ServiceItem(
      id: readString(json, 'id'),
      title: readString(json, 'title'),
      category: ServiceCategory.fromWireName(readString(json, 'category')),
      fixedPrice: MoneyPkr.fromInt(readInt(json, 'fixedPricePkr')),
      estimatedDurationMinutes:
          readInt(json, 'estimatedDurationMinutes', fallback: 60),
      description: readString(json, 'description'),
      isActive: readBool(json, 'isActive', fallback: true),
    );
  }
}
