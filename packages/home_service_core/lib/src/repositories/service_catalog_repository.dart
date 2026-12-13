import '../models/service_category.dart';
import '../models/service_item.dart';
import '../value_objects/money_pkr.dart';

abstract interface class ServiceCatalogRepository {
  Stream<List<ServiceItem>> watchServices({bool activeOnly = true});

  Future<List<ServiceItem>> listServices({bool activeOnly = true});

  Future<ServiceItem> createService({
    required String title,
    required ServiceCategory category,
    required MoneyPkr fixedPrice,
    required int estimatedDurationMinutes,
    required String description,
  });

  Future<ServiceItem> updateService(ServiceItem service);
}
