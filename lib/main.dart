import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/di/injection.dart';
import 'features/sync/application/incident_sync_orchestrator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  await getIt<IncidentSyncOrchestrator>().start();
  runApp(const OccurrencesApp());
}
