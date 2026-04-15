import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

enum IncidentSyncStatus { pending, syncing, synced, failed }

class IncidentRows extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 3, max: 120)();
  TextColumn get description => text().nullable()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get syncStatus => textEnum<IncidentSyncStatus>()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get incidentId => text().references(IncidentRows, #id)();
  DateTimeColumn get queuedAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

class MapTileRows extends Table {
  IntColumn get z => integer()();
  IntColumn get x => integer()();
  IntColumn get y => integer()();
  BlobColumn get bytes => blob()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {z, x, y};
}

@DriftDatabase(tables: [IncidentRows, SyncQueue, MapTileRows])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(mapTileRows);
      }
    },
  );

  Stream<List<IncidentRow>> watchIncidents() {
    return (select(incidentRows)..orderBy([(table) => OrderingTerm.desc(table.updatedAt)])).watch();
  }

  Stream<int> watchPendingCount() {
    return (select(incidentRows)
          ..where((table) => table.syncStatus.equalsValue(IncidentSyncStatus.pending)))
        .watch()
        .map((rows) => rows.length);
  }

  Future<void> upsertIncident({
    required String id,
    required String title,
    required String? description,
    required double latitude,
    required double longitude,
    required IncidentSyncStatus syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) async {
    final now = DateTime.now();
    await into(incidentRows).insertOnConflictUpdate(
      IncidentRowsCompanion.insert(
        id: id,
        title: title,
        description: Value(description),
        latitude: latitude,
        longitude: longitude,
        syncStatus: syncStatus,
        createdAt: createdAt ?? now,
        updatedAt: updatedAt ?? now,
      ),
    );
  }

  Future<int> incidentsCount() async {
    final countExpression = incidentRows.id.count();
    final query = selectOnly(incidentRows)..addColumns([countExpression]);
    final result = await query.getSingle();
    return result.read(countExpression) ?? 0;
  }

  Future<void> enqueueIncident(String incidentId) async {
    await into(syncQueue).insert(
      SyncQueueCompanion.insert(incidentId: incidentId, queuedAt: DateTime.now()),
      mode: InsertMode.insertOrReplace,
    );
  }

  Stream<List<IncidentRow>> watchPendingIncidents() {
    return (select(
      incidentRows,
    )..where((table) => table.syncStatus.equalsValue(IncidentSyncStatus.pending))).watch();
  }

  Future<List<IncidentRow>> getPendingIncidents() {
    return (select(
      incidentRows,
    )..where((table) => table.syncStatus.equalsValue(IncidentSyncStatus.pending))).get();
  }

  Future<void> markIncidentSynced(String incidentId) async {
    await (update(incidentRows)..where((table) => table.id.equals(incidentId))).write(
      IncidentRowsCompanion(
        syncStatus: const Value(IncidentSyncStatus.synced),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await (delete(syncQueue)..where((table) => table.incidentId.equals(incidentId))).go();
  }

  Future<void> upsertMapTile({
    required int z,
    required int x,
    required int y,
    required Uint8List bytes,
    DateTime? cachedAt,
  }) async {
    await into(mapTileRows).insertOnConflictUpdate(
      MapTileRowsCompanion.insert(
        z: z,
        x: x,
        y: y,
        bytes: bytes,
        cachedAt: cachedAt ?? DateTime.now(),
      ),
    );
  }

  Future<MapTileRow?> getMapTile({required int z, required int x, required int y}) {
    return (select(mapTileRows)
          ..where((table) => table.z.equals(z) & table.x.equals(x) & table.y.equals(y)))
        .getSingleOrNull();
  }

  Future<Uint8List?> getMapTileBytes({required int z, required int x, required int y}) async {
    final row = await getMapTile(z: z, x: x, y: y);
    return row?.bytes;
  }

  Future<List<MapTileRow>> getExpiredMapTiles(DateTime cutoff) {
    return (select(mapTileRows)..where((table) => table.cachedAt.isSmallerThanValue(cutoff))).get();
  }

  Future<void> deleteExpiredMapTiles(DateTime cutoff) async {
    await (delete(mapTileRows)..where((table) => table.cachedAt.isSmallerThanValue(cutoff))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'ocorrencias_mapa.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
