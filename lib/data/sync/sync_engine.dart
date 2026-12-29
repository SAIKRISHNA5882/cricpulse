import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../domain/models/ball_event.dart';
import '../local/app_database.dart';
import '../repositories/cricket_repository.dart';

class SyncResult {
  const SyncResult({
    required this.syncedCount,
    required this.failedCount,
    this.error,
  });

  final int syncedCount;
  final int failedCount;
  final String? error;
}

/// Outbox sync worker that monitors connectivity and flushes pending
/// `BallEvent`s idempotently via `event_uuid` when online.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.repository,
  });

  final AppDatabase db;
  final CricketRepository repository;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  bool _isSyncing = false;

  void startListening() {
    _connSub?.cancel();
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) {
        unawaited(flushOutbox());
      }
    });
  }

  void dispose() {
    _connSub?.cancel();
  }

  Future<SyncResult> flushOutbox() async {
    if (_isSyncing) {
      return const SyncResult(syncedCount: 0, failedCount: 0);
    }
    _isSyncing = true;
    try {
      final entries = await db.getPendingOutbox(limit: 200);
      if (entries.isEmpty) {
        return const SyncResult(syncedCount: 0, failedCount: 0);
      }

      final events = <BallEvent>[];
      for (final entry in entries) {
        if (entry.entityType != 'ball_event') continue;
        try {
          final json = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
          events.add(BallEvent.fromJson(json));
        } catch (err) {
          await db.markOutboxFailed(entry.entityId, err.toString());
        }
      }

      if (events.isEmpty) {
        return const SyncResult(syncedCount: 0, failedCount: 0);
      }

      final syncedIds = await repository.pushBallEventsBatch(events);
      await db.markOutboxSynced(syncedIds);
      return SyncResult(
        syncedCount: syncedIds.length,
        failedCount: events.length - syncedIds.length,
      );
    } catch (e) {
      return SyncResult(syncedCount: 0, failedCount: 1, error: e.toString());
    } finally {
      _isSyncing = false;
    }
  }
}
