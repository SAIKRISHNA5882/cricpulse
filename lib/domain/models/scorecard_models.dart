import 'package:equatable/equatable.dart';
import 'ball_event.dart';
import 'match_rules_config.dart';

class BatterLine extends Equatable {
  const BatterLine({
    required this.playerId,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.isOut,
    required this.isRetiredHurt,
    required this.dismissalText,
    required this.isOnStrike,
    required this.isAtCrease,
  });

  final String playerId;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final bool isOut;
  final bool isRetiredHurt;
  final String dismissalText;
  final bool isOnStrike;
  final bool isAtCrease;

  double get strikeRate => balls == 0 ? 0.0 : (runs / balls) * 100.0;

  @override
  List<Object?> get props => [
        playerId,
        runs,
        balls,
        fours,
        sixes,
        isOut,
        isRetiredHurt,
        dismissalText,
        isOnStrike,
        isAtCrease,
      ];
}

class BowlerLine extends Equatable {
  const BowlerLine({
    required this.playerId,
    required this.legalBalls,
    required this.maidens,
    required this.runsConceded,
    required this.wickets,
    required this.wides,
    required this.noBalls,
    required this.dots,
  });

  final String playerId;
  final int legalBalls;
  final int maidens;
  final int runsConceded;
  final int wickets;
  final int wides;
  final int noBalls;
  final int dots;

  double economy(int ballsPerOver) => legalBalls == 0
      ? 0.0
      : runsConceded / (legalBalls / (ballsPerOver <= 0 ? 6 : ballsPerOver));

  @override
  List<Object?> get props => [
        playerId,
        legalBalls,
        maidens,
        runsConceded,
        wickets,
        wides,
        noBalls,
        dots,
      ];
}

class FallOfWicket extends Equatable {
  const FallOfWicket({
    required this.wicketNumber,
    required this.runsAtFall,
    required this.legalBallsAtFall,
    required this.dismissedPlayerId,
    required this.wicketType,
  });

  final int wicketNumber;
  final int runsAtFall;
  final int legalBallsAtFall;
  final String dismissedPlayerId;
  final WicketType wicketType;

  @override
  List<Object?> get props => [
        wicketNumber,
        runsAtFall,
        legalBallsAtFall,
        dismissedPlayerId,
        wicketType,
      ];
}

class Partnership extends Equatable {
  const Partnership({
    required this.batter1Id,
    required this.batter2Id,
    required this.runs,
    required this.balls,
    required this.batter1Runs,
    required this.batter2Runs,
    required this.extras,
    required this.isCurrent,
  });

  final String batter1Id;
  final String batter2Id;
  final int runs;
  final int balls;
  final int batter1Runs;
  final int batter2Runs;
  final int extras;
  final bool isCurrent;

  @override
  List<Object?> get props => [
        batter1Id,
        batter2Id,
        runs,
        balls,
        batter1Runs,
        batter2Runs,
        extras,
        isCurrent,
      ];
}

class OverSummary extends Equatable {
  const OverSummary({
    required this.overNumber, // 0-indexed
    required this.runs,
    required this.wickets,
    required this.cumulativeRuns,
    required this.bowlerId,
    required this.balls,
  });

  final int overNumber;
  final int runs;
  final int wickets;
  final int cumulativeRuns;
  final String bowlerId;
  final List<BallEvent> balls;

  @override
  List<Object?> get props =>
      [overNumber, runs, wickets, cumulativeRuns, bowlerId, balls];
}

class ExtrasBreakdown extends Equatable {
  const ExtrasBreakdown({
    this.wides = 0,
    this.noBalls = 0,
    this.byes = 0,
    this.legByes = 0,
    this.penalties = 0,
  });

  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final int penalties;

  int get total => wides + noBalls + byes + legByes + penalties;

  @override
  List<Object?> get props => [wides, noBalls, byes, legByes, penalties];
}

class WagonShot extends Equatable {
  const WagonShot({
    required this.x,
    required this.y,
    required this.runs,
    required this.batterId,
    required this.bowlerId,
    required this.isWicket,
  });

