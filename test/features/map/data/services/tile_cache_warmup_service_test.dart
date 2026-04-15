import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:ocorrencias_mapa/core/database/app_database.dart';
import 'package:ocorrencias_mapa/features/map/data/services/tile_cache_store.dart';
import 'package:ocorrencias_mapa/features/map/data/services/tile_cache_warmup_service.dart';

void main() {
  group('TileCacheWarmupService', () {
    test('respects max tiles per warmup cycle', () async {
      final tempDir = await Directory.systemTemp.createTemp('tile-warmup-limit');
      final database = AppDatabase(NativeDatabase.memory());
      final store = TileCacheStore(database: database, baseDirectory: tempDir);
      var requestCount = 0;

      final service = TileCacheWarmupService(
        cacheStore: store,
        tileUrlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        maxTilesPerWarmup: 5,
        warmupCooldown: Duration.zero,
        tileDownloader: ({required int z, required int x, required int y}) async {
          requestCount++;
          return TileDownloadResponse(statusCode: 200, bytes: Uint8List.fromList(<int>[1, 2, 3]));
        },
      );

      addTearDown(() async {
        await database.close();
        await tempDir.delete(recursive: true);
      });

      await service.warmupAroundCenter(
        center: const LatLng(0, 0),
        minZoom: 12,
        maxZoom: 12,
        tileMargin: 3,
      );

      expect(requestCount, 5);
    });

    test('skips warmup while cooldown is active', () async {
      final tempDir = await Directory.systemTemp.createTemp('tile-warmup-cooldown');
      final database = AppDatabase(NativeDatabase.memory());
      final store = TileCacheStore(database: database, baseDirectory: tempDir);
      var requestCount = 0;
      var now = DateTime(2026, 4, 15, 10, 0, 0);

      final service = TileCacheWarmupService(
        cacheStore: store,
        tileUrlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        maxTilesPerWarmup: 50,
        warmupCooldown: const Duration(seconds: 45),
        nowProvider: () => now,
        tileDownloader: ({required int z, required int x, required int y}) async {
          requestCount++;
          return TileDownloadResponse(statusCode: 200, bytes: Uint8List.fromList(<int>[1, 2, 3]));
        },
      );

      addTearDown(() async {
        await database.close();
        await tempDir.delete(recursive: true);
      });

      await service.warmupAroundCenter(
        center: const LatLng(0, 0),
        minZoom: 12,
        maxZoom: 12,
        tileMargin: 1,
      );

      final afterFirstWarmup = requestCount;

      await service.warmupAroundCenter(
        center: const LatLng(30, 30),
        minZoom: 12,
        maxZoom: 12,
        tileMargin: 1,
      );

      expect(requestCount, afterFirstWarmup);

      now = now.add(const Duration(seconds: 46));

      await service.warmupAroundCenter(
        center: const LatLng(30, 30),
        minZoom: 12,
        maxZoom: 12,
        tileMargin: 1,
      );

      expect(requestCount, greaterThan(afterFirstWarmup));
    });

    test('cancels an in-progress warmup cycle', () async {
      final tempDir = await Directory.systemTemp.createTemp('tile-warmup-cancel');
      final database = AppDatabase(NativeDatabase.memory());
      final store = TileCacheStore(database: database, baseDirectory: tempDir);
      var requestCount = 0;
      final firstRequestStarted = Completer<void>();
      final releaseDownloader = Completer<void>();

      final service = TileCacheWarmupService(
        cacheStore: store,
        tileUrlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        maxTilesPerWarmup: 50,
        warmupCooldown: Duration.zero,
        tileDownloader: ({required int z, required int x, required int y}) async {
          requestCount++;
          if (!firstRequestStarted.isCompleted) {
            firstRequestStarted.complete();
          }
          await releaseDownloader.future;
          return TileDownloadResponse(statusCode: 200, bytes: Uint8List.fromList(<int>[1, 2, 3]));
        },
      );

      addTearDown(() async {
        await database.close();
        await tempDir.delete(recursive: true);
      });

      final warmupFuture = service.warmupAroundCenter(
        center: const LatLng(0, 0),
        minZoom: 12,
        maxZoom: 12,
        tileMargin: 2,
      );

      await firstRequestStarted.future;
      service.cancelCurrentWarmup();
      releaseDownloader.complete();
      await warmupFuture;

      expect(requestCount, 1);
    });
  });
}
