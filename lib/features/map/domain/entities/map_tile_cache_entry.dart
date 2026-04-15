import 'dart:typed_data';

class MapTileCacheEntry {
  const MapTileCacheEntry({
    required this.z,
    required this.x,
    required this.y,
    required this.bytes,
    required this.cachedAt,
  });

  final int z;
  final int x;
  final int y;
  final Uint8List bytes;
  final DateTime cachedAt;

  bool isExpired(Duration ttl, {DateTime? now}) {
    final referenceTime = now ?? DateTime.now();
    return referenceTime.difference(cachedAt) > ttl;
  }
}
