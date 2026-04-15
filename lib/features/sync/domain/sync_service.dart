import '../../../../core/database/app_database.dart';
import '../../incidents/data/models/incident_model.dart';
import 'sync_gateway.dart';

class SyncService {
  SyncService(this._database, this._gateway);

  final AppDatabase _database;
  final SyncGateway _gateway;

  Future<int> syncPendingIncidents() async {
    final pending = await _database.getPendingIncidents();
    var syncedCount = 0;

    for (final row in pending) {
      final incident = IncidentModel.fromData(row).toDomain();
      await _gateway.pushIncident(incident);
      await _database.markIncidentSynced(incident.id);
      syncedCount += 1;
    }

    return syncedCount;
  }
}
