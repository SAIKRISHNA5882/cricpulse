import 'package:cricpulse/domain/engines/fixture_generator.dart';
import 'package:cricpulse/domain/engines/nrr_calculator.dart';
import 'package:cricpulse/domain/engines/scorecard_projector.dart';
import 'package:cricpulse/domain/engines/tournament_calculator.dart';
import 'package:cricpulse/domain/models/ball_event.dart';
import 'package:cricpulse/domain/models/match_models.dart';
import 'package:cricpulse/domain/models/match_rules_config.dart';
import 'package:cricpulse/domain/models/team_player.dart';
import 'package:cricpulse/domain/models/tournament_models.dart';
import 'package:flutter_test/flutter_test.dart';

BallEvent _ball({
  required int seq,
  String inningsId = 'inn-1',
  String matchId = 'm-1',
  int over = 0,
  int ball = 1,
  bool legal = true,
  String striker = 'p1',
  String nonStriker = 'p2',
  String bowler = 'b1',
  int runs = 0,
  ExtraType extra = ExtraType.none,
  int extraRuns = 0,
  WicketType wicket = WicketType.none,
  String? dismissed,
  String? fielder,
  String? newBatter,
  bool isFreeHit = false,
  bool isNoBallFoot = false,
  bool isSwap = false,
  bool isRetireReturn = false,
  bool penaltyToBatting = true,
  double? wwX,
  double? wwY,
}) {
  return BallEvent(
    eventUuid: 'ev-$seq',
    inningsId: inningsId,
    matchId: matchId,
    sequenceNo: seq,
    overNumber: over,
    ballInOver: ball,
    isLegalDelivery: legal,
    strikerId: striker,
    nonStrikerId: nonStriker,
    bowlerId: bowler,
    runsOffBat: runs,
    extraType: extra,
    extraRuns: extraRuns,
    penaltyToBatting: penaltyToBatting,
    wicketType: wicket,
    dismissedPlayerId: dismissed,
    fielderId: fielder,
    newBatterId: newBatter,
    isFreeHit: isFreeHit,
    isNoBallFoot: isNoBallFoot,
    isManualStrikeSwap: isSwap,
    isRetireReturn: isRetireReturn,
    wagonWheelX: wwX,
    wagonWheelY: wwY,
    clientCreatedAt: DateTime(2026, 12, 29, 10, 0, seq),
  );
}

InningsRecord _innings({
  String id = 'inn-1',
  int maxBalls = 120,
  int? targetRuns,
  bool isDeclared = false,
}) =>
    InningsRecord(
      id: id,
      matchId: 'm-1',
      inningsNumber: targetRuns == null ? 1 : 2,
      battingTeamId: 't1',
      bowlingTeamId: 't2',
      maxBalls: maxBalls,
      targetRuns: targetRuns,
      isDeclared: isDeclared,
      openingStrikerId: 'p1',
      openingNonStrikerId: 'p2',
      openingBowlerId: 'b1',
    );

List<Team> _makeTeams(int count) {
  return List.generate(
    count,
    (i) => Team(
      id: 't${i + 1}',
      name: 'Team ${i + 1}',
      shortName: 'T${i + 1}',
      players: [
        Player(id: 't${i + 1}_p1', teamId: 't${i + 1}', fullName: 'Player ${i + 1}A'),
        Player(id: 't${i + 1}_p2', teamId: 't${i + 1}', fullName: 'Player ${i + 1}B'),
      ],
    ),
  );
}

