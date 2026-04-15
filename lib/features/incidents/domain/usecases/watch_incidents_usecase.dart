import '../entities/incident.dart';
import '../repositories/incident_repository.dart';

class WatchIncidentsUseCase {
  WatchIncidentsUseCase(this._repository);

  final IncidentRepository _repository;

  Stream<List<Incident>> call() => _repository.watchIncidents();
}
