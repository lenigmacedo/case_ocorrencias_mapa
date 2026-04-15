import '../repositories/map_tile_cache_repository.dart';

class CleanExpiredMapTileCacheUseCase {
  CleanExpiredMapTileCacheUseCase(this._repository);

  final MapTileCacheRepository _repository;

  Future<void> call(Duration ttl) {
    return _repository.cleanExpired(ttl);
  }
}
