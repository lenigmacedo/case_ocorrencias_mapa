import '../entities/incident.dart';
import '../repositories/incident_repository.dart';

class AddIncidentsUseCase {
  AddIncidentsUseCase(this._repository);

  final IncidentRepository _repository;

  Future<void> call(List<Incident> incidents) => _repository.addIncidents(incidents);
}
