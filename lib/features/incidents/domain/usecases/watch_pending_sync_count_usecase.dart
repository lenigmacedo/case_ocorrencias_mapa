import '../repositories/incident_repository.dart';

class WatchPendingSyncCountUseCase {
  WatchPendingSyncCountUseCase(this._repository);

  final IncidentRepository _repository;

  Stream<int> call() => _repository.watchPendingSyncCount();
}
