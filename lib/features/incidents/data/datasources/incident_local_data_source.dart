import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../models/incident_model.dart';

class IncidentLocalDataSource {
  IncidentLocalDataSource(this._database);

  final AppDatabase _database;

  Stream<List<IncidentModel>> watchIncidents() {
    return _database.watchIncidents().map(
      (rows) => rows.map(IncidentModel.fromData).toList(growable: false),
    );
  }

  Stream<int> watchPendingSyncCount() {
    return _database.watchPendingCount();
  }

  Future<void> saveIncident(IncidentModel incident) async {
    await _database.upsertIncident(
      id: incident.id,
      title: incident.title,
      description: incident.description,
      latitude: incident.latitude,
      longitude: incident.longitude,
      syncStatus: incident.syncStatus,
      createdAt: incident.createdAt,
      updatedAt: incident.updatedAt,
    );
    if (incident.syncStatus == IncidentSyncStatus.pending) {
      await _database.enqueueIncident(incident.id);
    }
  }

  Future<int> incidentsCount() {
    return _database.incidentsCount();
  }

  Future<void> saveIncidents(List<IncidentModel> incidents) async {
    if (incidents.isEmpty) {
      return;
    }

    await _database.transaction(() async {
      final companions = incidents
          .map(
            (incident) => IncidentRowsCompanion.insert(
              id: incident.id,
              title: incident.title,
              description: Value(incident.description),
              latitude: incident.latitude,
              longitude: incident.longitude,
              syncStatus: incident.syncStatus,
              createdAt: incident.createdAt,
              updatedAt: incident.updatedAt,
            ),
          )
          .toList(growable: false);

      await _database.batch((batch) {
        batch.insertAllOnConflictUpdate(_database.incidentRows, companions);
      });

      final pendingIds = incidents
          .where((incident) => incident.syncStatus == IncidentSyncStatus.pending)
          .map((incident) => incident.id)
          .toList(growable: false);

      for (final incidentId in pendingIds) {
        await _database
            .into(_database.syncQueue)
            .insert(
              SyncQueueCompanion.insert(incidentId: incidentId, queuedAt: DateTime.now()),
              mode: InsertMode.insertOrReplace,
            );
      }
    });
  }

  Future<List<IncidentModel>> getPendingIncidents() async {
    final rows = await _database.getPendingIncidents();
    return rows.map(IncidentModel.fromData).toList(growable: false);
  }

  Future<void> markIncidentSynced(String incidentId) {
    return _database.markIncidentSynced(incidentId);
  }
}
