import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart';

import '../../domain/repositories/map_tile_cache_repository.dart';
import '../services/tile_cache_store.dart';
import '../services/tile_cache_warmup_service.dart';

class MapTileCacheRepositoryImpl implements MapTileCacheRepository {
  MapTileCacheRepositoryImpl(this._cacheStore, this._warmupService);

  final TileCacheStore _cacheStore;
  final TileCacheWarmupService _warmupService;

  @override
  Future<void> initialize() => _cacheStore.initialize();

  @override
  Future<Uint8List?> getTileBytes({required int z, required int x, required int y}) async {
    await _cacheStore.initialize();
    return _cacheStore.getTileBytes(z: z, x: x, y: y);
  }

  @override
  Future<void> cacheTile({
    required int z,
    required int x,
    required int y,
    required Uint8List bytes,
  }) async {
    await _cacheStore.initialize();
    return _cacheStore.putTile(z: z, x: x, y: y, bytes: bytes);
  }

  @override
  Future<void> warmupAroundCenter({
    required LatLng center,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) async {
    await _cacheStore.initialize();
    return _warmupService.warmupAroundCenter(
      center: center,
      minZoom: minZoom,
      maxZoom: maxZoom,
      tileMargin: tileMargin,
    );
  }

  @override
  Future<void> warmupAroundBounds({
    required LatLngBounds bounds,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) async {
    await _cacheStore.initialize();
    return _warmupService.warmupAroundBounds(
      bounds: bounds,
      minZoom: minZoom,
      maxZoom: maxZoom,
      tileMargin: tileMargin,
    );
  }

  @override
  Future<void> cancelWarmup() {
    _warmupService.cancelCurrentWarmup();
    return Future.value();
  }

  @override
  Future<void> cleanExpired(Duration ttl) async {
    await _cacheStore.initialize();
    return _cacheStore.cleanExpired(ttl);
  }
}
