abstract class Failure {
  const Failure(this.message);

  final String message;
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

class SyncFailure extends Failure {
  const SyncFailure(super.message);
}
