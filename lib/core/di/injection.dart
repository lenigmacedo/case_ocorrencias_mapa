import 'package:get_it/get_it.dart';

import '../database/app_database.dart';
import '../../features/incidents/data/datasources/incident_local_data_source.dart';
import '../../features/incidents/data/repositories/incident_repository_impl.dart';
import '../../features/incidents/domain/repositories/incident_repository.dart';
import '../../features/incidents/domain/usecases/add_incident_usecase.dart';
import '../../features/incidents/domain/usecases/add_incidents_usecase.dart';
import '../../features/incidents/domain/usecases/count_incidents_usecase.dart';
import '../../features/incidents/domain/usecases/watch_incidents_usecase.dart';
import '../../features/incidents/domain/usecases/watch_pending_sync_count_usecase.dart';
import '../../features/incidents/domain/usecases/sync_pending_incidents_usecase.dart';
import '../../features/incidents/data/services/incident_local_loader.dart';
import '../../features/incidents/presentation/bloc/incidents_cubit.dart';
import '../../features/sync/application/incident_sync_orchestrator.dart';
import '../../features/sync/data/fake_sync_gateway.dart';
import '../../features/sync/domain/sync_gateway.dart';
import '../../features/sync/domain/sync_service.dart';
import '../../features/map/data/repositories/map_tile_cache_repository_impl.dart';
import '../../features/map/data/services/cached_osm_tile_provider.dart';
import '../../features/map/data/services/map_tile_cache_policy.dart';
import '../../features/map/data/services/tile_cache_store.dart';
import '../../features/map/data/services/tile_cache_warmup_service.dart';
import '../../features/map/domain/repositories/map_tile_cache_repository.dart';
import '../../features/map/domain/usecases/clean_expired_map_tile_cache_usecase.dart';
import '../../features/map/domain/usecases/warmup_map_tile_cache_usecase.dart';
import '../../features/map/presentation/bloc/map_cubit.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  if (getIt.isRegistered<AppDatabase>()) {
    return;
  }

  getIt.registerLazySingleton<AppDatabase>(AppDatabase.new);
  getIt.registerLazySingleton<TileCacheStore>(() => TileCacheStore(database: getIt<AppDatabase>()));
  await getIt<TileCacheStore>().initialize();
  getIt.registerLazySingleton<TileCacheWarmupService>(
    () => TileCacheWarmupService(
      cacheStore: getIt<TileCacheStore>(),
      tileUrlTemplate: MapTileCachePolicy.tileUrlTemplate,
      maxTilesPerWarmup: MapTileCachePolicy.maxTilesPerWarmup,
      warmupCooldown: MapTileCachePolicy.warmupCooldown,
    ),
  );
  getIt.registerLazySingleton<MapTileCacheRepository>(
    () => MapTileCacheRepositoryImpl(getIt<TileCacheStore>(), getIt<TileCacheWarmupService>()),
  );
  getIt.registerLazySingleton<WarmupMapTileCacheUseCase>(
    () => WarmupMapTileCacheUseCase(getIt<MapTileCacheRepository>()),
  );
  getIt.registerLazySingleton<CleanExpiredMapTileCacheUseCase>(
    () => CleanExpiredMapTileCacheUseCase(getIt<MapTileCacheRepository>()),
  );
  getIt.registerLazySingleton<CachedOsmTileProvider>(
    () => CachedOsmTileProvider(
      cacheStore: getIt<TileCacheStore>(),
      warmupService: getIt<TileCacheWarmupService>(),
    ),
  );
  getIt.registerLazySingleton<IncidentLocalDataSource>(
    () => IncidentLocalDataSource(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<IncidentLocalLoader>(IncidentLocalLoader.new);
  getIt.registerLazySingleton<SyncGateway>(FakeSyncGateway.new);
  getIt.registerLazySingleton<SyncService>(
    () => SyncService(getIt<AppDatabase>(), getIt<SyncGateway>()),
  );
  getIt.registerLazySingleton<IncidentSyncOrchestrator>(
    () => IncidentSyncOrchestrator(getIt<SyncService>()),
  );
  getIt.registerLazySingleton<IncidentRepository>(
    () => IncidentRepositoryImpl(getIt<IncidentLocalDataSource>(), getIt<SyncService>()),
  );
  getIt.registerLazySingleton(() => WatchIncidentsUseCase(getIt<IncidentRepository>()));
  getIt.registerLazySingleton(() => AddIncidentUseCase(getIt<IncidentRepository>()));
  getIt.registerLazySingleton(() => AddIncidentsUseCase(getIt<IncidentRepository>()));
  getIt.registerLazySingleton(() => CountIncidentsUseCase(getIt<IncidentRepository>()));
  getIt.registerLazySingleton(() => WatchPendingSyncCountUseCase(getIt<IncidentRepository>()));
  getIt.registerLazySingleton(() => SyncPendingIncidentsUseCase(getIt<IncidentRepository>()));
  getIt.registerFactory<MapCubit>(
    () => MapCubit(
      warmupMapTileCacheUseCase: getIt<WarmupMapTileCacheUseCase>(),
      cleanExpiredMapTileCacheUseCase: getIt<CleanExpiredMapTileCacheUseCase>(),
    ),
  );
  getIt.registerFactory(
    () => IncidentsCubit(
      watchIncidentsUseCase: getIt<WatchIncidentsUseCase>(),
      addIncidentUseCase: getIt<AddIncidentUseCase>(),
      addIncidentsUseCase: getIt<AddIncidentsUseCase>(),
      countIncidentsUseCase: getIt<CountIncidentsUseCase>(),
      watchPendingSyncCountUseCase: getIt<WatchPendingSyncCountUseCase>(),
      syncPendingIncidentsUseCase: getIt<SyncPendingIncidentsUseCase>(),
      incidentLocalLoader: getIt<IncidentLocalLoader>(),
    ),
  );
}