  final double x;
  final double y;
  final int runs;
  final String batterId;
  final String bowlerId;
  final bool isWicket;

  @override
  List<Object?> get props => [x, y, runs, batterId, bowlerId, isWicket];
}

class PitchDot extends Equatable {
  const PitchDot({
    required this.x,
    required this.y,
    required this.runs,
    required this.isWicket,
    required this.bowlerId,
  });

  final double x;
  final double y;
  final int runs;
  final bool isWicket;
  final String bowlerId;

  @override
  List<Object?> get props => [x, y, runs, isWicket, bowlerId];
}

/// Complete deterministic projection computed solely by replaying [BallEvent]s.
class InningsSnapshot extends Equatable {
  const InningsSnapshot({
    required this.inningsId,
    required this.totalRuns,
    required this.wickets,
    required this.legalBalls,
    required this.maxBalls,
    required this.ballsPerOver,
    required this.strikerId,
    required this.nonStrikerId,
    required this.currentBowlerId,
    required this.previousOverBowlerId,
    required this.needsNewBatter,
    required this.needsNewBowler,
    required this.isFreeHitActive,
    required this.isInningsComplete,
    required this.isAllOut,
    required this.targetAchieved,
    required this.targetRuns,
    required this.currentRunRate,
    required this.requiredRunRate,
    required this.projectedScore,
    required this.activePowerplay,
    required this.extras,
    required this.battingCard,
    required this.bowlingCard,
    required this.fallOfWickets,
    required this.partnerships,
    required this.overSummaries,
    required this.activeEvents,
    required this.currentOverEvents,
    required this.wagonShots,
    required this.pitchDots,
    required this.retiredHurtIds,
    required this.dismissedIds,
  });

  final String inningsId;
  final int totalRuns;
  final int wickets;
  final int legalBalls;
  final int maxBalls;
  final int ballsPerOver;
  final String? strikerId;
  final String? nonStrikerId;
  final String? currentBowlerId;
  final String? previousOverBowlerId;
  final bool needsNewBatter;
  final bool needsNewBowler;
  final bool isFreeHitActive;
  final bool isInningsComplete;
  final bool isAllOut;
  final bool targetAchieved;
  final int? targetRuns;
  final double currentRunRate;
  final double? requiredRunRate;
  final int projectedScore;
  final PowerplayPhase? activePowerplay;
  final ExtrasBreakdown extras;
  final List<BatterLine> battingCard;
  final List<BowlerLine> bowlingCard;
  final List<FallOfWicket> fallOfWickets;
  final List<Partnership> partnerships;
  final List<OverSummary> overSummaries;
  final List<BallEvent> activeEvents;
  final List<BallEvent> currentOverEvents;
  final List<WagonShot> wagonShots;
  final List<PitchDot> pitchDots;
  final List<String> retiredHurtIds;
  final Set<String> dismissedIds;

  int get currentOverNumber => legalBalls ~/ (ballsPerOver <= 0 ? 6 : ballsPerOver);
  int get ballInCurrentOver => legalBalls % (ballsPerOver <= 0 ? 6 : ballsPerOver);

  int? get runsNeeded => targetRuns == null ? null : (targetRuns! - totalRuns).clamp(0, 9999);
  int? get ballsRemaining => maxBalls <= 0 ? null : (maxBalls - legalBalls).clamp(0, maxBalls);

  BatterLine? batterLine(String? id) {
    if (id == null) return null;
    for (final b in battingCard) {
      if (b.playerId == id) return b;
    }
    return null;
  }

  BowlerLine? bowlerLine(String? id) {
    if (id == null) return null;
    for (final b in bowlingCard) {
      if (b.playerId == id) return b;
    }
    return null;
  }

  @override
  List<Object?> get props => [
        inningsId,
        totalRuns,
        wickets,
        legalBalls,
        strikerId,
        nonStrikerId,
        currentBowlerId,
        isFreeHitActive,
        isInningsComplete,
        isAllOut,
        targetAchieved,
        extras,
        battingCard,
        bowlingCard,
        fallOfWickets,
        partnerships,
        overSummaries,
      ];
}
