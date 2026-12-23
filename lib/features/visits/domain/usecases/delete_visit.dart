import '../repositories/visit_repository.dart';

class DeleteVisit {
  const DeleteVisit(this._repository);
  final VisitRepository _repository;

  Future<void> call(String id) => _repository.deleteVisit(id);
}
