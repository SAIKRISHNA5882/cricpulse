import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../data/local/app_database.dart';
import '../../data/remote/supabase_cricket_repository.dart';
import '../../data/repositories/cricket_repository.dart';
import '../../data/repositories/mock_local_backend.dart';
import '../../data/repositories/web_local_backend.dart';
import '../../data/sync/sync_engine.dart';
import '../../domain/engines/commentary_generator.dart';
import '../../domain/engines/fixture_generator.dart';
import '../../domain/engines/nrr_calculator.dart';
import '../../domain/engines/scorecard_projector.dart';
import '../../domain/engines/tournament_calculator.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/match_rules_config.dart';
import '../../domain/models/scorecard_models.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';

const _uuid = Uuid();

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final webLocalBackendProvider = Provider<WebLocalBackend>((ref) {
  return WebLocalBackend();
});

final cricketRepositoryProvider = Provider<CricketRepository>((ref) {
  if (AppConfig.isSupabaseActive) {
    final db = ref.watch(appDatabaseProvider);
    return SupabaseCricketRepository(Supabase.instance.client, db);
  }
  if (kIsWeb) {
    return ref.watch(webLocalBackendProvider);
  }
  final db = ref.watch(appDatabaseProvider);
  return MockLocalBackend(db);
});

final syncEngineProvider = Provider<SyncEngine?>((ref) {
  if (kIsWeb && !AppConfig.isSupabaseActive) {
    return null;
  }
  final db = ref.watch(appDatabaseProvider);
  final repo = ref.watch(cricketRepositoryProvider);
  final engine = SyncEngine(db: db, repository: repo);
  engine.startListening();
  ref.onDispose(engine.dispose);
  return engine;
});

