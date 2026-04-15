import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../data/services/map_tile_cache_policy.dart';
import '../../domain/usecases/clean_expired_map_tile_cache_usecase.dart';
import '../../domain/usecases/warmup_map_tile_cache_usecase.dart';
import 'map_state.dart';

class MapCubit extends Cubit<MapState> {
  MapCubit({
    required WarmupMapTileCacheUseCase warmupMapTileCacheUseCase,
    required CleanExpiredMapTileCacheUseCase cleanExpiredMapTileCacheUseCase,
  }) : _warmupMapTileCacheUseCase = warmupMapTileCacheUseCase,
       _cleanExpiredMapTileCacheUseCase = cleanExpiredMapTileCacheUseCase,
       super(const MapState()) {
    unawaited(start());
  }

  static const LatLng _initialCenter = LatLng(-23.55052, -46.63331);

  final WarmupMapTileCacheUseCase _warmupMapTileCacheUseCase;
  final CleanExpiredMapTileCacheUseCase _cleanExpiredMapTileCacheUseCase;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _viewportWarmupDebounce;

  Future<void> start() async {
    emit(state.copyWith(isInitializing: true, lastError: null));
    await _observeConnectivity();

    try {
      emit(state.copyWith(isWarmingUp: true));
      await _cleanExpiredMapTileCacheUseCase(MapTileCachePolicy.ttl);
      await _warmupMapTileCacheUseCase(
        center: _initialCenter,
        minZoom: MapTileCachePolicy.minWarmupZoom,
        maxZoom: MapTileCachePolicy.maxWarmupZoom,
        tileMargin: MapTileCachePolicy.tileMargin,
      );

      emit(state.copyWith(isInitializing: false, isWarmingUp: false, lastError: null));
    } catch (error) {
      emit(state.copyWith(isInitializing: false, isWarmingUp: false, lastError: error.toString()));
    }
  }

  Future<void> _observeConnectivity() async {
    final currentConnectivity = await Connectivity().checkConnectivity();
    _updateOfflineFlag(currentConnectivity);

    await _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(_updateOfflineFlag);
  }

  void _updateOfflineFlag(List<ConnectivityResult> results) {
    final offline = !results.any((result) => result != ConnectivityResult.none);
    emit(state.copyWith(isOffline: offline));
  }

  void scheduleViewportWarmup({required LatLngBounds bounds, required double zoom}) {
    _viewportWarmupDebounce?.cancel();
    unawaited(_warmupMapTileCacheUseCase.cancel());
    _viewportWarmupDebounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_warmupViewport(bounds: bounds, zoom: zoom));
    });
  }

  Future<void> _warmupViewport({required LatLngBounds bounds, required double zoom}) async {
    try {
      await _warmupMapTileCacheUseCase.aroundBounds(
        bounds: bounds,
        minZoom: _viewportMinZoom(zoom),
        maxZoom: _viewportMaxZoom(zoom),
        tileMargin: MapTileCachePolicy.tileMargin,
      );
    } catch (error) {
      emit(state.copyWith(lastError: error.toString()));
    }
  }

  int _viewportMinZoom(double zoom) {
    final zoomFloor = zoom.floor();
    return zoomFloor > 0 ? zoomFloor - 1 : 0;
  }

  int _viewportMaxZoom(double zoom) {
    final zoomCeil = zoom.ceil();
    return zoomCeil + 1;
  }

  @override
  Future<void> close() async {
    _viewportWarmupDebounce?.cancel();
    await _warmupMapTileCacheUseCase.cancel();
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
