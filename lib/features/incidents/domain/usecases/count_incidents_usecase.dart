import '../repositories/incident_repository.dart';

class CountIncidentsUseCase {
  CountIncidentsUseCase(this._repository);

  final IncidentRepository _repository;

  Future<int> call() => _repository.incidentsCount();
}
