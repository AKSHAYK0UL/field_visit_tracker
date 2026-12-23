import '../../../../core/error/exceptions.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

class CreateVisit {
  const CreateVisit(this._repository);
  final VisitRepository _repository;

  Future<Visit> call({
    required String shopName,
    required VisitOutcome outcome,
    String? note,
    String? photoPath,
  }) {
    final cleanedName = shopName.trim();
    final cleanedNote = note?.trim();
    if (cleanedName.isEmpty) {
      throw const InvalidVisitException('Shop name is required.');
    }
    return _repository.createVisit(
      shopName: cleanedName,
      outcome: outcome,
      note: cleanedNote == null || cleanedNote.isEmpty ? null : cleanedNote,
      photoPath: photoPath,
    );
  }
}
