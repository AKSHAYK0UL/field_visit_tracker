import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

class GetVisitById {
  const GetVisitById(this._repository);
  final VisitRepository _repository;

  Future<Visit?> call(String id) => _repository.getVisitById(id);
}
