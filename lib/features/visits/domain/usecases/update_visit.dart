import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

class UpdateVisit {
  const UpdateVisit(this._repository);
  final VisitRepository _repository;

  Future<Visit> call({
    required String id,
    required String shopName,
    required VisitOutcome outcome,
    String? note,
    String? photoPath,
  }) =>
      _repository.updateVisit(
        id: id,
        shopName: shopName,
        outcome: outcome,
        note: note,
        photoPath: photoPath,
      );
}
