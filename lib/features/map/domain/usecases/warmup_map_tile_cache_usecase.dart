import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart';

import '../repositories/map_tile_cache_repository.dart';

class WarmupMapTileCacheUseCase {
  WarmupMapTileCacheUseCase(this._repository);

  final MapTileCacheRepository _repository;

  Future<void> call({
    required LatLng center,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) {
    return _repository.warmupAroundCenter(
      center: center,
      minZoom: minZoom,
      maxZoom: maxZoom,
      tileMargin: tileMargin,
    );
  }

  Future<void> aroundBounds({
    required LatLngBounds bounds,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) {
    return _repository.warmupAroundBounds(
      bounds: bounds,
      minZoom: minZoom,
      maxZoom: maxZoom,
      tileMargin: tileMargin,
    );
  }

  Future<void> cancel() {
    return _repository.cancelWarmup();
  }
}
