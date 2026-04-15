import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import '../datasources/incident_local_data_source.dart';
import '../models/incident_model.dart';
import '../../../sync/domain/sync_service.dart';

class IncidentRepositoryImpl implements IncidentRepository {
  IncidentRepositoryImpl(this._localDataSource, this._syncService);

  final IncidentLocalDataSource _localDataSource;
  final SyncService _syncService;

  @override
  Future<void> addIncident(Incident incident) {
    return _localDataSource.saveIncident(IncidentModel.fromDomain(incident));
  }

  @override
  Future<void> addIncidents(List<Incident> incidents) {
    return _localDataSource.saveIncidents(
      incidents.map(IncidentModel.fromDomain).toList(growable: false),
    );
  }

  @override
  Future<int> incidentsCount() {
    return _localDataSource.incidentsCount();
  }

  @override
  Stream<List<Incident>> watchIncidents() {
    return _localDataSource.watchIncidents().map(
      (items) => items.map((item) => item.toDomain()).toList(growable: false),
    );
  }

  @override
  Stream<int> watchPendingSyncCount() => _localDataSource.watchPendingSyncCount();

  @override
  Future<int> syncPendingIncidents() {
    return _syncService.syncPendingIncidents();
  }
}
