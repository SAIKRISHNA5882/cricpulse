import 'dart:convert';
import 'package:drift/drift.dart';
import '../../domain/models/ball_event.dart';
import 'connection/connection.dart';

part 'app_database.g.dart';

/// Immutable ball event store backed by SQLite (mobile) or IndexedDB (web).
class LocalBallEvents extends Table {
  TextColumn get eventUuid => text()();
  TextColumn get inningsId => text()();
  TextColumn get matchId => text()();
  IntColumn get sequenceNo => integer()();
  BoolColumn get isSuperseded => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get clientCreatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {eventUuid};
}

/// Outbox sync queue supporting idempotent retries and offline resilience.
class OutboxEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()(); // ball_event | match | innings | tournament
  TextColumn get entityId => text()(); // idempotency key (event_uuid for balls)
  TextColumn get payloadJson => text()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Key-value JSON store for offline caching of matches, innings, teams, tournaments.
class LocalDocuments extends Table {
  TextColumn get collection => text()();
  TextColumn get docId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {collection, docId};
}

@DriftDatabase(tables: [LocalBallEvents, OutboxEntries, LocalDocuments])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openAppConnection());

  @override
  int get schemaVersion => 1;

  /// Persists a [BallEvent] and queues an idempotent outbox record atomically.
  Future<void> saveBallEventWithOutbox(BallEvent event) async {
    final payload = jsonEncode(event.toJson());
    final now = DateTime.now();

    await transaction(() async {
      await into(localBallEvents).insertOnConflictUpdate(
        LocalBallEventsCompanion.insert(
          eventUuid: event.eventUuid,
          inningsId: event.inningsId,
          matchId: event.matchId,
          sequenceNo: event.sequenceNo,
          isSuperseded: Value(event.isSuperseded),
          syncStatus: Value(event.syncStatus.name),
          payloadJson: payload,
          clientCreatedAt: event.clientCreatedAt,
        ),
      );

      // Deduplicate pending outbox entry for same idempotency key
      await (delete(outboxEntries)
            ..where((t) =>
                t.entityType.equals('ball_event') &
                t.entityId.equals(event.eventUuid)))
          .go();

      await into(outboxEntries).insert(
        OutboxEntriesCompanion.insert(
          entityType: 'ball_event',
          entityId: event.eventUuid,
          payloadJson: payload,
          syncStatus: Value(SyncStatus.pending.name),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
  }

  Future<List<BallEvent>> getBallEventsForMatch(String matchId) async {
    final rows = await (select(localBallEvents)
          ..where((t) => t.matchId.equals(matchId))
          ..orderBy([(t) => OrderingTerm.asc(t.sequenceNo)]))
        .get();
    return rows
        .map((r) => BallEvent.fromJson(jsonDecode(r.payloadJson) as Map<String, dynamic>))
        .toList();
  }

  Future<List<BallEvent>> getAllBallEvents() async {
    final rows = await (select(localBallEvents)
          ..orderBy([(t) => OrderingTerm.asc(t.sequenceNo)]))
        .get();
    return rows
        .map((r) => BallEvent.fromJson(jsonDecode(r.payloadJson) as Map<String, dynamic>))
        .toList();
  }

  Future<List<OutboxEntry>> getPendingOutbox({int limit = 100}) {
    return (select(outboxEntries)
          ..where((t) =>
              t.syncStatus.equals('pending') | t.syncStatus.equals('failed'))
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(limit))
        .get();
  }

  Stream<int> watchPendingOutboxCount() {
    final query = select(outboxEntries)
      ..where((t) =>
          t.syncStatus.equals('pending') | t.syncStatus.equals('failed'));
    return query.watch().map((rows) => rows.length);
  }

  Future<void> markOutboxSynced(List<String> eventUuids) async {
    if (eventUuids.isEmpty) return;
    final now = DateTime.now();
    await transaction(() async {
      await (update(outboxEntries)..where((t) => t.entityId.isIn(eventUuids))).write(
        OutboxEntriesCompanion(
          syncStatus: const Value('synced'),
          lastError: const Value(null),
          updatedAt: Value(now),
        ),
      );
      await (update(localBallEvents)..where((t) => t.eventUuid.isIn(eventUuids))).write(
        const LocalBallEventsCompanion(syncStatus: Value('synced')),
      );
    });
  }

  Future<void> markOutboxFailed(String entityId, String error) async {
    final existing = await (select(outboxEntries)
          ..where((t) => t.entityId.equals(entityId)))
        .getSingleOrNull();
    final nextRetry = (existing?.retryCount ?? 0) + 1;
    await (update(outboxEntries)..where((t) => t.entityId.equals(entityId))).write(
      OutboxEntriesCompanion(
        syncStatus: const Value('failed'),
        retryCount: Value(nextRetry),
        lastError: Value(error),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> putDocument(String collection, String docId, Map<String, dynamic> data) {
    return into(localDocuments).insertOnConflictUpdate(
      LocalDocumentsCompanion.insert(
        collection: collection,
        docId: docId,
        payloadJson: jsonEncode(data),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> getCollection(String collection) async {
    final rows = await (select(localDocuments)
          ..where((t) => t.collection.equals(collection)))
        .get();
    return rows
        .map((r) => jsonDecode(r.payloadJson) as Map<String, dynamic>)
        .toList();
  }
}
