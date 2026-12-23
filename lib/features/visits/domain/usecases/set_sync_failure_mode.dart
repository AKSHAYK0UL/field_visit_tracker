import '../repositories/visit_repository.dart';

class SetSyncFailureMode {
  const SetSyncFailureMode(this._repository);
  final VisitRepository _repository;

  Future<void> call(bool enabled) => _repository.setSyncFailureMode(enabled);
}
