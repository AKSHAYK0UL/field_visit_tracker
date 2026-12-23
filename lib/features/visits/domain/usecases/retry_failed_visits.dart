import '../repositories/visit_repository.dart';

class RetryFailedVisits {
  const RetryFailedVisits(this._repository);
  final VisitRepository _repository;

  Future<SyncSummary> call() => _repository.retryFailedVisits();
}