final pendingSyncCountProvider = StreamProvider<int>((ref) {
  if (kIsWeb && !AppConfig.isSupabaseActive) {
    return ref.watch(webLocalBackendProvider).watchPendingCount();
  }
  return ref.watch(appDatabaseProvider).watchPendingOutboxCount();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class AuthStateData extends Equatable {
  const AuthStateData({
    required this.isAuthenticated,
    required this.isGuest,
    required this.displayName,
    this.email,
  });

  final bool isAuthenticated;
  final bool isGuest;
  final String displayName;
  final String? email;

  @override
  List<Object?> get props => [isAuthenticated, isGuest, displayName, email];
}

class AuthNotifier extends Notifier<AuthStateData> {
  @override
  AuthStateData build() => const AuthStateData(
        isAuthenticated: true,
        isGuest: true,
        displayName: 'Guest Scorer',
      );

  Future<void> signInGuest(String name) async {
    state = AuthStateData(
      isAuthenticated: true,
      isGuest: true,
      displayName: name.trim().isEmpty ? 'Guest Scorer' : name.trim(),
    );
  }

  Future<String?> signInWithEmail(String email, String password) async {
    if (AppConfig.isSupabaseActive) {
      try {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      } catch (e) {
        return e.toString();
      }
    }
    state = AuthStateData(
      isAuthenticated: true,
      isGuest: false,
      displayName: email.split('@').first,
      email: email,
    );
    return null;
  }

  Future<void> signOut() async {
    if (AppConfig.isSupabaseActive) {
      await Supabase.instance.client.auth.signOut();
    }
    state = const AuthStateData(
      isAuthenticated: false,
      isGuest: false,
      displayName: 'Viewer',
    );
  }
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthStateData>(AuthNotifier.new);

class AppDataState extends Equatable {
  const AppDataState({
    this.isLoading = true,
    this.teams = const [],
    this.tournaments = const [],
    this.matches = const [],
    this.innings = const [],
    this.ballEvents = const [],
    this.offlineMode = false,
    this.error,
  });

  final bool isLoading;
  final List<Team> teams;
  final List<Tournament> tournaments;
  final List<CricketMatch> matches;
  final List<InningsRecord> innings;
  final List<BallEvent> ballEvents;
  final bool offlineMode;
  final String? error;

  Team? teamById(String id) {
    for (final t in teams) {
      if (t.id == id) return t;
    }
    return null;
  }

  Player? playerById(String? id) {
    if (id == null) return null;
    for (final t in teams) {
      for (final p in t.players) {
        if (p.id == id) return p;
      }
    }
    return null;
  }

  Map<String, String> get playerNamesMap => {
        for (final t in teams)
          for (final p in t.players) p.id: p.shortName,
      };

  CricketMatch? matchById(String id) {
    for (final m in matches) {
      if (m.id == id) return m;
    }
    return null;
  }

  Tournament? tournamentById(String id) {
    for (final tr in tournaments) {
      if (tr.id == id) return tr;
    }
    return null;
  }

  List<InningsRecord> inningsForMatch(String matchId) {
    return innings.where((i) => i.matchId == matchId).toList()
      ..sort((a, b) => a.inningsNumber.compareTo(b.inningsNumber));
  }

  List<BallEvent> eventsForMatch(String matchId) {
    return ballEvents.where((e) => e.matchId == matchId).toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));
  }

  InningsSnapshot? projectInnings(InningsRecord inn, CricketMatch match) {
    final isSecond = inn.inningsNumber == 2;
    return ScorecardProjector.project(
      innings: inn,
      rules: match.rulesConfig,
      events: ballEvents,
      playerNames: playerNamesMap,
      revisedTargetRuns: isSecond ? match.revisedTargetRuns : null,
      revisedOversBalls: isSecond ? match.revisedOversBalls : null,
    );
  }

  List<StandingRow> standingsForTournament(Tournament t) {
    return NRRCalculator.computeStandings(
      tournament: t,
      teams: teams,
      matches: matches,
      allInnings: innings,
      allEvents: ballEvents,
    );
  }

  List<LeaderboardEntry> leaderboards({String? tournamentId}) {
    return TournamentStatsCalculator.computeLeaderboards(
      matches: matches,
      innings: innings,
      events: ballEvents,
      teams: teams,
      tournamentId: tournamentId,
    );
  }

  AppDataState copyWith({
    bool? isLoading,
    List<Team>? teams,
    List<Tournament>? tournaments,
    List<CricketMatch>? matches,
    List<InningsRecord>? innings,
    List<BallEvent>? ballEvents,
    bool? offlineMode,
    String? error,
  }) =>
      AppDataState(
        isLoading: isLoading ?? this.isLoading,
        teams: teams ?? this.teams,
        tournaments: tournaments ?? this.tournaments,
        matches: matches ?? this.matches,
        innings: innings ?? this.innings,
        ballEvents: ballEvents ?? this.ballEvents,
        offlineMode: offlineMode ?? this.offlineMode,
        error: error,
      );

  @override
  List<Object?> get props => [
        isLoading,
        teams,
        tournaments,
        matches,
        innings,
        ballEvents,
        offlineMode,
        error,
      ];
}

class AppDataNotifier extends Notifier<AppDataState> {
  CricketRepository get _repo => ref.read(cricketRepositoryProvider);
  SyncEngine? get _sync => ref.read(syncEngineProvider);

  @override
  AppDataState build() {
    Future.microtask(loadAll);
    return const AppDataState(isLoading: true);
  }

  Future<void> loadAll() async {
    try {
      final bundle = await _repo.loadAll();
      state = state.copyWith(
        isLoading: false,
        teams: bundle.teams,
        tournaments: bundle.tournaments,
        matches: bundle.matches,
        innings: bundle.innings,
        ballEvents: bundle.ballEvents,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void toggleOfflineSimulation() {
    state = state.copyWith(offlineMode: !state.offlineMode);
  }

  Future<SyncResult> syncNow() async {
    if (state.offlineMode) {
      return const SyncResult(
        syncedCount: 0,
        failedCount: 0,
        error: 'Offline mode active — reconnect to sync outbox.',
      );
    }
    final engine = _sync;
    if (engine == null) {
      final count = await ref.read(webLocalBackendProvider).flushLocalPending();
      if (count > 0) await loadAll();
      return SyncResult(syncedCount: count, failedCount: 0);
    }
    final res = await engine.flushOutbox();
    if (res.syncedCount > 0) {
      await loadAll();
    }
    return res;
  }

  Future<CricketMatch> createQuickMatch({
    required Team teamA,
    required Team teamB,
    required MatchRulesConfig rules,
    required String venue,
    required String tossWinnerId,
    required TossDecision tossDecision,
    String? openingStrikerId,
    String? openingNonStrikerId,
    String? openingBowlerId,
  }) async {
    final teams = [...state.teams];
    if (!teams.any((t) => t.id == teamA.id)) {
      teams.add(teamA);
      await _repo.saveTeam(teamA);
    }
    if (!teams.any((t) => t.id == teamB.id)) {
      teams.add(teamB);
      await _repo.saveTeam(teamB);
    }

    final matchId = _uuid.v4();
    final match = CricketMatch(
      id: matchId,
      title: '${teamA.shortName} vs ${teamB.shortName}',
      stage: 'Friendly',
      teamAId: teamA.id,
      teamBId: teamB.id,
      tossWinnerId: tossWinnerId,
      tossDecision: tossDecision,
      rulesConfig: rules,
      status: MatchStatus.live,
      scheduledAt: DateTime.now(),
      venue: venue.trim().isEmpty ? 'Local Cricket Ground' : venue.trim(),
    );

    final batTeam = (tossWinnerId == teamA.id && tossDecision == TossDecision.bat) ||
            (tossWinnerId == teamB.id && tossDecision == TossDecision.bowl)
        ? teamA
        : teamB;
    final bowlTeam = batTeam.id == teamA.id ? teamB : teamA;

    final inn1 = InningsRecord(
      id: _uuid.v4(),
      matchId: matchId,
      inningsNumber: 1,
      battingTeamId: batTeam.id,
      bowlingTeamId: bowlTeam.id,
      maxBalls: rules.maxBallsPerInnings,
      openingStrikerId: openingStrikerId ??
          (batTeam.players.isNotEmpty ? batTeam.players[0].id : null),
      openingNonStrikerId: openingNonStrikerId ??
          (batTeam.players.length > 1 ? batTeam.players[1].id : null),
      openingBowlerId: openingBowlerId ??
          (bowlTeam.players.isNotEmpty ? bowlTeam.players.first.id : null),
    );

    await _repo.saveMatch(match);
    await _repo.saveInnings(inn1);

    state = state.copyWith(
      teams: teams,
      matches: [match, ...state.matches],
      innings: [...state.innings, inn1],
    );
    return match;
  }

  Future<Tournament> createTournamentWithFixtures({
    required String name,
    required String venue,
    required TournamentFormat format,
    required MatchRulesConfig rules,
    required List<Team> selectedTeams,
    bool doubleRoundRobin = false,
  }) async {
    final tournamentId = _uuid.v4();
    final groupMap = format == TournamentFormat.groupKnockout
        ? FixtureGenerator.assignGroups(selectedTeams)
        : <String, String>{};

    final tournament = Tournament(
      id: tournamentId,
      name: name.trim(),
      venue: venue.trim().isEmpty ? 'City Cricket Ground' : venue.trim(),
      format: format,
      rulesConfig: rules,
      startDate: DateTime.now(),
      status: TournamentStatus.live,
      teamIds: selectedTeams.map((t) => t.id).toList(),
      teamGroups: groupMap,
      shareCode: tournamentId.substring(0, 8).toUpperCase(),
    );

    final fixtures = FixtureGenerator.generate(
      tournamentId: tournamentId,
      format: format,
      teams: selectedTeams,
      rulesConfig: rules,
      startDate: DateTime.now(),
      venue: tournament.venue,
      doubleRoundRobin: doubleRoundRobin,
    );

    await _repo.saveTournament(tournament);
    for (final m in fixtures) {
      await _repo.saveMatch(m);
    }

    state = state.copyWith(
      tournaments: [tournament, ...state.tournaments],
      matches: [...fixtures, ...state.matches],
    );
    return tournament;
  }

  Future<Tournament> createCustomTournament({
    required String name,
    required String venue,
    required TournamentFormat format,
    required MatchRulesConfig rules,
    required List<Team> customTeams,
    required List<CricketMatch> customFixtures,
  }) async {
    final tournamentId = customFixtures.isNotEmpty &&
            customFixtures.first.tournamentId != null
        ? customFixtures.first.tournamentId!
        : _uuid.v4();

    final groupMap = format == TournamentFormat.groupKnockout
        ? FixtureGenerator.assignGroups(customTeams)
        : <String, String>{};

    final tournament = Tournament(
      id: tournamentId,
      name: name.trim(),
      venue: venue.trim().isEmpty ? 'Local Cricket Ground' : venue.trim(),
      format: format,
      rulesConfig: rules,
      startDate: DateTime.now(),
      status: TournamentStatus.live,
      teamIds: customTeams.map((t) => t.id).toList(),
      teamGroups: groupMap,
      shareCode: tournamentId.substring(0, 6).toUpperCase(),
    );

    final updatedTeams = [...state.teams];
    for (final team in customTeams) {
      await _repo.saveTeam(team);
      final idx = updatedTeams.indexWhere((t) => t.id == team.id);
      if (idx >= 0) {
        updatedTeams[idx] = team;
      } else {
        updatedTeams.add(team);
      }
    }

    await _repo.saveTournament(tournament);
    for (final m in customFixtures) {
      await _repo.saveMatch(m);
    }

    state = state.copyWith(
      teams: updatedTeams,
      tournaments: [tournament, ...state.tournaments],
      matches: [...customFixtures, ...state.matches],
    );
    return tournament;
  }

  Future<void> startMatchWithToss({
    required String matchId,
    required String tossWinnerId,
    required TossDecision tossDecision,
    String? openingStrikerId,
    String? openingNonStrikerId,
    String? openingBowlerId,
  }) async {
    final match = state.matchById(matchId);
    if (match == null) return;
    final teamA = state.teamById(match.teamAId);
    final teamB = state.teamById(match.teamBId);
    if (teamA == null || teamB == null) return;

    final batTeam = (tossWinnerId == teamA.id && tossDecision == TossDecision.bat) ||
            (tossWinnerId == teamB.id && tossDecision == TossDecision.bowl)
        ? teamA
        : teamB;
    final bowlTeam = batTeam.id == teamA.id ? teamB : teamA;

    final updatedMatch = match.copyWith(
      tossWinnerId: tossWinnerId,
      tossDecision: tossDecision,
      status: MatchStatus.live,
    );
    await _repo.saveMatch(updatedMatch);

    final existing = state.inningsForMatch(matchId);
    final updatedInnings = [...state.innings];
    if (existing.isEmpty) {
      final inn1 = InningsRecord(
        id: _uuid.v4(),
        matchId: matchId,
        inningsNumber: 1,
        battingTeamId: batTeam.id,
        bowlingTeamId: bowlTeam.id,
        maxBalls: match.rulesConfig.maxBallsPerInnings,
        openingStrikerId: openingStrikerId ??
            (batTeam.players.isNotEmpty ? batTeam.players[0].id : null),
        openingNonStrikerId: openingNonStrikerId ??
            (batTeam.players.length > 1 ? batTeam.players[1].id : null),
        openingBowlerId: openingBowlerId ??
            (bowlTeam.players.isNotEmpty ? bowlTeam.players.first.id : null),
      );
      await _repo.saveInnings(inn1);
      updatedInnings.add(inn1);
    }

    state = state.copyWith(
      matches: state.matches.map((m) => m.id == matchId ? updatedMatch : m).toList(),
      innings: updatedInnings,
    );
  }

  Future<void> startInningsIfMissing(String matchId) async {
    final match = state.matchById(matchId);
    if (match == null) return;
    final existing = state.inningsForMatch(matchId);
    if (existing.isNotEmpty) return;

    final teamA = state.teamById(match.teamAId);
    final teamB = state.teamById(match.teamBId);
    if (teamA == null || teamB == null) return;

    final inn1 = InningsRecord(
      id: _uuid.v4(),
      matchId: matchId,
      inningsNumber: 1,
      battingTeamId: teamA.id,
      bowlingTeamId: teamB.id,
      maxBalls: match.rulesConfig.maxBallsPerInnings,
      openingStrikerId: teamA.players.isNotEmpty ? teamA.players[0].id : null,
      openingNonStrikerId: teamA.players.length > 1 ? teamA.players[1].id : null,
      openingBowlerId: teamB.players.isNotEmpty ? teamB.players.last.id : null,
    );
    final liveMatch = match.copyWith(status: MatchStatus.live);
    await _repo.saveMatch(liveMatch);
    await _repo.saveInnings(inn1);
    state = state.copyWith(
      matches: state.matches.map((m) => m.id == matchId ? liveMatch : m).toList(),
      innings: [...state.innings, inn1],
    );
  }

  Future<void> recordBall({
    required CricketMatch match,
    required InningsRecord innings,
    required InningsSnapshot currentSnapshot,
    int runsOffBat = 0,
    ExtraType extraType = ExtraType.none,
    int extraRuns = 0,
    WicketType wicketType = WicketType.none,
    String? dismissedPlayerId,
    String? fielderId,
    String? newBatterId,
    String? overrideBowlerId,
    double? wagonWheelX,
    double? wagonWheelY,
    double? pitchMapX,
    double? pitchMapY,
    bool isNoBallFoot = true,
    bool isManualStrikeSwap = false,
    bool isRetireReturn = false,
  }) async {
    if (match.isLocked) return;

    final strikerId = currentSnapshot.strikerId ?? innings.openingStrikerId ?? '';
    final nonStrikerId =
        currentSnapshot.nonStrikerId ?? innings.openingNonStrikerId ?? strikerId;
    final bowlerId =
        overrideBowlerId ?? currentSnapshot.currentBowlerId ?? innings.openingBowlerId ?? '';

    final seq = (state.ballEvents
                .where((e) => e.inningsId == innings.id)
                .fold<int>(0, (mx, e) => e.sequenceNo > mx ? e.sequenceNo : mx)) +
        1;

    final isLegal = extraType != ExtraType.wide &&
        extraType != ExtraType.noBall &&
        extraType != ExtraType.penalty &&
        !isManualStrikeSwap &&
        !isRetireReturn;

    var ev = BallEvent(
      eventUuid: _uuid.v4(),
      inningsId: innings.id,
      matchId: match.id,
      sequenceNo: seq,
      overNumber: currentSnapshot.currentOverNumber,
      ballInOver: isLegal
          ? currentSnapshot.ballInCurrentOver + 1
          : currentSnapshot.ballInCurrentOver,
      isLegalDelivery: isLegal,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      runsOffBat: runsOffBat,
      extraType: extraType,
      extraRuns: extraRuns,
      wicketType: wicketType,
      dismissedPlayerId: dismissedPlayerId,
      fielderId: fielderId,
      newBatterId: newBatterId,
      wagonWheelX: wagonWheelX,
      wagonWheelY: wagonWheelY,
      pitchMapX: pitchMapX,
      pitchMapY: pitchMapY,
      isFreeHit: currentSnapshot.isFreeHitActive,
      isNoBallFoot: isNoBallFoot,
      isManualStrikeSwap: isManualStrikeSwap,
      isRetireReturn: isRetireReturn,
      clientCreatedAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );

    final names = state.playerNamesMap;
    ev = ev.copyWith(
      commentary: CommentaryGenerator.describe(
        event: ev,
        bowlerName: names[bowlerId] ?? 'Bowler',
        strikerName: names[strikerId] ?? 'Batter',
        fielderName: fielderId != null ? names[fielderId] : null,
        dismissedName: dismissedPlayerId != null ? names[dismissedPlayerId] : null,
      ),
    );

    await _repo.saveBallEvent(ev);
    final updatedEvents = [...state.ballEvents, ev];

    // Recompute snapshot to detect innings completion & auto-update match status
    final postSnap = ScorecardProjector.project(
      innings: innings,
      rules: match.rulesConfig,
      events: updatedEvents,
      playerNames: names,
      revisedTargetRuns: innings.inningsNumber == 2 ? match.revisedTargetRuns : null,
      revisedOversBalls: innings.inningsNumber == 2 ? match.revisedOversBalls : null,
    );

    var updatedMatches = state.matches;
    var updatedInnings = state.innings;

    if (postSnap.isInningsComplete) {
      final doneInn = innings.copyWith(
        status: postSnap.isAllOut ? InningsStatus.allOut : InningsStatus.completed,
      );
      await _repo.saveInnings(doneInn);
      updatedInnings =
          updatedInnings.map((i) => i.id == doneInn.id ? doneInn : i).toList();

      if (innings.inningsNumber == 1) {
        final nextMatch = match.copyWith(
          status: MatchStatus.inningsBreak,
          targetRuns: postSnap.totalRuns + 1,
        );
        await _repo.saveMatch(nextMatch);
        updatedMatches =
            updatedMatches.map((m) => m.id == match.id ? nextMatch : m).toList();
      } else {
        final target = match.revisedTargetRuns ?? innings.targetRuns ?? 0;
        final batTeam = state.teamById(innings.battingTeamId);
        final bowlTeam = state.teamById(innings.bowlingTeamId);
        CricketMatch doneMatch;
        if (postSnap.totalRuns >= target) {
          final wktsLeft =
              (match.rulesConfig.maxWicketsPerInnings - postSnap.wickets).clamp(0, 10);
          doneMatch = match.copyWith(
            status: MatchStatus.completed,
            winnerTeamId: innings.battingTeamId,
            resultSummary: '${batTeam?.shortName ?? 'Chasing'} won by $wktsLeft wickets',
          );
        } else if (postSnap.totalRuns == target - 1) {
          doneMatch = match.copyWith(
            status: MatchStatus.tied,
            resultSummary: 'Match Tied! Ready for Super Over',
          );
        } else {
          final margin = (target - 1) - postSnap.totalRuns;
          doneMatch = match.copyWith(
            status: MatchStatus.completed,
            winnerTeamId: innings.bowlingTeamId,
            resultSummary: '${bowlTeam?.shortName ?? 'Defending'} won by $margin runs',
          );
        }
        await _repo.saveMatch(doneMatch);
        updatedMatches =
            updatedMatches.map((m) => m.id == match.id ? doneMatch : m).toList();
      }
    }

    state = state.copyWith(
      ballEvents: updatedEvents,
      matches: updatedMatches,
      innings: updatedInnings,
    );

    if (!state.offlineMode) {
      final engine = _sync;
      if (engine != null) {
        await engine.flushOutbox();
      } else {
        await ref.read(webLocalBackendProvider).flushLocalPending();
      }
    }
  }

  Future<void> undoLastBall(String inningsId) async {
    final active = state.ballEvents
        .where((e) => e.inningsId == inningsId && !e.isSuperseded)
        .toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));
    if (active.isEmpty) return;

    final target = active.last.copyWith(
      isSuperseded: true,
      syncStatus: SyncStatus.pending,
    );
    await _repo.saveBallEvent(target);
    state = state.copyWith(
      ballEvents: state.ballEvents
          .map((e) => e.eventUuid == target.eventUuid ? target : e)
          .toList(),
    );
  }

  Future<void> editBallEvent({
    required BallEvent original,
    required int runsOffBat,
    required ExtraType extraType,
    required int extraRuns,
    required WicketType wicketType,
  }) async {
    final isLegal = extraType != ExtraType.wide && extraType != ExtraType.noBall;
    final replacement = original.copyWith(
      eventUuid: _uuid.v4(),
      runsOffBat: runsOffBat,
      extraType: extraType,
      extraRuns: extraRuns,
      wicketType: wicketType,
      isLegalDelivery: isLegal,
      supersedesEventUuid: original.eventUuid,
      isSuperseded: false,
      syncStatus: SyncStatus.pending,
    );
    final superseded = original.copyWith(
      isSuperseded: true,
      syncStatus: SyncStatus.pending,
    );
    await _repo.saveBallEvent(superseded);
    await _repo.saveBallEvent(replacement);

    final nextList = ScorecardProjector.replaceEvent(
      events: state.ballEvents,
      targetEventUuid: original.eventUuid,
      replacement: replacement,
    );
    state = state.copyWith(ballEvents: nextList);
  }

  Future<void> updateInningsOpeners({
    required String inningsId,
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) async {
    InningsRecord? target;
    for (final i in state.innings) {
      if (i.id == inningsId) {
        target = i;
        break;
      }
    }
    if (target == null) return;

    final updated = target.copyWith(
      openingStrikerId: strikerId,
      openingNonStrikerId: nonStrikerId,
      openingBowlerId: bowlerId,
    );
    await _repo.saveInnings(updated);
    state = state.copyWith(
      innings: state.innings.map((i) => i.id == updated.id ? updated : i).toList(),
    );
  }

  Future<InningsRecord?> startSecondInnings(
    String matchId, {
    String? openingStrikerId,
    String? openingNonStrikerId,
    String? openingBowlerId,
  }) async {
    final match = state.matchById(matchId);
    if (match == null) return null;
    final list = state.inningsForMatch(matchId);
    if (list.isEmpty || list.any((i) => i.inningsNumber == 2)) return null;

    final inn1 = list.first;
    final snap1 = state.projectInnings(inn1, match);
    final target = (snap1?.totalRuns ?? 0) + 1;

    final batTeam = state.teamById(inn1.bowlingTeamId);
    final bowlTeam = state.teamById(inn1.battingTeamId);
    final inn2 = InningsRecord(
      id: _uuid.v4(),
      matchId: matchId,
      inningsNumber: 2,
      battingTeamId: inn1.bowlingTeamId,
      bowlingTeamId: inn1.battingTeamId,
      maxBalls: match.rulesConfig.maxBallsPerInnings,
      targetRuns: target,
      openingStrikerId: openingStrikerId ??
          (batTeam != null && batTeam.players.isNotEmpty
              ? batTeam.players[0].id
              : null),
      openingNonStrikerId: openingNonStrikerId ??
          (batTeam != null && batTeam.players.length > 1
              ? batTeam.players[1].id
              : null),
      openingBowlerId: openingBowlerId ??
          (bowlTeam != null && bowlTeam.players.isNotEmpty
              ? bowlTeam.players.first.id
              : null),
    );
    final updatedMatch = match.copyWith(
      status: MatchStatus.live,
      targetRuns: target,
    );
    await _repo.saveInnings(inn2);
    await _repo.saveMatch(updatedMatch);
    state = state.copyWith(
      innings: [...state.innings, inn2],
      matches:
          state.matches.map((m) => m.id == matchId ? updatedMatch : m).toList(),
    );
    return inn2;
  }

  Future<void> applyDlsTarget({
    required String matchId,
    required int revisedTarget,
    required int revisedOvers,
    String? notes,
  }) async {
    final match = state.matchById(matchId);
    if (match == null) return;
    final updated = match.copyWith(
      revisedTargetRuns: revisedTarget,
      revisedOversBalls: revisedOvers * match.rulesConfig.ballsPerOver,
      dlsNotes: notes,
    );
    await _repo.saveMatch(updated);
    state = state.copyWith(
      matches: state.matches.map((m) => m.id == matchId ? updated : m).toList(),
    );
  }

  Future<CricketMatch> launchSuperOver(CricketMatch parentMatch) async {
    final teamA = state.teamById(parentMatch.teamAId)!;
    final teamB = state.teamById(parentMatch.teamBId)!;
    final superRules = MatchRulesConfig.superOver();
    final superMatch = CricketMatch(
      id: _uuid.v4(),
      tournamentId: parentMatch.tournamentId,
      title: 'SUPER OVER: ${teamA.shortName} vs ${teamB.shortName}',
      stage: 'Super Over',
      teamAId: teamA.id,
      teamBId: teamB.id,
      rulesConfig: superRules,
      status: MatchStatus.live,
      scheduledAt: DateTime.now(),
      venue: parentMatch.venue,
      isSuperOver: true,
      parentMatchId: parentMatch.id,
    );
    final inn1 = InningsRecord(
      id: _uuid.v4(),
      matchId: superMatch.id,
      inningsNumber: 1,
      battingTeamId: teamB.id,
      bowlingTeamId: teamA.id,
      isSuperOver: true,
      maxBalls: 6,
      openingStrikerId: teamB.players[0].id,
      openingNonStrikerId: teamB.players[1].id,
      openingBowlerId: teamA.players.last.id,
    );
    await _repo.saveMatch(superMatch);
    await _repo.saveInnings(inn1);
    state = state.copyWith(
      matches: [superMatch, ...state.matches],
      innings: [...state.innings, inn1],
    );
    return superMatch;
  }

  Future<void> declareInnings(InningsRecord innings, CricketMatch match) async {
    final declared = innings.copyWith(
      isDeclared: true,
      status: InningsStatus.declared,
    );
    await _repo.saveInnings(declared);
    state = state.copyWith(
      innings: state.innings.map((i) => i.id == declared.id ? declared : i).toList(),
    );
    if (innings.inningsNumber == 1) {
      await startSecondInnings(match.id);
    }
  }

  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainA,
    required String captainB,
    required String umpire,
  }) async {
    await _repo.lockMatchSignOff(
      matchId: matchId,
      captainASignature: captainA,
      captainBSignature: captainB,
      umpireSignature: umpire,
    );
    state = state.copyWith(
      matches: state.matches
          .map((m) => m.id == matchId
              ? m.copyWith(
                  status: MatchStatus.completed,
                  lockedAt: DateTime.now(),
                  captainASignature: captainA,
                  captainBSignature: captainB,
                  umpireSignature: umpire,
                )
              : m)
          .toList(),
    );
  }

  /// Updates or clears a player's profile picture and persists the team record.
  Future<void> updatePlayerAvatar({
    required String playerId,
    String? avatarUrl,
    bool clear = false,
  }) async {
    Team? targetTeam;
    for (final t in state.teams) {
      if (t.players.any((p) => p.id == playerId)) {
        targetTeam = t;
        break;
      }
    }
    if (targetTeam == null) return;

    final updatedPlayers = targetTeam.players
        .map((p) => p.id == playerId
            ? p.copyWith(avatarUrl: avatarUrl, clearAvatarUrl: clear)
            : p)
        .toList();
    final updatedTeam = targetTeam.copyWith(players: updatedPlayers);
    await _repo.saveTeam(updatedTeam);
    state = state.copyWith(
      teams: state.teams
          .map((t) => t.id == updatedTeam.id ? updatedTeam : t)
          .toList(),
    );
  }
}

final appDataProvider =
    NotifierProvider<AppDataNotifier, AppDataState>(AppDataNotifier.new);
