import '../../incidents/domain/entities/incident.dart';

abstract class SyncGateway {
  Future<void> pushIncident(Incident incident);
}
