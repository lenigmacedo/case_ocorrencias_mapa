import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ocorrencias_mapa/core/database/app_database.dart';
import 'package:ocorrencias_mapa/features/map/data/services/tile_cache_store.dart';

void main() {
  group('TileCacheStore', () {
    test('stores tile bytes in Drift and restores the cache file', () async {
      final tempDir = await Directory.systemTemp.createTemp('tile-cache-store');
      final database = AppDatabase(NativeDatabase.memory());
      final store = TileCacheStore(database: database, baseDirectory: tempDir);

      addTearDown(() async {
        await database.close();
        await tempDir.delete(recursive: true);
      });

      await store.initialize();
      final bytes = Uint8List.fromList([1, 2, 3, 4]);

      await store.putTile(z: 12, x: 2048, y: 1365, bytes: bytes);

      expect(store.hasTile(z: 12, x: 2048, y: 1365), isTrue);
      expect(await store.getTileBytes(z: 12, x: 2048, y: 1365), bytes);
      expect(store.fileFor(z: 12, x: 2048, y: 1365).existsSync(), isTrue);
    });

    test('removes tiles older than ttl from Drift and disk', () async {
      final tempDir = await Directory.systemTemp.createTemp('tile-cache-ttl');
      final database = AppDatabase(NativeDatabase.memory());
      final store = TileCacheStore(database: database, baseDirectory: tempDir);

      addTearDown(() async {
        await database.close();
        await tempDir.delete(recursive: true);
      });

      await store.initialize();
      final expiredBytes = Uint8List.fromList([9, 9, 9]);
      final freshBytes = Uint8List.fromList([5, 5, 5]);

      await store.putTile(
        z: 10,
        x: 100,
        y: 200,
        bytes: expiredBytes,
        cachedAt: DateTime.now().subtract(const Duration(days: 8)),
      );
      await store.putTile(z: 10, x: 101, y: 201, bytes: freshBytes);

      await store.cleanExpired(const Duration(days: 7));

      expect(await database.getMapTile(z: 10, x: 100, y: 200), isNull);
      expect(database.getMapTile(z: 10, x: 101, y: 201), isNotNull);
      expect(store.fileFor(z: 10, x: 100, y: 200).existsSync(), isFalse);
      expect(store.fileFor(z: 10, x: 101, y: 201).existsSync(), isTrue);
    });
  });
}
