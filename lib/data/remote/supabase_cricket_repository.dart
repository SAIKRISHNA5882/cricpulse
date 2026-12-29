import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';
import '../local/app_database.dart';
import '../repositories/cricket_repository.dart';

/// Production Supabase repository (PostgreSQL + Realtime + RPC idempotent sync)
/// paired with Drift local cache for full offline scoring.
class SupabaseCricketRepository implements CricketRepository {
  SupabaseCricketRepository(this._client, this._db);

  final SupabaseClient _client;
  final AppDatabase _db;

  @override
  Future<CricPulseDataBundle> loadAll() async {
    final teamsRows = await _client.from('teams').select('*, players(*)');
    final teams = (teamsRows as List<dynamic>).map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final players = (map['players'] as List<dynamic>? ?? [])
          .map((p) => Player.fromJson(Map<String, dynamic>.from(p as Map)))
          .toList();
      return Team.fromJson(map, players: players);
    }).toList();

    final tourRows = await _client.from('tournaments').select('*, tournament_teams(*)');
    final tournaments = (tourRows as List<dynamic>).map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final tt = (map['tournament_teams'] as List<dynamic>? ?? []);
      final teamIds = <String>[];
      final teamGroups = <String, String>{};
      for (final entry in tt) {
        final em = Map<String, dynamic>.from(entry as Map);
        final id = em['team_id'] as String;
        teamIds.add(id);
        teamGroups[id] = em['group_name'] as String? ?? 'A';
      }
      return Tournament.fromJson(map, teamIds: teamIds, teamGroups: teamGroups);
    }).toList();

    final matchRows = await _client.from('matches').select().order('scheduled_at');
    final matches = (matchRows as List<dynamic>)
        .map((r) => CricketMatch.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();

    final innRows = await _client.from('innings').select().order('innings_number');
    final innings = (innRows as List<dynamic>)
        .map((r) => InningsRecord.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();

    final ballRows = await _client.from('ball_events').select().order('sequence_no');
    final remoteBalls = (ballRows as List<dynamic>)
        .map((r) => BallEvent.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();

    // Merge local unsynced events so offline deliveries are never lost
    final localBalls = await _db.getAllBallEvents();
    final merged = <String, BallEvent>{
      for (final b in remoteBalls) b.eventUuid: b,
    };
    for (final lb in localBalls) {
      if (lb.syncStatus != SyncStatus.synced || !merged.containsKey(lb.eventUuid)) {
        merged[lb.eventUuid] = lb;
      }
    }

    final sortedBalls = merged.values.toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));

    return CricPulseDataBundle(
      teams: teams,
      tournaments: tournaments,
      matches: matches,
      innings: innings,
      ballEvents: sortedBalls,
    );
  }

  @override
  Future<void> saveTeam(Team team) async {
    await _db.putDocument('teams', team.id, {
      ...team.toJson(),
      'players': team.players.map((p) => p.toJson()).toList(),
    });
    await _client.from('teams').upsert(team.toJson());
    for (final p in team.players) {
      await _client.from('players').upsert(p.toJson());
    }
  }

  @override
  Future<void> saveTournament(Tournament tournament) async {
    await _db.putDocument('tournaments', tournament.id, tournament.toJson());
    await _client.from('tournaments').upsert(tournament.toJson());
    for (final tid in tournament.teamIds) {
      await _client.from('tournament_teams').upsert({
        'tournament_id': tournament.id,
        'team_id': tid,
        'group_name': tournament.teamGroups[tid] ?? 'A',
      });
    }
  }

  @override
  Future<void> saveMatch(CricketMatch match) async {
    await _db.putDocument('matches', match.id, match.toJson());
    await _client.from('matches').upsert(match.toJson());
  }

  @override
  Future<void> saveInnings(InningsRecord innings) async {
    await _db.putDocument('innings', innings.id, innings.toJson());
    await _client.from('innings').upsert(innings.toJson());
  }

  @override
  Future<void> saveBallEvent(BallEvent event) async {
    // Always persist locally first for zero-latency offline scoring
    await _db.saveBallEventWithOutbox(event);
  }

  @override
  Future<List<String>> pushBallEventsBatch(List<BallEvent> events) async {
    if (events.isEmpty) return const [];
    final payload = events.map((e) => e.toJson()).toList();
    final response = await _client.rpc(
      'sync_ball_events_batch',
      params: {'p_events': payload},
    );
    if (response is Map && response['synced'] is List) {
      return (response['synced'] as List).map((e) => e.toString()).toList();
    }
    return events.map((e) => e.eventUuid).toList();
  }

  @override
  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainASignature,
    required String captainBSignature,
    required String umpireSignature,
  }) async {
    await _client.rpc('lock_match_signoff', params: {
      'p_match_id': matchId,
      'p_captain_a': captainASignature,
      'p_captain_b': captainBSignature,
      'p_umpire': umpireSignature,
    });
  }

  @override
  Stream<BallEvent> watchLiveBallEvents(String matchId) {
    return _client
        .from('ball_events')
        .stream(primaryKey: ['event_uuid'])
        .eq('match_id', matchId)
        .order('sequence_no')
        .expand((rows) => rows.map(
              (r) => BallEvent.fromJson(Map<String, dynamic>.from(r)),
            ));
  }
}
