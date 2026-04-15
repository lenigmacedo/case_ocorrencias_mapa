import 'package:equatable/equatable.dart';

import '../../domain/entities/incident.dart';

final class IncidentsState extends Equatable {
  const IncidentsState({
    this.incidents = const [],
    this.pendingSyncCount = 0,
    this.isLoading = true,
    this.isSyncing = false,
    this.lastSyncResult,
  });

  final List<Incident> incidents;
  final int pendingSyncCount;
  final bool isLoading;
  final bool isSyncing;
  final String? lastSyncResult;

  IncidentsState copyWith({
    List<Incident>? incidents,
    int? pendingSyncCount,
    bool? isLoading,
    bool? isSyncing,
    String? lastSyncResult,
  }) {
    return IncidentsState(
      incidents: incidents ?? this.incidents,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncResult: lastSyncResult ?? this.lastSyncResult,
    );
  }

  @override
  List<Object?> get props => [incidents, pendingSyncCount, isLoading, isSyncing, lastSyncResult];
}
