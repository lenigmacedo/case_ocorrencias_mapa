import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart';

import 'tile_cache_store.dart';

typedef TileDownloadCallback =
    Future<TileDownloadResponse> Function({required int z, required int x, required int y});

class TileDownloadResponse {
  const TileDownloadResponse({required this.statusCode, this.bytes, this.retryAfter});

  final int statusCode;
  final Uint8List? bytes;
  final Duration? retryAfter;
}

class TileCacheWarmupService {
  TileCacheWarmupService({
    required TileCacheStore cacheStore,
    required String tileUrlTemplate,
    int maxTilesPerWarmup = 128,
    Duration warmupCooldown = const Duration(seconds: 45),
    DateTime Function()? nowProvider,
    TileDownloadCallback? tileDownloader,
  }) : _cacheStore = cacheStore,
       _tileUrlTemplate = tileUrlTemplate,
       _maxTilesPerWarmup = maxTilesPerWarmup,
       _warmupCooldown = warmupCooldown,
       _nowProvider = nowProvider ?? DateTime.now,
       _httpClient = HttpClient() {
    _httpClient.userAgent = 'ocorrencias_mapa/0.1.0';
    _httpClient.maxConnectionsPerHost = 4;
    _tileDownloader = tileDownloader ?? _downloadFromNetwork;
  }

  final TileCacheStore _cacheStore;
  final String _tileUrlTemplate;
  final int _maxTilesPerWarmup;
  final Duration _warmupCooldown;
  final DateTime Function() _nowProvider;
  final HttpClient _httpClient;
  late final TileDownloadCallback _tileDownloader;
  final Map<String, Future<Uint8List?>> _inFlightDownloads = <String, Future<Uint8List?>>{};
  int _warmupGeneration = 0;
  DateTime? _lastWarmupAt;
  DateTime? _rateLimitedUntil;

