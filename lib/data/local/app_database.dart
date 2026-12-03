import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

class EntityCache extends Table {
  TextColumn get id => text()();
  TextColumn get tenantId => text()();
  TextColumn get entityType => text()();
  TextColumn get payload => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id, tenantId, entityType};
}

class OfflineMutations extends Table {
  TextColumn get id => text()();
  TextColumn get tenantId => text()();
  TextColumn get userId => text()();
  TextColumn get operationType => text()(); // CREATE, UPDATE, DELETE
  TextColumn get entityType => text()();
  TextColumn get entityId => text().nullable()();
  TextColumn get endpoint => text()();
  TextColumn get httpMethod => text()();
  TextColumn get payload => text()();
  TextColumn get idempotencyKey => text()();
  IntColumn get baseRevision => integer().withDefault(const Constant(1))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('PENDING'))(); // PENDING, SYNCING, FAILED
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [EntityCache, OfflineMutations])
class AppDatabase extends _$AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  factory AppDatabase() => _instance;
  AppDatabase._internal() : super(_openConnection());

  @override
  int get schemaVersion => 1;


  Future<void> saveCache({
    required String id,
    required String tenantId,
    required String entityType,
    required String payload,
  }) async {
    await into(entityCache).insertOnConflictUpdate(
      EntityCacheCompanion.insert(
        id: id,
        tenantId: tenantId,
        entityType: entityType,
        payload: payload,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<EntityCacheData?> getCache(String id, String tenantId, String entityType) {
    return (select(entityCache)..where((t) =>
        t.id.equals(id) & t.tenantId.equals(tenantId) & t.entityType.equals(entityType)))
        .getSingleOrNull();
  }

  Future<List<OfflineMutationsData>> getPendingMutations() async {
    return (select(offlineMutations)..where((t) => t.status.equals('PENDING') | t.status.equals('FAILED'))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  Future<void> enqueueMutation({
    required String id,
    required String tenantId,
    required String userId,
    required String operationType,
    required String entityType,
    String? entityId,
    required String endpoint,
    required String httpMethod,
    required String payload,
    required String idempotencyKey,
    required int baseRevision,
  }) async {
    await into(offlineMutations).insert(
      OfflineMutationsCompanion.insert(
        id: id,
        tenantId: tenantId,
        userId: userId,
        operationType: operationType,
        entityType: entityType,
        entityId: Value(entityId),
        endpoint: endpoint,
        httpMethod: httpMethod,
        payload: payload,
        idempotencyKey: idempotencyKey,
        baseRevision: Value(baseRevision),
        status: const Value('PENDING'),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> updateMutationStatus(String id, String status, {int? incrementRetry}) async {
    await (update(offlineMutations)..where((t) => t.id.equals(id))).write(
      OfflineMutationsCompanion(
        status: Value(status),
        retryCount: incrementRetry != null ? Value(incrementRetry) : const Value.absent(),
      ),
    );
  }

  Future<void> removeMutation(String id) async {
    await (delete(offlineMutations)..where((t) => t.id.equals(id))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'hatef_offline.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
