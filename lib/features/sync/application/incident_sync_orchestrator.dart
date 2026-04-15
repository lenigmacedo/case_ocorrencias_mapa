import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/database/app_database.dart';
import '../data/fake_sync_gateway.dart';
import '../domain/sync_service.dart';

const String incidentSyncTaskName = 'incident_sync_background_task';
const String incidentSyncPeriodicTaskUniqueName = 'incident_sync_periodic';

@pragma('vm:entry-point')
void incidentSyncCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != incidentSyncTaskName) {
      return true;
    }

    return _runBackgroundSync();
  });
}

Future<bool> _runBackgroundSync() async {
  final database = AppDatabase();
  final syncService = SyncService(database, FakeSyncGateway());

  try {
    await syncService.syncPendingIncidents();
    await database.close();
    return true;
  } catch (_) {
    await database.close();
    return false;
  }
}

class IncidentSyncOrchestrator {
  IncidentSyncOrchestrator(this._syncService);

  final SyncService _syncService;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isStarted = false;
  bool _isSyncing = false;

  Future<void> start() async {
    if (_isStarted) {
      return;
    }

    _isStarted = true;
    await _initializeBackgroundSync();

    final connectivity = Connectivity();
    final current = await connectivity.checkConnectivity();
    if (_isOnline(current)) {
      unawaited(_syncNow());
    }

    _connectivitySubscription = connectivity.onConnectivityChanged.listen((results) {
      if (_isOnline(results)) {
        unawaited(_syncNow());
      }
    });
  }

  Future<void> stop() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _isStarted = false;
  }

  Future<void> _initializeBackgroundSync() async {
    if (!_supportsBackgroundWorkmanager()) {
      return;
    }

    try {
      await Workmanager().initialize(incidentSyncCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        incidentSyncPeriodicTaskUniqueName,
        incidentSyncTaskName,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } on PlatformException catch (error) {
      debugPrint('Workmanager unavailable on this runtime: ${error.message}');
    } on MissingPluginException {
      debugPrint('Workmanager plugin not registered for this platform/runtime.');
    }
  }

  bool _supportsBackgroundWorkmanager() {
    if (kIsWeb) {
      return false;
    }

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> _syncNow() async {
    if (_isSyncing) {
      return;
    }

    _isSyncing = true;
    try {
      await _syncService.syncPendingIncidents();
    } finally {
      _isSyncing = false;
    }
  }
}
