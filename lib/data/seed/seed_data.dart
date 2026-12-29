import 'package:uuid/uuid.dart';
import '../../domain/engines/commentary_generator.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/match_rules_config.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';
import '../repositories/cricket_repository.dart';

/// Rich, realistic seed data so the mobile app, web portal, and OBS overlay
/// look stunning and work immediately out of the box with USE_MOCK_BACKEND=true.
class SeedData {
  const SeedData._();

  static const _uuid = Uuid();

  static CricPulseDataBundle createInitialBundle() {
    final teams = _buildTeams();
    final t1 = teams[0];
    final t2 = teams[1];
    final t3 = teams[2];
    final t4 = teams[3];
    final t5 = teams[4];
    final t6 = teams[5];

    final tour1 = Tournament(
      id: 'tour-metro-t20',
      name: 'Metro Premier T20 Cup',
      season: '2026',
      venue: 'Marina Bay Cricket Dome',
      format: TournamentFormat.groupKnockout,
      rulesConfig: MatchRulesConfig.t20(),
      startDate: DateTime(2026, 12, 26, 14, 0),
      status: TournamentStatus.live,
      teamIds: teams.map((t) => t.id).toList(),
      teamGroups: {
        t1.id: 'A',
        t2.id: 'A',
        t3.id: 'A',
        t4.id: 'B',
        t5.id: 'B',
        t6.id: 'B',
      },
      shareCode: 'METRO26',
    );

    final tour2 = Tournament(
      id: 'tour-turf-blitz',
      name: 'Midnight Turf Box Bash',
      season: '2026',
      venue: 'Skyline Box Arena, Indiranagar',
      format: TournamentFormat.league,
      rulesConfig: MatchRulesConfig.boxTurf(overs: 8, players: 7),
      startDate: DateTime(2026, 12, 28, 19, 0),
      status: TournamentStatus.live,
      teamIds: [t1.id, t2.id, t4.id, t5.id],
      shareCode: 'TURF8OV',
    );

    // Match 1 — LIVE high-voltage T20 chase!
    final liveMatch = CricketMatch(
      id: 'match-live-01',
      tournamentId: tour1.id,
      title: 'MVR vs RYD — Qualifier 1',
      stage: 'Semi-Final',
      groupName: 'A',
      roundNumber: 1,
      matchNumber: 7,
      teamAId: t1.id,
      teamBId: t2.id,
      tossWinnerId: t1.id,
      tossDecision: TossDecision.bat,
      rulesConfig: MatchRulesConfig.t20(),
      status: MatchStatus.live,
      scheduledAt: DateTime(2026, 12, 29, 15, 0),
      venue: 'Marina Bay Cricket Dome',
      targetRuns: 67, // after simulated 6 overs? Actually let's make it an exciting 6-over powerplay finished or 1st innings complete!
    );

    // Match 2 — COMPLETED T20 league match (for Points Table & NRR!)
    final doneMatch1 = CricketMatch(
      id: 'match-done-01',
      tournamentId: tour1.id,
      title: 'MVR vs STR',
      stage: 'Group',
      groupName: 'A',
      roundNumber: 1,
      matchNumber: 1,
      teamAId: t1.id,
      teamBId: t3.id,
      tossWinnerId: t1.id,
      tossDecision: TossDecision.bat,
      rulesConfig: MatchRulesConfig.t20().copyWith(oversPerInnings: 5),
      status: MatchStatus.completed,
      scheduledAt: DateTime(2026, 12, 27, 14, 0),
      venue: 'Marina Bay Cricket Dome',
      targetRuns: 55,
      winnerTeamId: t1.id,
      resultSummary: 'MVR won by 14 runs',
      lockedAt: DateTime(2026, 12, 27, 17, 15),
      captainASignature: 'A. Sharma',
      captainBSignature: 'K. Nair',
      umpireSignature: 'R. Menon',
    );

    // Match 3 — COMPLETED Group B match
    final doneMatch2 = CricketMatch(
      id: 'match-done-02',
      tournamentId: tour1.id,
      title: 'KNG vs PHX',
      stage: 'Group',
      groupName: 'B',
      roundNumber: 1,
      matchNumber: 2,
      teamAId: t4.id,
      teamBId: t5.id,
      tossWinnerId: t5.id,
      tossDecision: TossDecision.bowl,
      rulesConfig: MatchRulesConfig.t20().copyWith(oversPerInnings: 5),
      status: MatchStatus.completed,
      scheduledAt: DateTime(2026, 12, 27, 18, 0),
      venue: 'Marina Bay Cricket Dome',
      targetRuns: 46,
      winnerTeamId: t4.id,
      resultSummary: 'KNG won by 11 runs',
      lockedAt: DateTime(2026, 12, 27, 21, 0),
      captainASignature: 'D. Verma',
      captainBSignature: 'S. Iyer',
      umpireSignature: 'M. Rao',
    );

    // Match 4 — COMPLETED Group B match 2
    final doneMatch3 = CricketMatch(
      id: 'match-done-03',
      tournamentId: tour1.id,
      title: 'PHX vs TIT',
      stage: 'Group',
      groupName: 'B',
      roundNumber: 2,
      matchNumber: 3,
      teamAId: t5.id,
      teamBId: t6.id,
      tossWinnerId: t5.id,
      tossDecision: TossDecision.bat,
      rulesConfig: MatchRulesConfig.t20().copyWith(oversPerInnings: 5),
      status: MatchStatus.completed,
      scheduledAt: DateTime(2026, 12, 28, 14, 0),
      venue: 'Marina Bay Cricket Dome',
      targetRuns: 49,
      winnerTeamId: t6.id,
      resultSummary: 'TIT won by 8 wickets',
    );

    // Match 5 — UPCOMING Box/Turf fixture
    final upcomingTurf = CricketMatch(
      id: 'match-turf-01',
      tournamentId: tour2.id,
      title: 'RYD vs KNG — Turf Opener',
      stage: 'League',
      roundNumber: 1,
      matchNumber: 1,
      teamAId: t2.id,
      teamBId: t4.id,
      rulesConfig: MatchRulesConfig.boxTurf(overs: 8, players: 7),
      status: MatchStatus.scheduled,
      scheduledAt: DateTime(2026, 12, 29, 20, 30),
      venue: 'Skyline Box Arena, Indiranagar',
    );

    // Match 6 — UPCOMING Final preview
    final upcomingMatch2 = CricketMatch(
      id: 'match-up-02',
      tournamentId: tour1.id,
      title: 'STR vs TIT — Eliminator',
      stage: 'Group',
      groupName: 'A',
      roundNumber: 3,
      matchNumber: 8,
      teamAId: t3.id,
      teamBId: t6.id,
      rulesConfig: MatchRulesConfig.t20(),
      status: MatchStatus.scheduled,
      scheduledAt: DateTime(2026, 12, 30, 18, 0),
      venue: 'Marina Bay Cricket Dome',
    );

    final innings = <InningsRecord>[];
    final events = <BallEvent>[];

    // Seed Live Match: Innings 1 completed (MVR 66/3 in 5 ov), Innings 2 LIVE (RYD chasing 67!)
    final liveInn1 = InningsRecord(
      id: 'inn-live-1',
      matchId: liveMatch.id,
      inningsNumber: 1,
      battingTeamId: t1.id,
      bowlingTeamId: t2.id,
      status: InningsStatus.completed,
      maxBalls: 30,
      openingStrikerId: t1.players[0].id,
      openingNonStrikerId: t1.players[1].id,
      openingBowlerId: t2.players[4].id,
    );
    innings.add(liveInn1);
    events.addAll(_simulateScriptedInnings(
      inningsId: liveInn1.id,
      matchId: liveMatch.id,
      batters: t1.players,
      bowlers: [t2.players[4], t2.players[5], t2.players[4], t2.players[3], t2.players[5]],
      script: const [
        (4, ExtraType.none, 0, WicketType.none, 0.86, 0.42),
        (1, ExtraType.none, 0, WicketType.none, 0.30, 0.38),
        (6, ExtraType.none, 0, WicketType.none, 0.14, 0.22),
        (0, ExtraType.none, 0, WicketType.none, 0.55, 0.30),
        (2, ExtraType.none, 0, WicketType.none, 0.78, 0.66),
        (0, ExtraType.wide, 1, WicketType.none, null, null),
        (4, ExtraType.none, 0, WicketType.none, 0.89, 0.52),
        // Over 2
        (1, ExtraType.none, 0, WicketType.none, 0.40, 0.62),
        (0, ExtraType.none, 0, WicketType.caught, 0.24, 0.70),
        (4, ExtraType.none, 0, WicketType.none, 0.82, 0.28),
        (2, ExtraType.none, 0, WicketType.none, 0.68, 0.74),
        (1, ExtraType.legBye, 1, WicketType.none, null, null),
        (6, ExtraType.none, 0, WicketType.none, 0.91, 0.68),
        // Over 3
        (0, ExtraType.none, 0, WicketType.bowled, null, null),
        (1, ExtraType.none, 0, WicketType.none, 0.62, 0.35),
        (0, ExtraType.noBall, 1, WicketType.none, 0.42, 0.45),
        (6, ExtraType.none, 0, WicketType.none, 0.12, 0.55),
        (2, ExtraType.none, 0, WicketType.none, 0.72, 0.31),
        (1, ExtraType.none, 0, WicketType.none, 0.36, 0.72),
        (4, ExtraType.none, 0, WicketType.none, 0.15, 0.38),
        // Over 4
        (0, ExtraType.none, 0, WicketType.none, 0.51, 0.41),
        (4, ExtraType.none, 0, WicketType.none, 0.87, 0.58),
        (1, ExtraType.none, 0, WicketType.none, 0.31, 0.66),
        (2, ExtraType.none, 0, WicketType.none, 0.75, 0.26),
        (0, ExtraType.none, 0, WicketType.lbw, null, null),
        (4, ExtraType.none, 0, WicketType.none, 0.84, 0.34),
        // Over 5
        (2, ExtraType.none, 0, WicketType.none, 0.32, 0.24),
        (6, ExtraType.none, 0, WicketType.none, 0.88, 0.20),
        (1, ExtraType.none, 0, WicketType.none, 0.64, 0.68),
        (0, ExtraType.none, 0, WicketType.none, 0.49, 0.54),
        (1, ExtraType.none, 0, WicketType.none, 0.29, 0.44),
        (1, ExtraType.none, 0, WicketType.none, 0.71, 0.62),
      ],
    ));

    final liveInn2 = InningsRecord(
      id: 'inn-live-2',
      matchId: liveMatch.id,
      inningsNumber: 2,
      battingTeamId: t2.id,
      bowlingTeamId: t1.id,
      status: InningsStatus.inProgress,
      maxBalls: 30,
      targetRuns: 73,
      openingStrikerId: t2.players[0].id,
      openingNonStrikerId: t2.players[1].id,
      openingBowlerId: t1.players[4].id,
    );
    innings.add(liveInn2);
    events.addAll(_simulateScriptedInnings(
      inningsId: liveInn2.id,
      matchId: liveMatch.id,
      batters: t2.players,
      bowlers: [t1.players[4], t1.players[5], t1.players[3]],
      script: const [
        (6, ExtraType.none, 0, WicketType.none, 0.16, 0.24),
        (4, ExtraType.none, 0, WicketType.none, 0.88, 0.49),
        (1, ExtraType.none, 0, WicketType.none, 0.61, 0.34),
        (0, ExtraType.none, 0, WicketType.none, 0.48, 0.41),
        (2, ExtraType.none, 0, WicketType.none, 0.24, 0.69),
        (4, ExtraType.none, 0, WicketType.none, 0.81, 0.29),
        // Over 2
        (0, ExtraType.none, 0, WicketType.caught, 0.73, 0.78),
        (1, ExtraType.none, 0, WicketType.none, 0.34, 0.56),
        (4, ExtraType.none, 0, WicketType.none, 0.12, 0.62),
        (1, ExtraType.wide, 1, WicketType.none, null, null),
        (6, ExtraType.none, 0, WicketType.none, 0.90, 0.36),
        (2, ExtraType.none, 0, WicketType.none, 0.31, 0.30),
        (1, ExtraType.none, 0, WicketType.none, 0.58, 0.71),
        // Over 3 (in progress — 4 balls bowled!)
        (4, ExtraType.none, 0, WicketType.none, 0.85, 0.54),
        (0, ExtraType.none, 0, WicketType.none, 0.50, 0.38),
        (2, ExtraType.none, 0, WicketType.none, 0.25, 0.48),
        (6, ExtraType.none, 0, WicketType.none, 0.18, 0.18),
      ],
    ));

    // Seed Completed Matches for Points Table / NRR / Caps
    _addCompletedMatchInnings(
      innings: innings,
      events: events,
      match: doneMatch1,
      batFirst: t1,
      bowlFirst: t3,
      firstInningsScoreScript: const [
        (4, ExtraType.none, 0, WicketType.none, 0.85, 0.40),
        (6, ExtraType.none, 0, WicketType.none, 0.14, 0.25),
        (4, ExtraType.none, 0, WicketType.none, 0.88, 0.60),
        (2, ExtraType.none, 0, WicketType.none, 0.33, 0.45),
        (1, ExtraType.none, 0, WicketType.none, 0.61, 0.35),
        (6, ExtraType.none, 0, WicketType.none, 0.90, 0.24),
        (4, ExtraType.none, 0, WicketType.none, 0.12, 0.50),
        (0, ExtraType.none, 0, WicketType.bowled, null, null),
        (4, ExtraType.none, 0, WicketType.none, 0.82, 0.32),
        (6, ExtraType.none, 0, WicketType.none, 0.20, 0.72),
        (2, ExtraType.none, 0, WicketType.none, 0.70, 0.65),
        (6, ExtraType.none, 0, WicketType.none, 0.92, 0.44),
        (4, ExtraType.none, 0, WicketType.none, 0.15, 0.40),
        (2, ExtraType.none, 0, WicketType.none, 0.66, 0.28),
        (3, ExtraType.none, 0, WicketType.none, 0.29, 0.70),
      ],
      secondInningsScoreScript: const [
        (4, ExtraType.none, 0, WicketType.none, 0.80, 0.48),
        (2, ExtraType.none, 0, WicketType.none, 0.31, 0.60),
        (0, ExtraType.none, 0, WicketType.caught, 0.22, 0.30),
        (6, ExtraType.none, 0, WicketType.none, 0.87, 0.21),
        (4, ExtraType.none, 0, WicketType.none, 0.15, 0.55),
        (1, ExtraType.none, 0, WicketType.none, 0.63, 0.62),
        (4, ExtraType.none, 0, WicketType.none, 0.84, 0.34),
        (0, ExtraType.none, 0, WicketType.lbw, null, null),
        (6, ExtraType.none, 0, WicketType.none, 0.12, 0.24),
        (4, ExtraType.none, 0, WicketType.none, 0.88, 0.58),
        (2, ExtraType.none, 0, WicketType.none, 0.30, 0.42),
        (1, ExtraType.none, 0, WicketType.none, 0.60, 0.32),
        (4, ExtraType.none, 0, WicketType.none, 0.19, 0.64),
        (2, ExtraType.none, 0, WicketType.none, 0.74, 0.70),
        (0, ExtraType.none, 0, WicketType.bowled, null, null),
      ],
    );

    _addCompletedMatchInnings(
      innings: innings,
      events: events,
      match: doneMatch2,
      batFirst: t4,
      bowlFirst: t5,
      firstInningsScoreScript: const [
        (4, ExtraType.none, 0, WicketType.none, 0.84, 0.38),
        (2, ExtraType.none, 0, WicketType.none, 0.28, 0.56),
        (6, ExtraType.none, 0, WicketType.none, 0.90, 0.26),
        (4, ExtraType.none, 0, WicketType.none, 0.13, 0.48),
        (1, ExtraType.none, 0, WicketType.none, 0.64, 0.64),
        (6, ExtraType.none, 0, WicketType.none, 0.18, 0.22),
        (2, ExtraType.none, 0, WicketType.none, 0.74, 0.40),
        (4, ExtraType.none, 0, WicketType.none, 0.87, 0.58),
        (1, ExtraType.none, 0, WicketType.none, 0.35, 0.34),
        (4, ExtraType.none, 0, WicketType.none, 0.14, 0.62),
        (6, ExtraType.none, 0, WicketType.none, 0.88, 0.19),
        (5, ExtraType.none, 0, WicketType.none, 0.55, 0.30),
      ],
      secondInningsScoreScript: const [
        (2, ExtraType.none, 0, WicketType.none, 0.30, 0.44),
        (4, ExtraType.none, 0, WicketType.none, 0.82, 0.52),
        (0, ExtraType.none, 0, WicketType.caught, 0.70, 0.74),
        (6, ExtraType.none, 0, WicketType.none, 0.15, 0.26),
        (4, ExtraType.none, 0, WicketType.none, 0.85, 0.34),
        (2, ExtraType.none, 0, WicketType.none, 0.35, 0.62),
        (4, ExtraType.none, 0, WicketType.none, 0.17, 0.46),
        (2, ExtraType.none, 0, WicketType.none, 0.68, 0.68),
        (4, ExtraType.none, 0, WicketType.none, 0.89, 0.28),
        (2, ExtraType.none, 0, WicketType.none, 0.32, 0.38),
        (0, ExtraType.none, 0, WicketType.bowled, null, null),
        (4, ExtraType.none, 0, WicketType.none, 0.79, 0.54),
      ],
    );

    _addCompletedMatchInnings(
      innings: innings,
      events: events,
      match: doneMatch3,
      batFirst: t5,
      bowlFirst: t6,
      firstInningsScoreScript: const [
        (4, ExtraType.none, 0, WicketType.none, 0.82, 0.46),
        (4, ExtraType.none, 0, WicketType.none, 0.15, 0.52),
        (6, ExtraType.none, 0, WicketType.none, 0.89, 0.22),
        (2, ExtraType.none, 0, WicketType.none, 0.34, 0.64),
        (4, ExtraType.none, 0, WicketType.none, 0.85, 0.38),
        (4, ExtraType.none, 0, WicketType.none, 0.18, 0.60),
        (6, ExtraType.none, 0, WicketType.none, 0.91, 0.31),
        (4, ExtraType.none, 0, WicketType.none, 0.14, 0.42),
        (6, ExtraType.none, 0, WicketType.none, 0.87, 0.25),
        (2, ExtraType.none, 0, WicketType.none, 0.30, 0.72),
        (4, ExtraType.none, 0, WicketType.none, 0.84, 0.54),
        (2, ExtraType.none, 0, WicketType.none, 0.66, 0.30),
      ],
      secondInningsScoreScript: const [
        (6, ExtraType.none, 0, WicketType.none, 0.16, 0.22),
        (6, ExtraType.none, 0, WicketType.none, 0.88, 0.20),
        (4, ExtraType.none, 0, WicketType.none, 0.83, 0.46),
        (4, ExtraType.none, 0, WicketType.none, 0.12, 0.58),
        (6, ExtraType.none, 0, WicketType.none, 0.90, 0.32),
        (6, ExtraType.none, 0, WicketType.none, 0.18, 0.28),
        (4, ExtraType.none, 0, WicketType.none, 0.85, 0.55),
        (6, ExtraType.none, 0, WicketType.none, 0.92, 0.26),
        (4, ExtraType.none, 0, WicketType.none, 0.15, 0.48),
        (4, ExtraType.none, 0, WicketType.none, 0.86, 0.40),
      ],
    );

    // Fix live match target to match actual inn1 total + 1 (74)
    final updatedLiveMatch = liveMatch.copyWith(targetRuns: 74);

    return CricPulseDataBundle(
      teams: teams,
      tournaments: [tour1, tour2],
      matches: [
        updatedLiveMatch,
        upcomingTurf,
        upcomingMatch2,
        doneMatch1,
        doneMatch2,
        doneMatch3,
      ],
      innings: innings,
      ballEvents: events,
    );
  }

