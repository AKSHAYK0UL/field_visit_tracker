import '../entities/visit.dart';

class SyncSummary {
  const SyncSummary({required this.synced, required this.failed});
  final int synced;
  final int failed;
}

abstract interface class VisitRepository {
  Stream<List<Visit>> watchVisitsForDate(DateTime date);
  Future<List<Visit>> getVisitsForDate(DateTime date);
  Future<Visit?> getVisitById(String id);
  Future<Visit> createVisit({
    required String shopName,
    required VisitOutcome outcome,
    String? note,
    String? photoPath,
  });
  Future<Visit> updateVisit({
    required String id,
    required String shopName,
    required VisitOutcome outcome,
    String? note,
    String? photoPath,
  });
  Future<void> deleteVisit(String id);
  Future<SyncSummary> syncPendingVisits();
  Future<SyncSummary> retryFailedVisits();
  Future<void> setSyncFailureMode(bool enabled);
  Future<String> exportVisitsByDate(DateTime date);
}
