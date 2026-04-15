import 'dart:typed_data';

import '../repositories/map_tile_cache_repository.dart';

class GetMapTileBytesUseCase {
  GetMapTileBytesUseCase(this._repository);

  final MapTileCacheRepository _repository;

  Future<Uint8List?> call({required int z, required int x, required int y}) {
    return _repository.getTileBytes(z: z, x: x, y: y);
  }
}
