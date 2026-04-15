import 'package:equatable/equatable.dart';

import '../../../../core/database/app_database.dart';

class Incident extends Equatable {
  const Incident({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.description,
  });

  final String id;
  final String title;
  final String? description;
  final double latitude;
  final double longitude;
  final IncidentSyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    latitude,
    longitude,
    syncStatus,
    createdAt,
    updatedAt,
  ];
}
