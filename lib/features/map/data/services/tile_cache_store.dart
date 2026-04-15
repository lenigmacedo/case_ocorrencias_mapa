import 'dart:io';
import 'dart:typed_data';

import '../../../../core/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class TileCacheStore {
  TileCacheStore({AppDatabase? database, Directory? baseDirectory})
    : _database = database ?? AppDatabase(),
      _baseDirectory = baseDirectory;

  final AppDatabase _database;
  final Directory? _baseDirectory;
  Directory? _cacheDir;

  Future<void> initialize() async {
    if (_cacheDir != null) {
      return;
    }

    final baseDir = _baseDirectory ?? await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(baseDir.path, 'map_tile_cache'));
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }
    _cacheDir = cacheDir;
  }

  void assertInitialized() {
    if (_cacheDir == null) {
      throw StateError('TileCacheStore not initialized. Call initialize() first.');
    }
  }

  File fileFor({required int z, required int x, required int y}) {
    assertInitialized();
    return File(p.join(_cacheDir!.path, '$z', '$x', '$y.png'));
  }

  bool hasTile({required int z, required int x, required int y}) {
    final file = fileFor(z: z, x: x, y: y);
    return file.existsSync();
  }

  Future<Uint8List?> getTileBytes({required int z, required int x, required int y}) async {
    final file = fileFor(z: z, x: x, y: y);
    if (file.existsSync()) {
      return file.readAsBytes();
    }

    final bytes = await _database.getMapTileBytes(z: z, x: x, y: y);
    if (bytes == null || bytes.isEmpty) {
      return null;
    }

    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }
    await file.writeAsBytes(bytes, flush: true);
    return bytes;
  }

  Future<void> putTile({
    required int z,
    required int x,
    required int y,
    required List<int> bytes,
    DateTime? cachedAt,
  }) async {
    final cachedBytes = Uint8List.fromList(bytes);
    await _database.upsertMapTile(z: z, x: x, y: y, bytes: cachedBytes, cachedAt: cachedAt);

    final file = fileFor(z: z, x: x, y: y);
    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }
    await file.writeAsBytes(cachedBytes, flush: true);
  }

  Future<void> cleanExpired(Duration ttl) async {
    assertInitialized();
    final now = DateTime.now();
    final cutoff = now.subtract(ttl);
    final expiredTiles = await _database.getExpiredMapTiles(cutoff);

    for (final tile in expiredTiles) {
      try {
        final file = fileFor(z: tile.z, x: tile.x, y: tile.y);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (_) {
        // Ignore transient file system errors while cleaning old cache files.
      }
    }

    await _database.deleteExpiredMapTiles(cutoff);
  }
}
