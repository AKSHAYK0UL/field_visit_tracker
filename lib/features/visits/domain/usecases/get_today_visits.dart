import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

class GetTodayVisits {
  const GetTodayVisits(this._repository);
  final VisitRepository _repository;

  Stream<List<Visit>> call([DateTime? date]) =>
      _repository.watchVisitsForDate(date ?? DateTime.now());
}
