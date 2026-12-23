import '../repositories/visit_repository.dart';

class SyncPendingVisits {
  const SyncPendingVisits(this._repository);
  final VisitRepository _repository;

  Future<SyncSummary> call() => _repository.syncPendingVisits();
}
