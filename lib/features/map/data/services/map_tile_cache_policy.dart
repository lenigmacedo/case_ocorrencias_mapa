class MapTileCachePolicy {
  const MapTileCachePolicy._();

  static const String tileUrlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // Cache the visible area plus this many tiles around each edge.
  static const int tileMargin = 1;

  // Warmup a broad zoom range for better offline navigation.
  static const int minWarmupZoom = 12;
  static const int maxWarmupZoom = 14;

  // Remove cached tiles older than this window.
  static const Duration ttl = Duration(days: 7);

  // Limit outbound tile traffic per warmup cycle to avoid server rate limits.
  static const int maxTilesPerWarmup = 128;

  // Avoid running warmups too frequently while the camera is moving.
  static const Duration warmupCooldown = Duration(seconds: 45);
}