void main() {
  group('ScorecardProjector — Core Ball-by-Ball & Edge Cases', () {
    test('1. Basic runs, boundaries, strike rotation, and CRR', () {
      final events = [
        _ball(seq: 1, runs: 4, wwX: 0.85, wwY: 0.55),
        _ball(seq: 2, runs: 1), // odd -> rotates strike to p2
        _ball(seq: 3, striker: 'p2', nonStriker: 'p1', runs: 6),
        _ball(seq: 4, striker: 'p2', nonStriker: 'p1', runs: 0),
        _ball(seq: 5, striker: 'p2', nonStriker: 'p1', runs: 2),
        _ball(seq: 6, striker: 'p2', nonStriker: 'p1', runs: 1), // odd + end of over -> double swap -> p2 on strike
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 14);
      expect(snap.wickets, 0);
      expect(snap.legalBalls, 6);
      expect(snap.currentRunRate, closeTo(14.0, 0.001));
      expect(snap.batterLine('p1')!.runs, 5);
      expect(snap.batterLine('p1')!.fours, 1);
      expect(snap.batterLine('p2')!.runs, 9);
      expect(snap.batterLine('p2')!.sixes, 1);
      expect(snap.strikerId, 'p2');
      expect(snap.needsNewBowler, isTrue);
      expect(snap.overSummaries.length, 1);
      expect(snap.overSummaries.first.runs, 14);
      expect(snap.wagonShots.length, 1);
    });

    test('2. Wides + extra runs rotate strike without consuming legal ball', () {
      final events = [
        _ball(seq: 1, legal: false, extra: ExtraType.wide, extraRuns: 1),
        _ball(seq: 2, legal: false, extra: ExtraType.wide, extraRuns: 2), // 1 wide + 1 run -> swap!
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 3);
      expect(snap.legalBalls, 0);
      expect(snap.extras.wides, 3);
      expect(snap.strikerId, 'p2');
      expect(snap.batterLine('p1')!.balls, 0);
      expect(snap.bowlerLine('b1')!.runsConceded, 3);
      expect(snap.bowlerLine('b1')!.wides, 2);
    });

    test('3. Wide + byes combo counts 5 wides and does not charge batter balls', () {
      final events = [
        _ball(seq: 1, legal: false, extra: ExtraType.wide, extraRuns: 5),
        _ball(seq: 2, legal: true, extra: ExtraType.bye, extraRuns: 4),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 9);
      expect(snap.extras.wides, 5);
      expect(snap.extras.byes, 4);
      expect(snap.legalBalls, 1);
      expect(snap.bowlerLine('b1')!.runsConceded, 5); // byes excluded!
      expect(snap.batterLine('p1')!.balls, 1); // only bye counts as ball faced
    });

    test('4. No-ball triggers Free Hit and persists across subsequent wide', () {
      final events = [
        _ball(seq: 1, legal: false, extra: ExtraType.noBall, extraRuns: 1, runs: 4, isNoBallFoot: true),
        _ball(seq: 2, legal: false, extra: ExtraType.wide, extraRuns: 1),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 6);
      expect(snap.legalBalls, 0);
      expect(snap.isFreeHitActive, isTrue);
      expect(snap.batterLine('p1')!.runs, 4);
      expect(snap.batterLine('p1')!.fours, 1);
      expect(snap.bowlerLine('b1')!.runsConceded, 6);
    });

    test('5. Caught/Bowled ignored on Free Hit, Run-Out STILL counts on Free Hit', () {
      final events = [
        _ball(seq: 1, legal: false, extra: ExtraType.noBall, extraRuns: 1, isNoBallFoot: true),
        // Caught attempt on free hit -> ignored!
        _ball(seq: 2, legal: true, wicket: WicketType.caught, dismissed: 'p1', fielder: 'f1'),
        // Another no-ball -> free hit again
        _ball(seq: 3, legal: false, extra: ExtraType.noBall, extraRuns: 1),
        // Run out on free hit -> VALID dismissal, no bowler credit!
        _ball(
          seq: 4,
          legal: true,
          runs: 1,
          wicket: WicketType.runOut,
          dismissed: 'p2',
          fielder: 'f2',
          newBatter: 'p3',
        ),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.wickets, 1);
      expect(snap.batterLine('p1')!.isOut, isFalse);
      expect(snap.batterLine('p2')!.isOut, isTrue);
      expect(snap.bowlerLine('b1')!.wickets, 0);
      expect(snap.totalRuns, 3);
      expect(snap.fallOfWickets.first.dismissedPlayerId, 'p2');
    });

    test('6. No-ball + Run-out in same delivery credits runs & wicket, not bowler', () {
      final events = [
        _ball(
          seq: 1,
          legal: false,
          extra: ExtraType.noBall,
          extraRuns: 1,
          runs: 1,
          wicket: WicketType.runOut,
          dismissed: 'p2',
          fielder: 'f1',
          newBatter: 'p3',
        ),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 2);
      expect(snap.legalBalls, 0);
      expect(snap.wickets, 1);
      expect(snap.bowlerLine('b1')!.wickets, 0);
      expect(snap.bowlerLine('b1')!.runsConceded, 2);
      expect(snap.isFreeHitActive, isTrue);
    });

    test('7. FreeHitRule.footNoBallsOnly only triggers free hit on foot no-ball', () {
      final boxRules = MatchRulesConfig.boxTurf();
      final waistNoBall = [
        _ball(seq: 1, legal: false, extra: ExtraType.noBall, extraRuns: 1, isNoBallFoot: false),
      ];
      final footNoBall = [
        _ball(seq: 1, legal: false, extra: ExtraType.noBall, extraRuns: 1, isNoBallFoot: true),
      ];

      expect(
        ScorecardProjector.project(innings: _innings(), rules: boxRules, events: waistNoBall)
            .isFreeHitActive,
        isFalse,
      );
      expect(
        ScorecardProjector.project(innings: _innings(), rules: boxRules, events: footNoBall)
            .isFreeHitActive,
        isTrue,
      );
    });

    test('8. Maiden over tracked accurately even with leg-byes/byes', () {
      final events = [
        _ball(seq: 1, runs: 0),
        _ball(seq: 2, extra: ExtraType.bye, extraRuns: 2),
        _ball(seq: 3, extra: ExtraType.legBye, extraRuns: 1),
        _ball(seq: 4, runs: 0),
        _ball(seq: 5, runs: 0),
        _ball(seq: 6, runs: 0),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 3);
      expect(snap.bowlerLine('b1')!.maidens, 1);
      expect(snap.bowlerLine('b1')!.runsConceded, 0);
    });

    test('9. Wide in an otherwise dot over prevents maiden over credit', () {
      final events = [
        _ball(seq: 1, runs: 0),
        _ball(seq: 2, legal: false, extra: ExtraType.wide, extraRuns: 1),
        _ball(seq: 3, runs: 0),
        _ball(seq: 4, runs: 0),
        _ball(seq: 5, runs: 0),
        _ball(seq: 6, runs: 0),
        _ball(seq: 7, runs: 0),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.bowlerLine('b1')!.maidens, 0);
      expect(snap.bowlerLine('b1')!.runsConceded, 1);
    });

    test('10. One-tap Undo marks event superseded and replays state deterministically', () {
      final events = [
        _ball(seq: 1, runs: 4),
        _ball(seq: 2, wicket: WicketType.bowled, dismissed: 'p1', newBatter: 'p3'),
      ];
      final undone = ScorecardProjector.undoLastEvent(events, 'inn-1');
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: undone,
      );

      expect(snap.totalRuns, 4);
      expect(snap.wickets, 0);
      expect(snap.legalBalls, 1);
      expect(snap.batterLine('p1')!.isOut, isFalse);
      expect(undone.last.isSuperseded, isTrue);
    });

    test('11. Edit Past Ball supersedes old delivery and replays downstream totals', () {
      final events = [
        _ball(seq: 1, runs: 1),
        _ball(seq: 2, striker: 'p2', nonStriker: 'p1', runs: 4),
      ];
      final edited = ScorecardProjector.replaceEvent(
        events: events,
        targetEventUuid: 'ev-1',
        replacement: _ball(seq: 1, runs: 6).copyWith(eventUuid: 'ev-1-edit'),
      );
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: edited,
      );

      expect(snap.totalRuns, 10); // 6 + 4 instead of 1 + 4
      expect(snap.batterLine('p1')!.sixes, 1);
      expect(snap.strikerId, 'p1'); // 6 is even so strike stayed with p1!
    });

    test('12. Manual strike swap control event flips striker without adding ball', () {
      final events = [
        _ball(seq: 1, runs: 0),
        _ball(seq: 2, isSwap: true, legal: false),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.legalBalls, 1);
      expect(snap.strikerId, 'p2');
      expect(snap.nonStrikerId, 'p1');
    });

    test('13. Retire Hurt does not lose a wicket and batter can return later', () {
      final events = [
        _ball(seq: 1, runs: 4),
        _ball(seq: 2, legal: true, wicket: WicketType.retiredHurt, dismissed: 'p1', newBatter: 'p3'),
        _ball(seq: 3, striker: 'p3', nonStriker: 'p2', wicket: WicketType.bowled, dismissed: 'p3'),
        _ball(seq: 4, isRetireReturn: true, striker: 'p1', newBatter: 'p1', legal: false),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.wickets, 1); // only p3 bowed!
      expect(snap.retiredHurtIds, isEmpty);
      expect(snap.batterLine('p1')!.isRetiredHurt, isFalse);
      expect(snap.batterLine('p1')!.isAtCrease, isTrue);
    });

    test('14. Penalty runs add to team score without consuming ball or charging bowler', () {
      final events = [
        _ball(seq: 1, legal: false, extra: ExtraType.penalty, extraRuns: 5),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.totalRuns, 5);
      expect(snap.extras.penalties, 5);
      expect(snap.legalBalls, 0);
      expect(snap.bowlerLine('b1')!.runsConceded, 0);
    });

    test('15. Box/Turf Last-Man Batting allows surviving batter to bat alone', () {
      final box = MatchRulesConfig.boxTurf(overs: 6, players: 6, lastManStanding: true);
      final events = [
        for (var i = 1; i <= 5; i++)
          _ball(
            seq: i,
            wicket: WicketType.bowled,
            dismissed: 'p$i',
            newBatter: i < 5 ? 'p${i + 2}' : null,
          ),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(maxBalls: 36),
        rules: box,
        events: events,
      );

      expect(snap.wickets, 5);
      expect(snap.isAllOut, isFalse); // last man stands!
      expect(snap.isInningsComplete, isFalse);
      expect(snap.nonStrikerId, isNull);
    });

    test('16. Super Over ends on 2 wickets', () {
      final superRules = MatchRulesConfig.superOver();
      final events = [
        _ball(seq: 1, wicket: WicketType.caught, dismissed: 'p1', newBatter: 'p3'),
        _ball(seq: 2, striker: 'p3', wicket: WicketType.bowled, dismissed: 'p3'),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(maxBalls: 6),
        rules: superRules,
        events: events,
      );

      expect(snap.wickets, 2);
      expect(snap.isAllOut, isTrue);
      expect(snap.isInningsComplete, isTrue);
    });

    test('17. DLS Revised Target and Overs recalculate Required Run Rate cleanly', () {
      final events = [
        for (var i = 1; i <= 6; i++) _ball(seq: i, runs: 2),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(maxBalls: 120, targetRuns: 180),
        rules: MatchRulesConfig.t20(),
        events: events,
        revisedTargetRuns: 72,
        revisedOversBalls: 36, // 6 overs
      );

      expect(snap.totalRuns, 12);
      expect(snap.targetRuns, 72);
      expect(snap.runsNeeded, 60);
      expect(snap.ballsRemaining, 30); // 5 overs left
      expect(snap.requiredRunRate, closeTo(12.0, 0.001));
    });

    test('18. Target achieved immediately finishes 2nd innings', () {
      final events = [
        _ball(seq: 1, runs: 6),
        _ball(seq: 2, runs: 6),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(maxBalls: 6, targetRuns: 11),
        rules: MatchRulesConfig.superOver(),
        events: events,
      );

      expect(snap.targetAchieved, isTrue);
      expect(snap.isInningsComplete, isTrue);
    });

    test('19. Partnerships & Fall of Wickets track accurately', () {
      final events = [
        _ball(seq: 1, runs: 4),
        _ball(seq: 2, runs: 2),
        _ball(seq: 3, wicket: WicketType.lbw, dismissed: 'p1', newBatter: 'p3'),
        _ball(seq: 4, striker: 'p3', runs: 6),
      ];
      final snap = ScorecardProjector.project(
        innings: _innings(),
        rules: MatchRulesConfig.t20(),
        events: events,
      );

      expect(snap.fallOfWickets.length, 1);
      expect(snap.fallOfWickets.first.runsAtFall, 6);
      expect(snap.partnerships.length, 2);
      expect(snap.partnerships[0].runs, 6);
      expect(snap.partnerships[1].runs, 6);
      expect(snap.partnerships[1].isCurrent, isTrue);
    });

    test('20. MatchRulesConfig JSON serialization round-trips all presets', () {
      for (final preset in MatchPresetType.values) {
        final original = MatchRulesConfig.fromPreset(preset);
        final decoded = MatchRulesConfig.fromJson(original.toJson());
        expect(decoded, equals(original));
      }
    });
  });

  group('NRRCalculator — ICC Rules', () {
    test('21. All-out team uses FULL quota of overs for NRR', () {
      // All out for 100 in 12.3 overs (75 balls) of a 20-over (120 ball) match
      final adj = NRRCalculator.adjustedBallsForNRR(
        actualLegalBalls: 75,
        maxQuotaBalls: 120,
        isAllOut: true,
      );
      expect(adj, 120);

      // Chasing team scores 101 in 10 overs (60 balls) -> NRR diff
      final loserNrr = NRRCalculator.calculateNRR(
        runsFor: 100,
        ballsFor: adj, // 20 overs -> 5.00
        runsAgainst: 101,
        ballsAgainst: 60, // 10 overs -> 10.10
      );
      expect(loserNrr, closeTo(-5.10, 0.001));
    });

    test('22. Full Tournament Standings sorts by Points then NRR', () {
      final teams = _makeTeams(2);
      final tournament = Tournament(
        id: 'tour-1',
        name: 'Cup',
        format: TournamentFormat.league,
        rulesConfig: MatchRulesConfig.superOver(),
        startDate: DateTime(2026, 12, 29),
        teamIds: ['t1', 't2'],
      );
      final match = CricketMatch(
        id: 'm-1',
        tournamentId: 'tour-1',
        title: 'T1 vs T2',
        teamAId: 't1',
        teamBId: 't2',
        rulesConfig: MatchRulesConfig.superOver(),
        status: MatchStatus.completed,
        winnerTeamId: 't1',
        scheduledAt: DateTime(2026, 12, 29),
      );
      final inn1 = InningsRecord(
        id: 'i1', matchId: 'm-1', inningsNumber: 1, battingTeamId: 't1', bowlingTeamId: 't2', maxBalls: 6,
      );
      final inn2 = InningsRecord(
        id: 'i2', matchId: 'm-1', inningsNumber: 2, battingTeamId: 't2', bowlingTeamId: 't1', maxBalls: 6, targetRuns: 13,
      );
      final evs = [
        _ball(seq: 1, inningsId: 'i1', runs: 6, striker: 't1_p1', nonStriker: 't1_p2', bowler: 't2_p1'),
        _ball(seq: 2, inningsId: 'i1', runs: 6, striker: 't1_p1', nonStriker: 't1_p2', bowler: 't2_p1'),
        _ball(seq: 1, inningsId: 'i2', runs: 2, striker: 't2_p1', nonStriker: 't2_p2', bowler: 't1_p1'),
        _ball(seq: 2, inningsId: 'i2', wicket: WicketType.bowled, dismissed: 't2_p1', striker: 't2_p1', nonStriker: 't2_p2', bowler: 't1_p1'),
        _ball(seq: 3, inningsId: 'i2', wicket: WicketType.bowled, dismissed: 't2_p2', striker: 't2_p2', nonStriker: 't2_p2', bowler: 't1_p1'),
      ];

      final rows = NRRCalculator.computeStandings(
        tournament: tournament,
        teams: teams,
        matches: [match],
        allInnings: [inn1, inn2],
        allEvents: evs,
      );
      expect(rows.first.teamId, 't1');
      expect(rows.first.points, 2);
      expect(rows.first.nrr, greaterThan(0));
      expect(rows.last.ballsFor, 6); // all out in 3 balls -> full 6-ball quota!
    });
  });

  group('FixtureGenerator & TournamentStatsCalculator', () {
    test('23. Round-Robin handles odd team count (5 teams -> 10 unique fixtures)', () {
      final teams = _makeTeams(5);
      final fixtures = FixtureGenerator.generate(
        tournamentId: 'tour-1',
        format: TournamentFormat.league,
        teams: teams,
        rulesConfig: MatchRulesConfig.t20(),
        startDate: DateTime(2026, 12, 29),
      );
      expect(fixtures.length, 10); // C(5,2)
      final uniquePairs = fixtures.map((m) {
        final pair = [m.teamAId, m.teamBId]..sort();
        return '${pair[0]}-${pair[1]}';
      }).toSet();
      expect(uniquePairs.length, 10);
    });

    test('24. Group + Knockout splits evenly into Group A and Group B', () {
      final teams = _makeTeams(6);
      final fixtures = FixtureGenerator.generate(
        tournamentId: 'tour-2',
        format: TournamentFormat.groupKnockout,
        teams: teams,
        rulesConfig: MatchRulesConfig.boxTurf(),
        startDate: DateTime(2026, 12, 29),
      );
      expect(fixtures.where((m) => m.groupName == 'A').length, 3);
      expect(fixtures.where((m) => m.groupName == 'B').length, 3);
    });

    test('25. Orange Cap, Purple Cap, and MVP Leaderboards rank accurately', () {
      final teams = _makeTeams(2);
      final match = CricketMatch(
        id: 'm-1',
        tournamentId: 'tour-1',
        title: 'T1 vs T2',
        teamAId: 't1',
        teamBId: 't2',
        rulesConfig: MatchRulesConfig.t20(),
        status: MatchStatus.completed,
        scheduledAt: DateTime(2026, 12, 29),
      );
      final inn1 = InningsRecord(
        id: 'i1', matchId: 'm-1', inningsNumber: 1, battingTeamId: 't1', bowlingTeamId: 't2',
      );
      final evs = [
        _ball(seq: 1, inningsId: 'i1', runs: 6, striker: 't1_p1', nonStriker: 't1_p2', bowler: 't2_p1'),
        _ball(seq: 2, inningsId: 'i1', runs: 4, striker: 't1_p1', nonStriker: 't1_p2', bowler: 't2_p1'),
        _ball(seq: 3, inningsId: 'i1', wicket: WicketType.caught, dismissed: 't1_p1', fielder: 't2_p2', striker: 't1_p1', nonStriker: 't1_p2', bowler: 't2_p1'),
      ];
      final entries = TournamentStatsCalculator.computeLeaderboards(
        matches: [match],
        innings: [inn1],
        events: evs,
        teams: teams,
        tournamentId: 'tour-1',
      );

      expect(TournamentStatsCalculator.orangeCap(entries).first.playerId, 't1_p1');
      expect(TournamentStatsCalculator.orangeCap(entries).first.runs, 10);
      expect(TournamentStatsCalculator.purpleCap(entries).first.playerId, 't2_p1');
      expect(TournamentStatsCalculator.purpleCap(entries).first.wickets, 1);
      expect(TournamentStatsCalculator.mvpRankings(entries).first.mvpPoints, greaterThan(0));
    });
  });
}
