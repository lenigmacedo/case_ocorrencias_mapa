import '../entities/incident.dart';
import '../repositories/incident_repository.dart';

class AddIncidentUseCase {
  AddIncidentUseCase(this._repository);

  final IncidentRepository _repository;

  Future<void> call(Incident incident) {
    return _repository.addIncident(incident);
  }
}