  static void _addCompletedMatchInnings({
    required List<InningsRecord> innings,
    required List<BallEvent> events,
    required CricketMatch match,
    required Team batFirst,
    required Team bowlFirst,
    required List<(int, ExtraType, int, WicketType, double?, double?)> firstInningsScoreScript,
    required List<(int, ExtraType, int, WicketType, double?, double?)> secondInningsScoreScript,
  }) {
    final inn1 = InningsRecord(
      id: '${match.id}-inn1',
      matchId: match.id,
      inningsNumber: 1,
      battingTeamId: batFirst.id,
      bowlingTeamId: bowlFirst.id,
      status: InningsStatus.completed,
      maxBalls: 30,
      openingStrikerId: batFirst.players[0].id,
      openingNonStrikerId: batFirst.players[1].id,
      openingBowlerId: bowlFirst.players[4].id,
    );
    final inn2 = InningsRecord(
      id: '${match.id}-inn2',
      matchId: match.id,
      inningsNumber: 2,
      battingTeamId: bowlFirst.id,
      bowlingTeamId: batFirst.id,
      status: InningsStatus.completed,
      maxBalls: 30,
      targetRuns: match.targetRuns,
      openingStrikerId: bowlFirst.players[0].id,
      openingNonStrikerId: bowlFirst.players[1].id,
      openingBowlerId: batFirst.players[4].id,
    );
    innings.addAll([inn1, inn2]);
    events.addAll(_simulateScriptedInnings(
      inningsId: inn1.id,
      matchId: match.id,
      batters: batFirst.players,
      bowlers: [bowlFirst.players[4], bowlFirst.players[5], bowlFirst.players[3]],
      script: firstInningsScoreScript,
    ));
    events.addAll(_simulateScriptedInnings(
      inningsId: inn2.id,
      matchId: match.id,
      batters: bowlFirst.players,
      bowlers: [batFirst.players[4], batFirst.players[5], batFirst.players[3]],
      script: secondInningsScoreScript,
    ));
  }

