import '../../../../core/database/app_database.dart';
import '../../domain/entities/incident.dart';

class IncidentModel {
  const IncidentModel({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.description,
  });

  factory IncidentModel.fromDomain(Incident incident) {
    return IncidentModel(
      id: incident.id,
      title: incident.title,
      description: incident.description,
      latitude: incident.latitude,
      longitude: incident.longitude,
      syncStatus: incident.syncStatus,
      createdAt: incident.createdAt,
      updatedAt: incident.updatedAt,
    );
  }

  factory IncidentModel.fromData(IncidentRow row) {
    return IncidentModel(
      id: row.id,
      title: row.title,
      description: row.description,
      latitude: row.latitude,
      longitude: row.longitude,
      syncStatus: row.syncStatus,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  final String id;
  final String title;
  final String? description;
  final double latitude;
  final double longitude;
  final IncidentSyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  Incident toDomain() {
    return Incident(
      id: id,
      title: title,
      description: description,
      latitude: latitude,
      longitude: longitude,
      syncStatus: syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
