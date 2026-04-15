import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart';

abstract class MapTileCacheRepository {
  Future<void> initialize();
  Future<Uint8List?> getTileBytes({required int z, required int x, required int y});
  Future<void> cacheTile({
    required int z,
    required int x,
    required int y,
    required Uint8List bytes,
  });
  Future<void> warmupAroundCenter({
    required LatLng center,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  });
  Future<void> warmupAroundBounds({
    required LatLngBounds bounds,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  });
  Future<void> cancelWarmup();
  Future<void> cleanExpired(Duration ttl);
}
