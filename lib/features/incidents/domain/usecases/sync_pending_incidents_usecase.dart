import '../repositories/incident_repository.dart';

class SyncPendingIncidentsUseCase {
  SyncPendingIncidentsUseCase(this._repository);

  final IncidentRepository _repository;

  Future<int> call() => _repository.syncPendingIncidents();
}
