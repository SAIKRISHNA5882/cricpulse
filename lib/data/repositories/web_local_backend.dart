import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';
import '../seed/seed_data.dart';
import 'cricket_repository.dart';

/// Zero-dependency Web offline repository backed by browser `localStorage`
/// via `SharedPreferences`. Avoids legacy `sql.js` / external WASM requirements
/// so Flutter Web works offline immediately with zero console errors.
class WebLocalBackend implements CricketRepository {
  static const _keyTeams = 'cricpulse_v1_teams';
  static const _keyTournaments = 'cricpulse_v1_tournaments';
  static const _keyMatches = 'cricpulse_v1_matches';
  static const _keyInnings = 'cricpulse_v1_innings';
  static const _keyBalls = 'cricpulse_v1_balls';
  static const _keyPendingOutbox = 'cricpulse_v1_pending_outbox';

  final _liveEvents = StreamController<BallEvent>.broadcast();
  final _pendingCountCtrl = StreamController<int>.broadcast();
  bool _initialized = false;

  Stream<int> watchPendingCount() => _pendingCountCtrl.stream;

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<void> _emitPendingCount(SharedPreferences prefs) async {
    final pending = prefs.getStringList(_keyPendingOutbox) ?? const [];
    if (!_pendingCountCtrl.isClosed) {
      _pendingCountCtrl.add(pending.length);
    }
  }

  Future<void> _ensureSeeded(SharedPreferences prefs) async {
    if (_initialized) return;
    _initialized = true;
    if (prefs.containsKey(_keyMatches)) {
      await _emitPendingCount(prefs);
      return;
    }

    final seed = SeedData.createInitialBundle();
    await _saveList(
      prefs,
      _keyTeams,
      seed.teams.map((t) => {
            ...t.toJson(),
            'players': t.players.map((p) => p.toJson()).toList(),
          }).toList(),
    );
    await _saveList(
      prefs,
      _keyTournaments,
      seed.tournaments.map((tr) => {
            ...tr.toJson(),
            'team_ids': tr.teamIds,
            'team_groups': tr.teamGroups,
          }).toList(),
    );
    await _saveList(
        prefs, _keyMatches, seed.matches.map((m) => m.toJson()).toList());
    await _saveList(
        prefs, _keyInnings, seed.innings.map((i) => i.toJson()).toList());
    await _saveList(prefs, _keyBalls,
        seed.ballEvents.map((e) => e.copyWith(syncStatus: SyncStatus.synced).toJson()).toList());
    await prefs.setStringList(_keyPendingOutbox, const []);
    await _emitPendingCount(prefs);
  }