  Future<void> warmupAroundCenter({
    required LatLng center,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) async {
    await _cacheStore.initialize();

    final cycleId = _startWarmupCycle();
    if (cycleId == null) {
      return;
    }

    final clampedMin = math.max(0, minZoom);
    final clampedMax = math.max(clampedMin, maxZoom);
    var requestedTiles = 0;

    for (var z = clampedMin; z <= clampedMax; z++) {
      final centerX = _long2tile(center.longitude, z);
      final centerY = _lat2tile(center.latitude, z);
      final maxIndex = (1 << z) - 1;

      final startX = math.max(0, centerX - tileMargin);
      final endX = math.min(maxIndex, centerX + tileMargin);
      final startY = math.max(0, centerY - tileMargin);
      final endY = math.min(maxIndex, centerY + tileMargin);

      for (var x = startX; x <= endX; x++) {
        for (var y = startY; y <= endY; y++) {
          if (!_canContinueWarmup(cycleId: cycleId, requestedTiles: requestedTiles)) {
            _finishWarmupCycle(cycleId);
            return;
          }
          if (_cacheStore.hasTile(z: z, x: x, y: y)) {
            continue;
          }

          requestedTiles++;
          await _downloadOnce(z: z, x: x, y: y);
        }
      }
    }

    _finishWarmupCycle(cycleId);
  }

  Future<void> warmupAroundBounds({
    required LatLngBounds bounds,
    required int minZoom,
    required int maxZoom,
    required int tileMargin,
  }) async {
    await _cacheStore.initialize();

    final cycleId = _startWarmupCycle();
    if (cycleId == null) {
      return;
    }

    final clampedMin = math.max(0, minZoom);
    final clampedMax = math.max(clampedMin, maxZoom);
    final selectedBounds = _expandBounds(bounds, tileMargin);
    var requestedTiles = 0;

    for (var z = clampedMin; z <= clampedMax; z++) {
      final startX = _long2tile(selectedBounds.west, z);
      final endX = _long2tile(selectedBounds.east, z);
      final startY = _lat2tile(selectedBounds.north, z);
      final endY = _lat2tile(selectedBounds.south, z);
      final maxIndex = (1 << z) - 1;

      final normalizedStartX = math.max(0, math.min(startX, endX) - tileMargin);
      final normalizedEndX = math.min(maxIndex, math.max(startX, endX) + tileMargin);
      final normalizedStartY = math.max(0, math.min(startY, endY) - tileMargin);
      final normalizedEndY = math.min(maxIndex, math.max(startY, endY) + tileMargin);

      for (var x = normalizedStartX; x <= normalizedEndX; x++) {
        for (var y = normalizedStartY; y <= normalizedEndY; y++) {
          if (!_canContinueWarmup(cycleId: cycleId, requestedTiles: requestedTiles)) {
            _finishWarmupCycle(cycleId);
            return;
          }
          if (_cacheStore.hasTile(z: z, x: x, y: y)) {
            continue;
          }

          requestedTiles++;
          await _downloadOnce(z: z, x: x, y: y);
        }
      }
    }

    _finishWarmupCycle(cycleId);
  }

  void cancelCurrentWarmup() {
    _warmupGeneration++;
  }

  Future<Uint8List?> ensureTileBytes({required int z, required int x, required int y}) async {
    await _cacheStore.initialize();

    final cachedBytes = await _cacheStore.getTileBytes(z: z, x: x, y: y);
    if (cachedBytes != null && cachedBytes.isNotEmpty) {
      return cachedBytes;
    }

    return _downloadOnce(z: z, x: x, y: y);
  }

  Future<Uint8List?> _downloadOnce({required int z, required int x, required int y}) {
    final tileKey = _tileKey(z: z, x: x, y: y);
    final inFlight = _inFlightDownloads[tileKey];
    if (inFlight != null) {
      return inFlight;
    }

    final downloadFuture = _downloadAndCache(z: z, x: x, y: y).whenComplete(() {
      _inFlightDownloads.remove(tileKey);
    });
    _inFlightDownloads[tileKey] = downloadFuture;
    return downloadFuture;
  }

  Future<Uint8List?> _downloadAndCache({required int z, required int x, required int y}) async {
    if (_isRateLimited()) {
      return null;
    }

    try {
      final response = await _tileDownloader(z: z, x: x, y: y);

      if (response.statusCode == 429) {
        _registerRateLimit(response.retryAfter);
        return null;
      }

      if (response.statusCode != 200 || response.bytes == null || response.bytes!.isEmpty) {
        return null;
      }

      await _cacheStore.putTile(z: z, x: x, y: y, bytes: response.bytes!);
      return response.bytes;
    } catch (_) {
      // Best-effort warmup: failures should not block map interaction.
    }

    return null;
  }

  Future<TileDownloadResponse> _downloadFromNetwork({
    required int z,
    required int x,
    required int y,
  }) async {
    final tileUrl = _tileUrlTemplate
        .replaceAll('{z}', '$z')
        .replaceAll('{x}', '$x')
        .replaceAll('{y}', '$y');

    final request = await _httpClient.getUrl(Uri.parse(tileUrl));
    final response = await request.close();
    final retryAfterHeader = response.headers.value(HttpHeaders.retryAfterHeader);

    if (response.statusCode != 200) {
      return TileDownloadResponse(
        statusCode: response.statusCode,
        retryAfter: _retryAfterDuration(retryAfterHeader),
      );
    }

    final bytes = await response.fold<List<int>>(<int>[], (acc, chunk) {
      acc.addAll(chunk);
      return acc;
    });

    print('Downloaded tile $z/$x/$y, size: ${bytes.length} bytes');

    return TileDownloadResponse(statusCode: response.statusCode, bytes: Uint8List.fromList(bytes));
  }

  int? _startWarmupCycle() {
    if (_isRateLimited() || _isInCooldown()) {
      return null;
    }

    _warmupGeneration++;
    return _warmupGeneration;
  }

  bool _canContinueWarmup({required int cycleId, required int requestedTiles}) {
    if (cycleId != _warmupGeneration) {
      return false;
    }

    if (_isRateLimited()) {
      return false;
    }

    return requestedTiles < _maxTilesPerWarmup;
  }

  bool _isInCooldown() {
    final lastWarmupAt = _lastWarmupAt;
    if (lastWarmupAt == null) {
      return false;
    }

    return _nowProvider().difference(lastWarmupAt) < _warmupCooldown;
  }

  void _finishWarmupCycle(int cycleId) {
    if (cycleId != _warmupGeneration) {
      return;
    }

    _lastWarmupAt = _nowProvider();
  }

  bool _isRateLimited() {
    final rateLimitedUntil = _rateLimitedUntil;
    if (rateLimitedUntil == null) {
      return false;
    }

    if (_nowProvider().isAfter(rateLimitedUntil)) {
      _rateLimitedUntil = null;
      return false;
    }

    return true;
  }

  void _registerRateLimit(Duration? retryAfter) {
    final backoff = retryAfter ?? const Duration(minutes: 1);
    final boundedBackoff = backoff < const Duration(seconds: 15)
        ? const Duration(seconds: 15)
        : backoff;
    _rateLimitedUntil = _nowProvider().add(boundedBackoff);
  }

  Duration? _retryAfterDuration(String? value) {
    if (value == null) {
      return null;
    }

    final seconds = int.tryParse(value);
    if (seconds != null) {
      return Duration(seconds: seconds);
    }

    return null;
  }

  String _tileKey({required int z, required int x, required int y}) => '$z/$x/$y';

  int _long2tile(double lon, int z) {
    final n = 1 << z;
    return ((lon + 180.0) / 360.0 * n).floor();
  }

  int _lat2tile(double lat, int z) {
    final n = 1 << z;
    final latRad = lat * math.pi / 180.0;
    final y = (1.0 - math.log(math.tan(latRad) + (1 / math.cos(latRad))) / math.pi) / 2.0;
    return (y * n).floor();
  }

  LatLngBounds _expandBounds(LatLngBounds bounds, int tileMargin) {
    final latitudeMargin = tileMargin * 0.01;
    final longitudeMargin = tileMargin * 0.01;

    return LatLngBounds.unsafe(
      north: math.min(90, bounds.north + latitudeMargin),
      south: math.max(-90, bounds.south - latitudeMargin),
      east: bounds.east + longitudeMargin,
      west: bounds.west - longitudeMargin,
    );
  }
}
