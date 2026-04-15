import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'tile_cache_store.dart';
import 'tile_cache_warmup_service.dart';

class CachedOsmTileProvider extends TileProvider {
  CachedOsmTileProvider({
    required TileCacheStore cacheStore,
    required TileCacheWarmupService warmupService,
    Duration missingTileRetryInterval = const Duration(seconds: 8),
    DateTime Function()? nowProvider,
  }) : _cacheStore = cacheStore,
       _warmupService = warmupService,
       _missingTileRetryInterval = missingTileRetryInterval,
       _nowProvider = nowProvider ?? DateTime.now;

  final TileCacheStore _cacheStore;
  final TileCacheWarmupService _warmupService;
  final Duration _missingTileRetryInterval;
  final DateTime Function() _nowProvider;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer _) {
    final z = coordinates.z.round();
    final x = coordinates.x;
    final y = coordinates.y;
    final cachedFile = _cacheStore.fileFor(z: z, x: x, y: y);
    final retryWindowMs = _missingTileRetryInterval.inMilliseconds > 0
        ? _missingTileRetryInterval.inMilliseconds
        : 1;
    final retryBucket = cachedFile.existsSync()
        ? 0
        : _nowProvider().millisecondsSinceEpoch ~/ retryWindowMs;

    return _CachedTileImageProvider(
      cacheStore: _cacheStore,
      warmupService: _warmupService,
      z: z,
      x: x,
      y: y,
      retryBucket: retryBucket,
    );
  }
}

class _CachedTileImageProvider extends ImageProvider<_CachedTileImageProvider> {
  const _CachedTileImageProvider({
    required TileCacheStore cacheStore,
    required TileCacheWarmupService warmupService,
    required int z,
    required int x,
    required int y,
    required int retryBucket,
  }) : _cacheStore = cacheStore,
       _warmupService = warmupService,
       _z = z,
       _x = x,
       _y = y,
       _retryBucket = retryBucket;

  final TileCacheStore _cacheStore;
  final TileCacheWarmupService _warmupService;
  final int _z;
  final int _x;
  final int _y;
  final int _retryBucket;

  @override
  Future<_CachedTileImageProvider> obtainKey(ImageConfiguration configuration) {
    return Future.value(this);
  }

  @override
  ImageStreamCompleter loadImage(_CachedTileImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(decode),
      scale: 1.0,
      informationCollector: () sync* {
        yield ErrorDescription('Tile cache image failed for $_z/$_x/$_y');
      },
    );
  }

  Future<ui.Codec> _loadAsync(ImageDecoderCallback decode) async {
    final cachedFile = _cacheStore.fileFor(z: _z, x: _x, y: _y);
    if (cachedFile.existsSync()) {
      final bytes = await cachedFile.readAsBytes();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return decode(buffer);
    }

    final bytes = await _warmupService.ensureTileBytes(z: _z, x: _x, y: _y);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Unable to load tile $_z/$_x/$_y');
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) {
    return other is _CachedTileImageProvider &&
        other._z == _z &&
        other._x == _x &&
        other._y == _y &&
        other._retryBucket == _retryBucket;
  }

  @override
  int get hashCode => Object.hash(_z, _x, _y, _retryBucket);
}
