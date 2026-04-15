import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../data/services/incident_local_loader.dart';
import '../../domain/entities/incident.dart';
import '../../domain/usecases/add_incident_usecase.dart';
import '../../domain/usecases/add_incidents_usecase.dart';
import '../../domain/usecases/count_incidents_usecase.dart';
import '../../domain/usecases/sync_pending_incidents_usecase.dart';
import '../../domain/usecases/watch_incidents_usecase.dart';
import '../../domain/usecases/watch_pending_sync_count_usecase.dart';
import 'incidents_state.dart';

class IncidentsCubit extends Cubit<IncidentsState> {
  IncidentsCubit({
    required WatchIncidentsUseCase watchIncidentsUseCase,
    required AddIncidentUseCase addIncidentUseCase,
    required AddIncidentsUseCase addIncidentsUseCase,
    required CountIncidentsUseCase countIncidentsUseCase,
    required WatchPendingSyncCountUseCase watchPendingSyncCountUseCase,
    required SyncPendingIncidentsUseCase syncPendingIncidentsUseCase,
    required IncidentLocalLoader incidentLocalLoader,
  }) : _watchIncidentsUseCase = watchIncidentsUseCase,
       _addIncidentUseCase = addIncidentUseCase,
       _addIncidentsUseCase = addIncidentsUseCase,
       _countIncidentsUseCase = countIncidentsUseCase,
       _watchPendingSyncCountUseCase = watchPendingSyncCountUseCase,
       _syncPendingIncidentsUseCase = syncPendingIncidentsUseCase,
       _incidentLocalLoader = incidentLocalLoader,
       super(const IncidentsState()) {
    start();
  }

  final WatchIncidentsUseCase _watchIncidentsUseCase;
  final AddIncidentUseCase _addIncidentUseCase;
  final AddIncidentsUseCase _addIncidentsUseCase;
  final CountIncidentsUseCase _countIncidentsUseCase;
  final WatchPendingSyncCountUseCase _watchPendingSyncCountUseCase;
  final SyncPendingIncidentsUseCase _syncPendingIncidentsUseCase;
  final IncidentLocalLoader _incidentLocalLoader;

  StreamSubscription<List<Incident>>? _incidentsSubscription;
  StreamSubscription<int>? _pendingSyncSubscription;
  bool _isSeedingLocal = false;
  bool _localSeedAttempted = false;

  static const String _defaultLocalAssetPath = 'data/incidents_grande_sp_15000.json';

  Future<void> start() async {
    await _incidentsSubscription?.cancel();
    await _pendingSyncSubscription?.cancel();

    _incidentsSubscription = _watchIncidentsUseCase().listen((incidents) {
      emit(state.copyWith(incidents: incidents, isLoading: false));
    });
    _pendingSyncSubscription = _watchPendingSyncCountUseCase().listen((count) {
      emit(state.copyWith(pendingSyncCount: count));
    });

    emit(state.copyWith(isLoading: false));
  }

  Future<void> createIncident({
    required String title,
    required String description,
    required double latitude,
    required double longitude,
  }) async {
    final incident = Incident(
      id: const Uuid().v4(),
      title: title,
      description: description,
      latitude: latitude,
      longitude: longitude,
      syncStatus: IncidentSyncStatus.pending,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _addIncidentUseCase(incident);
  }

  Future<void> syncPendingIncidents() async {
    emit(state.copyWith(isSyncing: true, lastSyncResult: null));
    final synced = await _syncPendingIncidentsUseCase();
    emit(state.copyWith(isSyncing: false, lastSyncResult: 'Sincronizadas $synced ocorrencias'));
  }

  Future<void> seedLocalIfEmpty({String assetPath = _defaultLocalAssetPath}) async {
    if (_localSeedAttempted || _isSeedingLocal) {
      return;
    }

    _localSeedAttempted = true;
    _isSeedingLocal = true;

    try {
      final count = await _countIncidentsUseCase();
      if (count > 0) {
        return;
      }

      emit(state.copyWith(isLoading: true));
      final incidents = await _incidentLocalLoader.loadFromAsset(assetPath);
      await _addIncidentsUseCase(incidents);
      emit(
        state.copyWith(
          isLoading: false,
          lastSyncResult: 'Carga inicial aplicada: ${incidents.length} ocorrencias',
        ),
      );
    } catch (_) {
      emit(state.copyWith(isLoading: false));
    } finally {
      _isSeedingLocal = false;
    }
  }

  @override
  Future<void> close() async {
    await _incidentsSubscription?.cancel();
    await _pendingSyncSubscription?.cancel();
    return super.close();
  }
}
