import 'package:cricpulse/domain/engines/match_awards_calculator.dart';
import 'package:cricpulse/domain/models/ball_event.dart';
import 'package:cricpulse/domain/models/match_models.dart';
import 'package:cricpulse/domain/models/match_rules_config.dart';
import 'package:cricpulse/domain/models/team_player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final teamA = Team(
    id: 'ta',
    name: 'Alpha XI',
    shortName: 'ALP',
    players: const [
      Player(id: 'a1', teamId: 'ta', fullName: 'Ravi Kumar'),
      Player(id: 'a2', teamId: 'ta', fullName: 'Suresh Rao'),
      Player(id: 'a3', teamId: 'ta', fullName: 'Kiran Patel'),
      Player(id: 'a4', teamId: 'ta', fullName: 'Vijay Singh'),
    ],
  );

  final teamB = Team(
    id: 'tb',
    name: 'Bravo CC',
    shortName: 'BRV',
    players: const [
      Player(id: 'b1', teamId: 'tb', fullName: 'Arjun Nair'),
      Player(id: 'b2', teamId: 'tb', fullName: 'Manoj Das'),
      Player(id: 'b3', teamId: 'tb', fullName: 'Deepak Verma'),
      Player(id: 'b4', teamId: 'tb', fullName: 'Naveen Reddy'),
    ],
  );

  BallEvent ev({
    required String id,
    required String inningsId,
    String matchId = 'm1',
    required int seq,
    required int over,
    required int ball,
    required String striker,
    required String nonStriker,
    required String bowler,
    int runs = 0,
    ExtraType extra = ExtraType.none,
    int extraRuns = 0,
    WicketType wicket = WicketType.none,
    String? dismissed,
    String? fielder,
  }) {
    return BallEvent(
      eventUuid: id,
      inningsId: inningsId,
      matchId: matchId,
      sequenceNo: seq,
      overNumber: over,
      ballInOver: ball,
      isLegalDelivery: extra != ExtraType.wide && extra != ExtraType.noBall,
      strikerId: striker,
      nonStrikerId: nonStriker,
      bowlerId: bowler,
      runsOffBat: runs,
      extraType: extra,
      extraRuns: extraRuns,
      wicketType: wicket,
      dismissedPlayerId: dismissed,
      fielderId: fielder,
      clientCreatedAt: DateTime(2026, 12, 30, 10, 0, seq),
    );
  }

  test('computes all 6 post-match awards and player tags accurately', () {
    final match = CricketMatch(
      id: 'm1',
      title: 'ALP vs BRV',
      teamAId: 'ta',
      teamBId: 'tb',
      rulesConfig: MatchRulesConfig.t20().copyWith(oversPerInnings: 2),
      status: MatchStatus.completed,
      winnerTeamId: 'ta',
      scheduledAt: DateTime(2026, 12, 30),
    );
    const inn1 = InningsRecord(
      id: 'i1',
      matchId: 'm1',
      inningsNumber: 1,
      battingTeamId: 'ta',
      bowlingTeamId: 'tb',
      maxBalls: 12,
      openingStrikerId: 'a1',
      openingNonStrikerId: 'a2',
      openingBowlerId: 'b1',
    );
    const inn2 = InningsRecord(
      id: 'i2',
      matchId: 'm1',
      inningsNumber: 2,
      battingTeamId: 'tb',
      bowlingTeamId: 'ta',
      maxBalls: 12,
      targetRuns: 29,
      openingStrikerId: 'b1',
      openingNonStrikerId: 'b2',
      openingBowlerId: 'a3',
    );

    final events = [
      // Innings 1: Ravi scores 12 off 5 (2×6) = SR 240; Suresh scores 16 off 6 (4×4) = SR 266.7
      ev(id: 'e1', inningsId: 'i1', matchId: 'm1', seq: 1, over: 0, ball: 1, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 6),
      ev(id: 'e2', inningsId: 'i1', matchId: 'm1', seq: 2, over: 0, ball: 2, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 6),
      ev(id: 'e3', inningsId: 'i1', matchId: 'm1', seq: 3, over: 0, ball: 3, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 0),
      ev(id: 'e4', inningsId: 'i1', matchId: 'm1', seq: 4, over: 0, ball: 4, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 0),
      ev(id: 'e5', inningsId: 'i1', matchId: 'm1', seq: 5, over: 0, ball: 5, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 0, wicket: WicketType.bowled, dismissed: 'a1'),
      // New batter a3 hits 0 off 1 -> end of over 1
      ev(id: 'e6', inningsId: 'i1', matchId: 'm1', seq: 6, over: 0, ball: 6, striker: 'a3', nonStriker: 'a2', bowler: 'b1', runs: 0),
      // Over 2 bowled by b2: a2 hits 4 fours (16 off 6)
      ev(id: 'e7', inningsId: 'i1', matchId: 'm1', seq: 7, over: 1, ball: 1, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 4),
      ev(id: 'e8', inningsId: 'i1', matchId: 'm1', seq: 8, over: 1, ball: 2, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 4),
      ev(id: 'e9', inningsId: 'i1', matchId: 'm1', seq: 9, over: 1, ball: 3, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 4),
      ev(id: 'e10', inningsId: 'i1', matchId: 'm1', seq: 10, over: 1, ball: 4, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 4),
      ev(id: 'e11', inningsId: 'i1', matchId: 'm1', seq: 11, over: 1, ball: 5, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 0),
      ev(id: 'e12', inningsId: 'i1', matchId: 'm1', seq: 12, over: 1, ball: 6, striker: 'a2', nonStriker: 'a3', bowler: 'b2', runs: 0),

      // Innings 2: a3 bowls brilliantly (2 wkts for 2 runs), a4 takes 1 run-out (not bowler wkt!) + 1 wkt for 0 runs (Wait: avg 0.0)
      ev(id: 'e13', inningsId: 'i2', seq: 1, over: 0, ball: 1, striker: 'b1', nonStriker: 'b2', bowler: 'a3', runs: 2),
      ev(id: 'e14', inningsId: 'i2', seq: 2, over: 0, ball: 2, striker: 'b1', nonStriker: 'b2', bowler: 'a3', runs: 0, wicket: WicketType.caught, dismissed: 'b1', fielder: 'a1'),
      ev(id: 'e15', inningsId: 'i2', seq: 3, over: 0, ball: 3, striker: 'b3', nonStriker: 'b2', bowler: 'a3', runs: 0, wicket: WicketType.bowled, dismissed: 'b3'),
      ev(id: 'e16', inningsId: 'i2', seq: 4, over: 0, ball: 4, striker: 'b4', nonStriker: 'b2', bowler: 'a3', runs: 0),
      ev(id: 'e17', inningsId: 'i2', seq: 5, over: 0, ball: 5, striker: 'b4', nonStriker: 'b2', bowler: 'a3', runs: 0),
      ev(id: 'e18', inningsId: 'i2', seq: 6, over: 0, ball: 6, striker: 'b4', nonStriker: 'b2', bowler: 'a3', runs: 0),
      // Over 2 bowled by a4: concedes 6 runs, 1 run-out by a2 (not credited to a4)
      ev(id: 'e19', inningsId: 'i2', seq: 7, over: 1, ball: 1, striker: 'b2', nonStriker: 'b4', bowler: 'a4', runs: 6),
      ev(id: 'e20', inningsId: 'i2', seq: 8, over: 1, ball: 2, striker: 'b2', nonStriker: 'b4', bowler: 'a4', runs: 0, wicket: WicketType.runOut, dismissed: 'b2', fielder: 'a2'),
    ];

    final summary = MatchAwardsCalculator.compute(
      match: match,
      innings: const [inn1, inn2],
      events: events,
      teams: [teamA, teamB],
    );

    expect(summary.highestRunScorer?.playerId, 'a2'); // 16 runs
    expect(summary.superStriker?.playerId, 'a2'); // SR 266.7 > Ravi's 240
    expect(summary.bestWicketTaker?.playerId, 'a3'); // 2 wickets (a4's run-out NOT counted!)
    expect(summary.bestBowler?.playerId, 'a3'); // 2/2
    expect(summary.bestBowlingAverage?.playerId, 'a3'); // 2 / 2 = 1.00 avg
    expect(summary.mvp?.playerId, 'a3'); // 2 wkts + low econ + dots dominates MVP
    expect(summary.totals.totalRuns, 36);
    expect(summary.totals.totalFours, 4);
    expect(summary.totals.totalSixes, 3);
    expect(summary.tagsForPlayer('a3'), containsAll([
      MatchAwardKind.mvp,
      MatchAwardKind.bestBowler,
      MatchAwardKind.bestWicketTaker,
      MatchAwardKind.bestBowlingAverage,
    ]));
    expect(summary.tagsForPlayer('a2'), containsAll([
      MatchAwardKind.highestRunScorer,
      MatchAwardKind.superStriker,
    ]));
  });

  test('Super Striker ignores 1-ball fluke when another batter qualifies', () {
    final match = CricketMatch(
      id: 'm2',
      title: 'ALP vs BRV',
      teamAId: 'ta',
      teamBId: 'tb',
      rulesConfig: MatchRulesConfig.t20().copyWith(oversPerInnings: 2),
      status: MatchStatus.completed,
      scheduledAt: DateTime(2026, 12, 30),
    );
    const inn1 = InningsRecord(
      id: 'i1',
      matchId: 'm2',
      inningsNumber: 1,
      battingTeamId: 'ta',
      bowlingTeamId: 'tb',
      maxBalls: 12,
      openingStrikerId: 'a1',
      openingNonStrikerId: 'a2',
      openingBowlerId: 'b1',
    );
    final events = [
      // a1 scores 10 off 5 (SR 200) -> qualifies
      ev(id: 'f1', inningsId: 'i1', matchId: 'm2', seq: 1, over: 0, ball: 1, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 2),
      ev(id: 'f2', inningsId: 'i1', matchId: 'm2', seq: 2, over: 0, ball: 2, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 2),
      ev(id: 'f3', inningsId: 'i1', matchId: 'm2', seq: 3, over: 0, ball: 3, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 2),
      ev(id: 'f4', inningsId: 'i1', matchId: 'm2', seq: 4, over: 0, ball: 4, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 2),
      ev(id: 'f5', inningsId: 'i1', matchId: 'm2', seq: 5, over: 0, ball: 5, striker: 'a1', nonStriker: 'a2', bowler: 'b1', runs: 2),
      // a2 hits 1 ball for 6 (SR 600, only 1 ball and < 10 runs) -> ignored!
      ev(id: 'f6', inningsId: 'i1', matchId: 'm2', seq: 6, over: 0, ball: 6, striker: 'a2', nonStriker: 'a1', bowler: 'b1', runs: 6),
    ];

    final summary = MatchAwardsCalculator.compute(
      match: match,
      innings: const [inn1],
      events: events,
      teams: [teamA, teamB],
    );

    expect(summary.superStriker?.playerId, 'a1');
  });

  test('empty match returns safe null awards without divide-by-zero', () {
    final match = CricketMatch(
      id: 'm3',
      title: 'ALP vs BRV',
      teamAId: 'ta',
      teamBId: 'tb',
      rulesConfig: MatchRulesConfig.t20(),
      status: MatchStatus.scheduled,
      scheduledAt: DateTime(2026, 12, 30),
    );

    final summary = MatchAwardsCalculator.compute(
      match: match,
      innings: const [],
      events: const [],
      teams: [teamA, teamB],
    );

    expect(summary.hasAnyAward, isFalse);
    expect(summary.mvp, isNull);
    expect(summary.totals.runRate, 0.0);
  });
}