  static List<BallEvent> _simulateScriptedInnings({
    required String inningsId,
    required String matchId,
    required List<Player> batters,
    required List<Player> bowlers,
    required List<(int, ExtraType, int, WicketType, double?, double?)> script,
  }) {
    final result = <BallEvent>[];
    var strikerIdx = 0;
    var nonStrikerIdx = 1;
    var nextBatIdx = 2;
    var legalCount = 0;
    var freeHit = false;
    var seq = 1;

    for (final step in script) {
      final (runs, extra, extraRuns, wicket, wwX, wwY) = step;
      final over = legalCount ~/ 6;
      final bowler = bowlers[over % bowlers.length];
      final striker = batters[strikerIdx % batters.length];
      final nonStriker = batters[nonStrikerIdx % batters.length];
      final isLegal = extra != ExtraType.wide && extra != ExtraType.noBall;
      final displayBall = isLegal ? (legalCount % 6) + 1 : (legalCount % 6);
      final newBatId = wicket.isDismissal && nextBatIdx < batters.length
          ? batters[nextBatIdx].id
          : null;

      var ev = BallEvent(
        eventUuid: _uuid.v4(),
        inningsId: inningsId,
        matchId: matchId,
        sequenceNo: seq,
        overNumber: over,
        ballInOver: displayBall == 0 ? 1 : displayBall,
        isLegalDelivery: isLegal,
        strikerId: striker.id,
        nonStrikerId: nonStriker.id,
        bowlerId: bowler.id,
        runsOffBat: extra == ExtraType.wide ? 0 : runs,
        extraType: extra,
        extraRuns: extraRuns,
        wicketType: wicket,
        dismissedPlayerId: wicket.isDismissal ? striker.id : null,
        fielderId: wicket == WicketType.caught ? bowlers[(over + 1) % bowlers.length].id : null,
        newBatterId: newBatId,
        wagonWheelX: wwX,
        wagonWheelY: wwY,
        pitchMapX: wwX != null ? (0.35 + (seq % 5) * 0.08).clamp(0.1, 0.9) : null,
        pitchMapY: wwY != null ? (0.20 + (seq % 6) * 0.11).clamp(0.1, 0.9) : null,
        isFreeHit: freeHit,
        isNoBallFoot: extra == ExtraType.noBall,
        clientCreatedAt: DateTime(2026, 12, 29, 15, over, seq),
        syncStatus: SyncStatus.synced,
      );
      ev = ev.copyWith(
        commentary: CommentaryGenerator.describe(
          event: ev,
          bowlerName: bowler.shortName,
          strikerName: striker.shortName,
          dismissedName: wicket.isDismissal ? striker.shortName : null,
        ),
      );
      result.add(ev);
      seq++;

      if (extra == ExtraType.noBall) {
        freeHit = true;
      } else if (isLegal) {
        freeHit = false;
      }

      final swapBasis = extra == ExtraType.wide ? (extraRuns - 1) : (extra == ExtraType.legBye || extra == ExtraType.bye ? extraRuns : runs);
      if (swapBasis.isOdd) {
        final tmp = strikerIdx;
        strikerIdx = nonStrikerIdx;
        nonStrikerIdx = tmp;
      }

      if (wicket.isDismissal && nextBatIdx < batters.length) {
        strikerIdx = nextBatIdx;
        nextBatIdx++;
      }

      if (isLegal) {
        legalCount++;
        if (legalCount % 6 == 0) {
          final tmp = strikerIdx;
          strikerIdx = nonStrikerIdx;
          nonStrikerIdx = tmp;
        }
      }
    }
    return result;
  }

