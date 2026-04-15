import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ocorrencias_mapa/features/map/domain/entities/map_tile_cache_entry.dart';

void main() {
  test('detects expired cache entries', () {
    final entry = MapTileCacheEntry(
      z: 10,
      x: 100,
      y: 200,
      bytes: Uint8List.fromList([1, 2, 3]),
      cachedAt: DateTime.now().subtract(const Duration(days: 8)),
    );

    expect(entry.isExpired(const Duration(days: 7)), isTrue);
    expect(entry.isExpired(const Duration(days: 9)), isFalse);
  });
}
