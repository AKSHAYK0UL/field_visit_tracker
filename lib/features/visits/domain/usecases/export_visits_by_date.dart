import '../repositories/visit_repository.dart';

class ExportVisitsByDate {
  const ExportVisitsByDate(this._repository);
  final VisitRepository _repository;

  Future<String> call(DateTime date) => _repository.exportVisitsByDate(date);
}
