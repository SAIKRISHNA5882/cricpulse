import 'package:cricpulse/domain/engines/scorecard_projector.dart';
import 'package:cricpulse/domain/models/ball_event.dart';
import 'package:cricpulse/domain/models/match_models.dart';
import 'package:cricpulse/domain/models/match_rules_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rules = MatchRulesConfig.t20();
  const innings = InningsRecord(
    id: 'inn1',
    matchId: 'm1',
    inningsNumber: 1,
    battingTeamId: 't1',
    bowlingTeamId: 't2',
    maxBalls: 120,
    openingStrikerId: 'b1',
    openingNonStrikerId: 'b2',
    openingBowlerId: 'bw1',
  );

  BallEvent ev({
    required String id,
    required int seq,
    ExtraType extra = ExtraType.none,
    int extraRuns = 0,
    int batRuns = 0,
    WicketType wicket = WicketType.none,
    String? dismissed,
    String? fielder,
    String? newBatter,
    bool isFreeHit = false,
    bool isNoBallFoot = true,
  }) {
    return BallEvent(
      eventUuid: id,
      inningsId: 'inn1',
      matchId: 'm1',
      sequenceNo: seq,
      overNumber: 0,
      ballInOver: 1,
      isLegalDelivery: extra != ExtraType.wide && extra != ExtraType.noBall,
      strikerId: 'b1',
      nonStrikerId: 'b2',
      bowlerId: 'bw1',
      runsOffBat: batRuns,
      extraType: extra,
      extraRuns: extraRuns,
      wicketType: wicket,
      dismissedPlayerId: dismissed,
      fielderId: fielder,
      newBatterId: newBatter,
      isFreeHit: isFreeHit,
      isNoBallFoot: isNoBallFoot,
      clientCreatedAt: DateTime(2026, 12, 30, 12, 0, seq),
    );
  }

  test('No-Ball blocks Caught/Bowled/Stumped and triggers Free Hit', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(
          id: '1',
          seq: 1,
          extra: ExtraType.noBall,
          extraRuns: 1,
          wicket: WicketType.caught,
          dismissed: 'b1',
          fielder: 'bw1',
        ),
      ],
    );
    expect(snap.wickets, 0);
    expect(snap.legalBalls, 0);
    expect(snap.totalRuns, 1);
    expect(snap.isFreeHitActive, isTrue);
  });

  test('No-Ball allows Run Out while still triggering Free Hit', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(
          id: '1',
          seq: 1,
          extra: ExtraType.noBall,
          extraRuns: 1,
          wicket: WicketType.runOut,
          dismissed: 'b1',
          fielder: 'bw1',
          newBatter: 'b3',
        ),
      ],
    );
    expect(snap.wickets, 1);
    expect(snap.bowlingCard.first.wickets, 0); // NOT credited to bowler
    expect(snap.legalBalls, 0);
    expect(snap.isFreeHitActive, isTrue);
  });

  test('Free Hit carries over across Wide, another No-Ball, and Wide+Stumped', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        // Ball 1: NB -> Free Hit ON
        ev(id: '1', seq: 1, extra: ExtraType.noBall, extraRuns: 1),
        // Next: Wide + Stumped -> NOT OUT because Free Hit is active, Free Hit STAYS ON
        ev(
          id: '2',
          seq: 2,
          extra: ExtraType.wide,
          extraRuns: 1,
          wicket: WicketType.stumped,
          dismissed: 'b1',
          isFreeHit: true,
        ),
        // Next: Another No-Ball -> Free Hit STAYS ON
        ev(id: '3', seq: 3, extra: ExtraType.noBall, extraRuns: 1, batRuns: 4, isFreeHit: true),
      ],
    );
    expect(snap.wickets, 0);
    expect(snap.legalBalls, 0);
    expect(snap.totalRuns, 7); // 1 NB + 1 WD + 1 NB + 4 bat
    expect(snap.isFreeHitActive, isTrue);
  });

  test('Normal Wide allows Stumped (credited to bowler) but blocks Caught/Bowled', () {
    final stumpedSnap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(
          id: '1',
          seq: 1,
          extra: ExtraType.wide,
          extraRuns: 1,
          wicket: WicketType.stumped,
          dismissed: 'b1',
          fielder: 'wk1',
          newBatter: 'b3',
        ),
      ],
    );
    expect(stumpedSnap.wickets, 1);
    expect(stumpedSnap.bowlingCard.first.wickets, 1);
    expect(stumpedSnap.legalBalls, 0);

    final caughtSnap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(
          id: '2',
          seq: 1,
          extra: ExtraType.wide,
          extraRuns: 1,
          wicket: WicketType.caught,
          dismissed: 'b1',
        ),
      ],
    );
    expect(caughtSnap.wickets, 0);
    expect(caughtSnap.legalBalls, 0);
  });

  test('Free Hit + legal Run Out dismisses batter, consumes Free Hit, counts ball', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(id: '1', seq: 1, extra: ExtraType.noBall, extraRuns: 1),
        ev(
          id: '2',
          seq: 2,
          wicket: WicketType.runOut,
          dismissed: 'b1',
          fielder: 'bw1',
          newBatter: 'b3',
        ),
      ],
    );
    expect(snap.wickets, 1);
    expect(snap.bowlingCard.first.wickets, 0);
    expect(snap.legalBalls, 1);
    expect(snap.isFreeHitActive, isFalse);
  });

  test('Free Hit + Wide + Run Out dismisses batter AND keeps Free Hit ON', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(id: '1', seq: 1, extra: ExtraType.noBall, extraRuns: 1),
        ev(
          id: '2',
          seq: 2,
          extra: ExtraType.wide,
          extraRuns: 1,
          wicket: WicketType.runOut,
          dismissed: 'b2',
          fielder: 'wk1',
          newBatter: 'b3',
        ),
      ],
    );
    expect(snap.wickets, 1);
    expect(snap.legalBalls, 0);
    expect(snap.isFreeHitActive, isTrue);
  });

  test('Free Hit + legal Bye ends Free Hit cleanly', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(id: '1', seq: 1, extra: ExtraType.noBall, extraRuns: 1),
        ev(id: '2', seq: 2, extra: ExtraType.bye, extraRuns: 2),
      ],
    );
    expect(snap.totalRuns, 3);
    expect(snap.legalBalls, 1);
    expect(snap.isFreeHitActive, isFalse);
  });

  test('Free Hit + legal Bowled is NOT OUT and ends Free Hit', () {
    final snap = ScorecardProjector.project(
      innings: innings,
      rules: rules,
      events: [
        ev(id: '1', seq: 1, extra: ExtraType.noBall, extraRuns: 1),
        ev(id: '2', seq: 2, wicket: WicketType.bowled, dismissed: 'b1'),
      ],
    );
    expect(snap.wickets, 0);
    expect(snap.legalBalls, 1);
    expect(snap.isFreeHitActive, isFalse);
  });
}