  List<Map<String, dynamic>> _readList(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  Future<void> _saveList(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> list,
  ) =>
      prefs.setString(key, jsonEncode(list));

  @override
  Future<CricPulseDataBundle> loadAll() async {
    final prefs = await _prefs();
    await _ensureSeeded(prefs);

    final teams = _readList(prefs, _keyTeams).map((d) {
      final players = (d['players'] as List<dynamic>? ?? [])
          .whereType<Map<dynamic, dynamic>>()
          .map((p) => Player.fromJson(Map<String, dynamic>.from(p)))
          .toList();
      return Team.fromJson(d, players: players);
    }).toList();

    final tournaments = _readList(prefs, _keyTournaments).map((d) {
      final ids = (d['team_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      final groups = (d['team_groups'] as Map<dynamic, dynamic>? ?? {})
          .map((k, v) => MapEntry(k.toString(), v.toString()));
      return Tournament.fromJson(d, teamIds: ids, teamGroups: groups);
    }).toList();

    final matches = _readList(prefs, _keyMatches)
        .map(CricketMatch.fromJson)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final innings = _readList(prefs, _keyInnings)
        .map(InningsRecord.fromJson)
        .toList()
      ..sort((a, b) => a.inningsNumber.compareTo(b.inningsNumber));

    final ballEvents = _readList(prefs, _keyBalls)
        .map(BallEvent.fromJson)
        .toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));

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
    final prefs = await _prefs();
    final list = _readList(prefs, _keyTeams);
    final payload = {
      ...team.toJson(),
      'players': team.players.map((p) => p.toJson()).toList(),
    };
    final idx = list.indexWhere((m) => m['id'] == team.id);
    if (idx >= 0) {
      list[idx] = payload;
    } else {
      list.add(payload);
    }
    await _saveList(prefs, _keyTeams, list);
  }

  @override
  Future<void> saveTournament(Tournament tournament) async {
    final prefs = await _prefs();
    final list = _readList(prefs, _keyTournaments);
    final payload = {
      ...tournament.toJson(),
      'team_ids': tournament.teamIds,
      'team_groups': tournament.teamGroups,
    };
    final idx = list.indexWhere((m) => m['id'] == tournament.id);
    if (idx >= 0) {
      list[idx] = payload;
    } else {
      list.add(payload);
    }
    await _saveList(prefs, _keyTournaments, list);
  }

  @override
  Future<void> saveMatch(CricketMatch match) async {
    final prefs = await _prefs();
    final list = _readList(prefs, _keyMatches);
    final payload = match.toJson();
    final idx = list.indexWhere((m) => m['id'] == match.id);
    if (idx >= 0) {
      list[idx] = payload;
    } else {
      list.add(payload);
    }
    await _saveList(prefs, _keyMatches, list);
  }

  @override
  Future<void> saveInnings(InningsRecord innings) async {
    final prefs = await _prefs();
    final list = _readList(prefs, _keyInnings);
    final payload = innings.toJson();
    final idx = list.indexWhere((m) => m['id'] == innings.id);
    if (idx >= 0) {
      list[idx] = payload;
    } else {
      list.add(payload);
    }
    await _saveList(prefs, _keyInnings, list);
  }

  @override
  Future<void> saveBallEvent(BallEvent event) async {
    final prefs = await _prefs();
    final list = _readList(prefs, _keyBalls);
    final payload = event.toJson();
    final idx = list.indexWhere((e) => e['event_uuid'] == event.eventUuid);
    if (idx >= 0) {
      list[idx] = payload;
    } else {
      list.add(payload);
    }
    await _saveList(prefs, _keyBalls, list);

    final pending = List<String>.from(prefs.getStringList(_keyPendingOutbox) ?? const []);
    if (event.syncStatus == SyncStatus.synced) {
      pending.remove(event.eventUuid);
    } else if (!pending.contains(event.eventUuid)) {
      pending.add(event.eventUuid);
    }
    await prefs.setStringList(_keyPendingOutbox, pending);
    await _emitPendingCount(prefs);
    _liveEvents.add(event);
  }

  @override
  Future<List<String>> pushBallEventsBatch(List<BallEvent> events) async {
    final prefs = await _prefs();
    final synced = events.map((e) => e.eventUuid).toList();
    final pending = List<String>.from(prefs.getStringList(_keyPendingOutbox) ?? const [])
      ..removeWhere(synced.contains);
    await prefs.setStringList(_keyPendingOutbox, pending);

    final list = _readList(prefs, _keyBalls);
    for (var i = 0; i < list.length; i++) {
      if (synced.contains(list[i]['event_uuid'])) {
        list[i]['sync_status'] = SyncStatus.synced.name;
      }
    }
    await _saveList(prefs, _keyBalls, list);
    await _emitPendingCount(prefs);
    return synced;
  }

  Future<int> flushLocalPending() async {
    final prefs = await _prefs();
    final pending = List<String>.from(prefs.getStringList(_keyPendingOutbox) ?? const []);
    if (pending.isEmpty) return 0;
    final list = _readList(prefs, _keyBalls)
        .where((e) => pending.contains(e['event_uuid']))
        .map(BallEvent.fromJson)
        .toList();
    final synced = await pushBallEventsBatch(list);
    return synced.length;
  }

  @override
  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainASignature,
    required String captainBSignature,
    required String umpireSignature,
  }) async {
    final prefs = await _prefs();
    final list = _readList(prefs, _keyMatches);
    for (var i = 0; i < list.length; i++) {
      if (list[i]['id'] == matchId) {
        final updated = CricketMatch.fromJson(list[i]).copyWith(
          status: MatchStatus.completed,
          lockedAt: DateTime.now(),
          captainASignature: captainASignature,
          captainBSignature: captainBSignature,
          umpireSignature: umpireSignature,
        );
        list[i] = updated.toJson();
        await _saveList(prefs, _keyMatches, list);
        break;
      }
    }
  }

  @override
  Stream<BallEvent> watchLiveBallEvents(String matchId) {
    return _liveEvents.stream.where((e) => e.matchId == matchId);
  }
}
