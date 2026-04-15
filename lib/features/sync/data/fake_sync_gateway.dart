import 'dart:async';

import '../../incidents/domain/entities/incident.dart';
import '../domain/sync_gateway.dart';

class FakeSyncGateway implements SyncGateway {
  @override
  Future<void> pushIncident(Incident incident) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }
}
