import '../models/service_category.dart';
import '../models/worker_profile.dart';
import '../value_objects/cnic_number.dart';

abstract interface class WorkerRepository {
  /// Returns only admin-approved, unblocked, available workers for customer booking.
  Stream<List<WorkerProfile>> watchEligibleWorkers({ServiceCategory? category});

  /// Admin stream across all verification states.
  Stream<List<WorkerProfile>> watchAllWorkers();

  Stream<WorkerProfile?> watchWorkerById(String workerId);

  Future<WorkerProfile?> getWorkerById(String workerId);

  Future<WorkerProfile> submitWorkerProfile({
    required String userId,
    required String fullName,
    required CnicNumber cnic,
    required ServiceCategory primaryCategory,
    required int experienceYears,
    required String serviceArea,
    required String bio,
    required String photoReference,
  });

  Future<WorkerProfile> setAvailability({
    required String workerId,
    required bool isAvailable,
  });

  Future<WorkerProfile> approveWorker(String workerId);

  Future<WorkerProfile> rejectWorker({
    required String workerId,
    required String reason,
  });

  Future<WorkerProfile> setWorkerBlocked({
    required String workerId,
    required bool isBlocked,
  });
}
