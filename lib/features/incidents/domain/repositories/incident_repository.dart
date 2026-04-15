import '../entities/incident.dart';

abstract class IncidentRepository {
  Stream<List<Incident>> watchIncidents();
  Stream<int> watchPendingSyncCount();
  Future<int> incidentsCount();
  Future<void> addIncident(Incident incident);
  Future<void> addIncidents(List<Incident> incidents);
  Future<int> syncPendingIncidents();
}
