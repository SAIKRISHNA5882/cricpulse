import 'dart:async';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';
import '../local/app_database.dart';
import 'cricket_repository.dart';

/// Offline-first repository backed by Drift SQLite when `USE_MOCK_BACKEND=true`.
/// Starts 100% clean with zero fake demo matches or tournaments.
class MockLocalBackend implements CricketRepository {
  MockLocalBackend(this._db);

  final AppDatabase _db;
  final _liveEvents = StreamController<BallEvent>.broadcast();

  Future<void> _ensureSeeded() async {
    // Clean start: zero fake demo data pre-loaded.
  }

  @override
  Future<CricPulseDataBundle> loadAll() async {
    await _ensureSeeded();
    final teamDocs = await _db.getCollection('teams');
    final teams = teamDocs.map((d) {
      final players = (d['players'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Player.fromJson)
          .toList();
      return Team.fromJson(d, players: players);
    }).toList();

    final tourDocs = await _db.getCollection('tournaments');
    final tournaments = tourDocs.map((d) {
      final ids = (d['team_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      final groups = (d['team_groups'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, v.toString()));
      return Tournament.fromJson(d, teamIds: ids, teamGroups: groups);
    }).toList();

    final matchDocs = await _db.getCollection('matches');
    final matches = matchDocs.map(CricketMatch.fromJson).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final innDocs = await _db.getCollection('innings');
    final innings = innDocs.map(InningsRecord.fromJson).toList()
      ..sort((a, b) => a.inningsNumber.compareTo(b.inningsNumber));

    final ballEvents = await _db.getAllBallEvents();

    return CricPulseDataBundle(
      teams: teams,
      tournaments: tournaments,
      matches: matches,
      innings: innings,
      ballEvents: ballEvents,
    );
  }

  @override
  Future<void> saveTeam(Team team) async {
    final map = team.toJson();
    map['players'] = team.players.map((p) => p.toJson()).toList();
    await _db.putDocument('teams', team.id, map);
  }

  @override
  Future<void> saveTournament(Tournament tournament) async {
    final map = tournament.toJson();
    map['team_ids'] = tournament.teamIds;
    map['team_groups'] = tournament.teamGroups;
    await _db.putDocument('tournaments', tournament.id, map);
  }

  @override
  Future<void> saveMatch(CricketMatch match) async {
    await _db.putDocument('matches', match.id, match.toJson());
  }

  @override
  Future<void> saveInnings(InningsRecord innings) async {
    await _db.putDocument('innings', innings.id, innings.toJson());
  }

  @override
  Future<void> saveBallEvent(BallEvent event) async {
    await _db.saveBallEventWithOutbox(event);
    _liveEvents.add(event);
  }

  @override
  Future<List<String>> pushBallEventsBatch(List<BallEvent> events) async {
    // Simulated instant cloud acknowledgement in mock mode.
    return events.map((e) => e.eventUuid).toList();
  }

  @override
  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainASignature,
    required String captainBSignature,
    required String umpireSignature,
  }) async {
    final docs = await _db.getCollection('matches');
    for (final d in docs) {
      if (d['id'] == matchId) {
        final match = CricketMatch.fromJson(d).copyWith(
          status: MatchStatus.completed,
          lockedAt: DateTime.now(),
          captainASignature: captainASignature,
          captainBSignature: captainBSignature,
          umpireSignature: umpireSignature,
        );
        await saveMatch(match);
        break;
      }
    }
  }

  @override
  Stream<BallEvent> watchLiveBallEvents(String matchId) {
    return _liveEvents.stream.where((e) => e.matchId == matchId);
  }
}