  static List<Team> _buildTeams() {
    Player mk(String id, String teamId, String name, int no, PlayerRole role,
            {bool cap = false, bool wk = false, String bowl = 'Right-arm Medium', String color = '#10B981'}) =>
        Player(
          id: id,
          teamId: teamId,
          fullName: name,
          jerseyNumber: no,
          role: role,
          isCaptain: cap,
          isWicketKeeper: wk,
          bowlingStyle: bowl,
          avatarColor: color,
        );

    return [
      Team(
        id: 'team-mvr',
        name: 'Maverick XI',
        shortName: 'MVR',
        city: 'Mumbai',
        primaryColor: '#0EA5E9',
        secondaryColor: '#0369A1',
        players: [
          mk('mvr-1', 'team-mvr', 'Aarav Sharma', 7, PlayerRole.batter, cap: true, color: '#0EA5E9'),
          mk('mvr-2', 'team-mvr', 'Rohan Kulkarni', 18, PlayerRole.wicketKeeper, wk: true, color: '#0EA5E9'),
          mk('mvr-3', 'team-mvr', 'Vikram Deshmukh', 45, PlayerRole.batter, color: '#0EA5E9'),
          mk('mvr-4', 'team-mvr', 'Kabir Mehta', 12, PlayerRole.allRounder, bowl: 'Right-arm Offbreak', color: '#0EA5E9'),
          mk('mvr-5', 'team-mvr', 'Arjun Rao', 93, PlayerRole.bowler, bowl: 'Right-arm Fast', color: '#0EA5E9'),
          mk('mvr-6', 'team-mvr', 'Siddharth Joshi', 24, PlayerRole.bowler, bowl: 'Left-arm Orthodox', color: '#0EA5E9'),
          mk('mvr-7', 'team-mvr', 'Dev Patel', 33, PlayerRole.allRounder, color: '#0EA5E9'),
          mk('mvr-8', 'team-mvr', 'Nikhil Verma', 99, PlayerRole.bowler, bowl: 'Right-arm Medium', color: '#0EA5E9'),
        ],
      ),
      Team(
        id: 'team-ryd',
        name: 'Royal Strikers',
        shortName: 'RYD',
        city: 'Bengaluru',
        primaryColor: '#10B981',
        secondaryColor: '#047857',
        players: [
          mk('ryd-1', 'team-ryd', 'Ishaan Nair', 10, PlayerRole.batter, cap: true, color: '#10B981'),
          mk('ryd-2', 'team-ryd', 'Pranav Reddy', 5, PlayerRole.allRounder, color: '#10B981'),
          mk('ryd-3', 'team-ryd', 'Karthik Gowda', 17, PlayerRole.wicketKeeper, wk: true, color: '#10B981'),
          mk('ryd-4', 'team-ryd', 'Zaid Khan', 21, PlayerRole.allRounder, bowl: 'Left-arm Fast', color: '#10B981'),
          mk('ryd-5', 'team-ryd', 'Varun Menon', 63, PlayerRole.bowler, bowl: 'Right-arm Legbreak', color: '#10B981'),
          mk('ryd-6', 'team-ryd', 'Aditya Kapoor', 14, PlayerRole.bowler, bowl: 'Right-arm Fast', color: '#10B981'),
          mk('ryd-7', 'team-ryd', 'Tarun Shetty', 29, PlayerRole.batter, color: '#10B981'),
          mk('ryd-8', 'team-ryd', 'Manav Bhat', 88, PlayerRole.bowler, color: '#10B981'),
        ],
      ),
      Team(
        id: 'team-str',
        name: 'Storm Chasers',
        shortName: 'STR',
        city: 'Chennai',
        primaryColor: '#F59E0B',
        secondaryColor: '#B45309',
        players: [
          mk('str-1', 'team-str', 'Kiran Nair', 9, PlayerRole.batter, cap: true, color: '#F59E0B'),
          mk('str-2', 'team-str', 'Surya Krishnan', 11, PlayerRole.allRounder, color: '#F59E0B'),
          mk('str-3', 'team-str', 'Bala Murugan', 22, PlayerRole.wicketKeeper, wk: true, color: '#F59E0B'),
          mk('str-4', 'team-str', 'Harish Kumar', 31, PlayerRole.allRounder, color: '#F59E0B'),
          mk('str-5', 'team-str', 'Deepak Raj', 44, PlayerRole.bowler, bowl: 'Right-arm Fast', color: '#F59E0B'),
          mk('str-6', 'team-str', 'Ashwin Rao', 99, PlayerRole.bowler, bowl: 'Right-arm Offbreak', color: '#F59E0B'),
          mk('str-7', 'team-str', 'Vignesh S', 19, PlayerRole.batter, color: '#F59E0B'),
        ],
      ),
      Team(
        id: 'team-kng',
        name: 'Apex Knights',
        shortName: 'KNG',
        city: 'Delhi',
        primaryColor: '#8B5CF6',
        secondaryColor: '#6D28D9',
        players: [
          mk('kng-1', 'team-kng', 'Dhruv Verma', 3, PlayerRole.batter, cap: true, color: '#8B5CF6'),
          mk('kng-2', 'team-kng', 'Rishabh Gill', 16, PlayerRole.wicketKeeper, wk: true, color: '#8B5CF6'),
          mk('kng-3', 'team-kng', 'Yash Chopra', 27, PlayerRole.allRounder, color: '#8B5CF6'),
          mk('kng-4', 'team-kng', 'Ankit Malik', 41, PlayerRole.allRounder, color: '#8B5CF6'),
          mk('kng-5', 'team-kng', 'Mohit Rana', 52, PlayerRole.bowler, bowl: 'Right-arm Fast', color: '#8B5CF6'),
          mk('kng-6', 'team-kng', 'Sameer Sethi', 66, PlayerRole.bowler, bowl: 'Left-arm Spin', color: '#8B5CF6'),
          mk('kng-7', 'team-kng', 'Gaurav Pant', 77, PlayerRole.batter, color: '#8B5CF6'),
        ],
      ),
      Team(
        id: 'team-phx',
        name: 'Phoenix Rising',
        shortName: 'PHX',
        city: 'Hyderabad',
        primaryColor: '#EF4444',
        secondaryColor: '#B91C1C',
        players: [
          mk('phx-1', 'team-phx', 'Samarth Iyer', 8, PlayerRole.batter, cap: true, color: '#EF4444'),
          mk('phx-2', 'team-phx', 'Tejas Varma', 13, PlayerRole.allRounder, color: '#EF4444'),
          mk('phx-3', 'team-phx', 'Raghav Rao', 25, PlayerRole.wicketKeeper, wk: true, color: '#EF4444'),
          mk('phx-4', 'team-phx', 'Farhan Ali', 36, PlayerRole.allRounder, color: '#EF4444'),
          mk('phx-5', 'team-phx', 'Naveen Kumar', 49, PlayerRole.bowler, bowl: 'Right-arm Medium', color: '#EF4444'),
          mk('phx-6', 'team-phx', 'Sandeep Singh', 61, PlayerRole.bowler, bowl: 'Left-arm Fast', color: '#EF4444'),
          mk('phx-7', 'team-phx', 'Chaitanya P', 72, PlayerRole.batter, color: '#EF4444'),
        ],
      ),
      Team(
        id: 'team-tit',
        name: 'Coastal Titans',
        shortName: 'TIT',
        city: 'Kochi',
        primaryColor: '#06B6D4',
        secondaryColor: '#0E7490',
        players: [
          mk('tit-1', 'team-tit', 'Nithin Menon', 4, PlayerRole.batter, cap: true, color: '#06B6D4'),
          mk('tit-2', 'team-tit', 'Akhil Joseph', 15, PlayerRole.wicketKeeper, wk: true, color: '#06B6D4'),
          mk('tit-3', 'team-tit', 'Rahul Das', 23, PlayerRole.allRounder, color: '#06B6D4'),
          mk('tit-4', 'team-tit', 'Vishnu Nair', 37, PlayerRole.allRounder, color: '#06B6D4'),
          mk('tit-5', 'team-tit', 'Sanju Thomas', 48, PlayerRole.bowler, bowl: 'Right-arm Fast', color: '#06B6D4'),
          mk('tit-6', 'team-tit', 'Arvind Pillai', 59, PlayerRole.bowler, bowl: 'Right-arm Legbreak', color: '#06B6D4'),
          mk('tit-7', 'team-tit', 'Jithin George', 81, PlayerRole.batter, color: '#06B6D4'),
        ],
      ),
    ];
  }
}
