import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/incident.dart';

class IncidentLocalLoader {
  Future<List<Incident>> loadFromAsset(String assetPath, {bool forceSyncedStatus = true}) async {
    final jsonString = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      return const [];
    }

    final incidentsRaw = decoded['incidents'];
    if (incidentsRaw is! List) {
      return const [];
    }

    final incidents = <Incident>[];
    for (final item in incidentsRaw) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      incidents.add(
        Incident(
          id: item['id']?.toString() ?? '',
          title: item['title']?.toString() ?? 'Ocorrencia',
          description: item['description']?.toString(),
          latitude: (item['latitude'] as num?)?.toDouble() ?? 0,
          longitude: (item['longitude'] as num?)?.toDouble() ?? 0,
          syncStatus: forceSyncedStatus
              ? IncidentSyncStatus.synced
              : _parseSyncStatus(item['syncStatus']?.toString()),
          createdAt: DateTime.tryParse(item['createdAt']?.toString() ?? '') ?? DateTime.now(),
          updatedAt: DateTime.tryParse(item['updatedAt']?.toString() ?? '') ?? DateTime.now(),
        ),
      );
    }

    return incidents.where((incident) => incident.id.isNotEmpty).toList(growable: false);
  }

  IncidentSyncStatus _parseSyncStatus(String? raw) {
    switch (raw) {
      case 'pending':
        return IncidentSyncStatus.pending;
      case 'syncing':
        return IncidentSyncStatus.syncing;
      case 'failed':
        return IncidentSyncStatus.failed;
      case 'synced':
      default:
        return IncidentSyncStatus.synced;
    }
  }
}
