import 'package:equatable/equatable.dart';

import '../models/ball_event.dart';
import '../models/match_models.dart';
import '../models/scorecard_models.dart';
import '../models/team_player.dart';
import 'scorecard_projector.dart';

enum MatchAwardKind {
  mvp,
  highestRunScorer,
  superStriker,
  bestBowler,
  bestWicketTaker,
  bestBowlingAverage,
}

extension MatchAwardKindX on MatchAwardKind {
  String get title => switch (this) {
        MatchAwardKind.mvp => 'MVP · Player of the Match',
        MatchAwardKind.highestRunScorer => 'Highest Run Scorer',
        MatchAwardKind.superStriker => 'Super Striker',
        MatchAwardKind.bestBowler => 'Best Bowler',
        MatchAwardKind.bestWicketTaker => 'Best Wicket Taker',
        MatchAwardKind.bestBowlingAverage => 'Best Bowling Average',
      };

  String get shortTag => switch (this) {
        MatchAwardKind.mvp => 'MVP',
        MatchAwardKind.highestRunScorer => 'Top Scorer',
        MatchAwardKind.superStriker => 'Super Striker',
        MatchAwardKind.bestBowler => 'Best Bowler',
        MatchAwardKind.bestWicketTaker => 'Top Wickets',
        MatchAwardKind.bestBowlingAverage => 'Best Avg',
      };
}

class MatchPlayerStats extends Equatable {
  const MatchPlayerStats({
    required this.playerId,
    required this.playerName,
    required this.teamId,
    required this.teamShortName,
    required this.ballsPerOver,
    this.runs = 0,
    this.ballsFaced = 0,
    this.fours = 0,
    this.sixes = 0,
    this.isOut = false,
    this.wickets = 0,
    this.legalBallsBowled = 0,
    this.runsConceded = 0,
    this.maidens = 0,
    this.dots = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.catches = 0,
    this.runOuts = 0,
    this.stumpings = 0,
    this.mvpPoints = 0,
  });

  final String playerId;
  final String playerName;
  final String teamId;
  final String teamShortName;
  final int ballsPerOver;
  final int runs;
  final int ballsFaced;
  final int fours;
  final int sixes;
  final bool isOut;
  final int wickets;
  final int legalBallsBowled;
  final int runsConceded;
  final int maidens;
  final int dots;
  final int wides;
  final int noBalls;
  final int catches;
  final int runOuts;
  final int stumpings;
  final double mvpPoints;

  int get fieldingDismissals => catches + runOuts + stumpings;

  double get strikeRate =>
      ballsFaced == 0 ? 0.0 : (runs / ballsFaced) * 100.0;

  double get economy {
    final bpo = ballsPerOver <= 0 ? 6 : ballsPerOver;
    return legalBallsBowled == 0 ? 0.0 : runsConceded / (legalBallsBowled / bpo);
  }

  double get bowlingAverage =>
      wickets == 0 ? 0.0 : runsConceded / wickets;

  String get oversText {
    final bpo = ballsPerOver <= 0 ? 6 : ballsPerOver;
    return '${legalBallsBowled ~/ bpo}.${legalBallsBowled % bpo}';
  }

  @override
  List<Object?> get props => [
        playerId,
        runs,
        ballsFaced,
        fours,
        sixes,
        wickets,
        legalBallsBowled,
        runsConceded,
        maidens,
        dots,
        catches,
        runOuts,
        stumpings,
        mvpPoints,
      ];
}

class MatchAward extends Equatable {
  const MatchAward({
    required this.kind,
    required this.playerId,
    required this.playerName,
    required this.teamShortName,
    required this.headlineStat,
    required this.detailLine,
    required this.scoreValue,
  });

  final MatchAwardKind kind;
  final String playerId;
  final String playerName;
  final String teamShortName;
  final String headlineStat;
  final String detailLine;
  final double scoreValue;

  @override
  List<Object?> get props => [
        kind,
        playerId,
        headlineStat,
        detailLine,
        scoreValue,
      ];
}

class MatchTotals extends Equatable {
  const MatchTotals({
    required this.totalRuns,
    required this.totalWickets,
    required this.totalLegalBalls,
    required this.totalFours,
    required this.totalSixes,
    required this.totalExtras,
    required this.totalDots,
    required this.totalWides,
    required this.totalNoBalls,
    required this.ballsPerOver,
  });

  final int totalRuns;
  final int totalWickets;
  final int totalLegalBalls;
  final int totalFours;
  final int totalSixes;
  final int totalExtras;
  final int totalDots;
  final int totalWides;
  final int totalNoBalls;
  final int ballsPerOver;

  double get runRate {
    final bpo = ballsPerOver <= 0 ? 6 : ballsPerOver;
    return totalLegalBalls == 0 ? 0.0 : totalRuns / (totalLegalBalls / bpo);
  }

  @override
  List<Object?> get props => [
        totalRuns,
        totalWickets,
        totalLegalBalls,
        totalFours,
        totalSixes,
        totalExtras,
        totalDots,
        totalWides,
        totalNoBalls,
        ballsPerOver,
      ];
}

class MatchAwardsSummary extends Equatable {
  const MatchAwardsSummary({
    required this.mvp,
    required this.highestRunScorer,
    required this.superStriker,
    required this.bestBowler,
    required this.bestWicketTaker,
    required this.bestBowlingAverage,
    required this.totals,
    required this.playerStats,
  });

  final MatchAward? mvp;
  final MatchAward? highestRunScorer;
  final MatchAward? superStriker;
  final MatchAward? bestBowler;
  final MatchAward? bestWicketTaker;
  final MatchAward? bestBowlingAverage;
  final MatchTotals totals;
  final List<MatchPlayerStats> playerStats;

  List<MatchAward> get allAwards => [
        if (mvp != null) mvp!,
        if (highestRunScorer != null) highestRunScorer!,
        if (superStriker != null) superStriker!,
        if (bestBowler != null) bestBowler!,
        if (bestWicketTaker != null) bestWicketTaker!,
        if (bestBowlingAverage != null) bestBowlingAverage!,
      ];

  bool get hasAnyAward => allAwards.isNotEmpty;

  /// Returns all post-match award tags earned by a given player.
  List<MatchAwardKind> tagsForPlayer(String playerId) {
    final tags = <MatchAwardKind>[];
    for (final award in allAwards) {
      if (award.playerId == playerId) {
        tags.add(award.kind);
      }
    }
    return tags;
  }

  @override
  List<Object?> get props => [
        mvp,
        highestRunScorer,
        superStriker,
        bestBowler,
        bestWicketTaker,
        bestBowlingAverage,
        totals,
        playerStats,
      ];
}

/// Deterministic post-match awards & stats calculator for any single match.
class MatchAwardsCalculator {
  const MatchAwardsCalculator._();

  static MatchAwardsSummary compute({
    required CricketMatch match,
    required List<InningsRecord> innings,
    required List<BallEvent> events,
    required List<Team> teams,
    List<InningsSnapshot>? precomputedSnapshots,
  }) {
    final bpo = match.rulesConfig.ballsPerOver <= 0
        ? 6
        : match.rulesConfig.ballsPerOver;

    final playerMap = <String, Player>{};
    final teamShortMap = <String, String>{};
    for (final t in teams) {
      teamShortMap[t.id] = t.shortName;
      for (final p in t.players) {
        playerMap[p.id] = p;
      }
    }

    final accums = <String, _MatchAccum>{};
    _MatchAccum ensure(String id) {
      return accums.putIfAbsent(id, () {
        final p = playerMap[id];
        return _MatchAccum(
          playerId: id,
          name: p?.fullName ?? id,
          teamId: p?.teamId ?? '',
          teamShort: p != null ? (teamShortMap[p.teamId] ?? '') : '',
        );
      });
    }

    final matchInnings =
        innings.where((i) => i.matchId == match.id).toList();
    final snaps = precomputedSnapshots != null &&
            precomputedSnapshots.length == matchInnings.length
        ? precomputedSnapshots
        : matchInnings
            .map((inn) => ScorecardProjector.project(
                  innings: inn,
                  rules: match.rulesConfig,
                  events: events,
                ))
            .toList();

    int totalRuns = 0;
    int totalWickets = 0;
    int totalLegalBalls = 0;
    int totalFours = 0;
    int totalSixes = 0;
    int totalExtras = 0;
    int totalDots = 0;
    int totalWides = 0;
    int totalNoBalls = 0;

    for (final snap in snaps) {
      totalRuns += snap.totalRuns;
      totalWickets += snap.wickets;
      totalLegalBalls += snap.legalBalls;
      totalExtras += snap.extras.total;
      totalWides += snap.extras.wides;
      totalNoBalls += snap.extras.noBalls;

      for (final b in snap.battingCard) {
        final a = ensure(b.playerId);
        a.runs += b.runs;
        a.ballsFaced += b.balls;
        a.fours += b.fours;
        a.sixes += b.sixes;
        totalFours += b.fours;
        totalSixes += b.sixes;
        if (b.isOut) a.isOut = true;
      }

      for (final bw in snap.bowlingCard) {
        final a = ensure(bw.playerId);
        a.wickets += bw.wickets;
        a.legalBallsBowled += bw.legalBalls;
        a.runsConceded += bw.runsConceded;
        a.maidens += bw.maidens;
        a.dots += bw.dots;
        a.wides += bw.wides;
        a.noBalls += bw.noBalls;
        totalDots += bw.dots;
      }

      for (final ev in snap.activeEvents) {
        final fielderId = ev.fielderId;
        if (fielderId == null || fielderId.isEmpty) continue;
        switch (ev.wicketType) {
          case WicketType.caught:
          case WicketType.onePitchCatch:
            ensure(fielderId).catches += 1;
          case WicketType.runOut:
            ensure(fielderId).runOuts += 1;
          case WicketType.stumped:
            ensure(fielderId).stumpings += 1;
          default:
            break;
        }
      }
    }

    final statsList = accums.values.map((a) {
      final sr = a.ballsFaced == 0 ? 0.0 : (a.runs / a.ballsFaced) * 100.0;
      final econ = a.legalBallsBowled == 0
          ? 0.0
          : a.runsConceded / (a.legalBallsBowled / bpo);

      double mvpPts = (a.runs * 1.0) +
          (a.fours * 0.5) +
          (a.sixes * 1.5) +
          (a.wickets * 18.0) +
          (a.maidens * 6.0) +
          (a.dots * 0.5) +
          ((a.catches + a.runOuts + a.stumpings) * 6.0);

      // Batting milestones & brisk scoring bonus
      if (a.runs >= 50) {
        mvpPts += 10.0;
      } else if (a.runs >= 30) {
        mvpPts += 5.0;
      }
      if (a.runs >= 10 && sr >= 150.0) {
        mvpPts += 4.0;
      }

      // Bowling impact & economy bonus (only after bowling at least 1 full over)
      if (a.wickets >= 3) {
        mvpPts += 8.0;
      } else if (a.wickets == 2) {
        mvpPts += 4.0;
      }
      if (a.legalBallsBowled >= bpo) {
        if (econ <= 6.0) {
          mvpPts += 6.0;
        } else if (econ <= 7.5) {
          mvpPts += 3.0;
        }
      }

      return MatchPlayerStats(
        playerId: a.playerId,
        playerName: a.name,
        teamId: a.teamId,
        teamShortName: a.teamShort,
        ballsPerOver: bpo,
        runs: a.runs,
        ballsFaced: a.ballsFaced,
        fours: a.fours,
        sixes: a.sixes,
        isOut: a.isOut,
        wickets: a.wickets,
        legalBallsBowled: a.legalBallsBowled,
        runsConceded: a.runsConceded,
        maidens: a.maidens,
        dots: a.dots,
        wides: a.wides,
        noBalls: a.noBalls,
        catches: a.catches,
        runOuts: a.runOuts,
        stumpings: a.stumpings,
        mvpPoints: mvpPts,
      );
    }).toList();

    // Sort leaderboard by MVP points (winning team breaks exact ties)
    statsList.sort((a, b) {
      final p = b.mvpPoints.compareTo(a.mvpPoints);
      if (p != 0) return p;
      final aWon = match.winnerTeamId != null && a.teamId == match.winnerTeamId;
      final bWon = match.winnerTeamId != null && b.teamId == match.winnerTeamId;
      if (aWon != bWon) return aWon ? -1 : 1;
      return (b.runs + b.wickets * 15).compareTo(a.runs + a.wickets * 15);
    });

    // 1. MVP (Player of the Match)
    final activePlayers = statsList
        .where((s) =>
            s.runs > 0 ||
            s.ballsFaced > 0 ||
            s.legalBallsBowled > 0 ||
            s.wickets > 0 ||
            s.fieldingDismissals > 0)
        .toList();
    MatchAward? mvp;
    if (activePlayers.isNotEmpty) {
      final top = activePlayers.first;
      final parts = <String>[];
      if (top.ballsFaced > 0 || top.runs > 0) {
        parts.add('${top.runs}(${top.ballsFaced})');
      }
      if (top.wickets > 0 || top.legalBallsBowled > 0) {
        parts.add('${top.wickets}/${top.runsConceded}');
      }
      if (top.fieldingDismissals > 0) {
        parts.add('${top.fieldingDismissals} field');
      }
      mvp = MatchAward(
        kind: MatchAwardKind.mvp,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: '${top.mvpPoints.toStringAsFixed(1)} pts',
        detailLine: parts.join(' · '),
        scoreValue: top.mvpPoints,
      );
    }

    // 2. Highest Run Scorer
    MatchAward? highestRunScorer;
    final batters = statsList.where((s) => s.runs > 0).toList();
    if (batters.isNotEmpty) {
      batters.sort((a, b) {
        final r = b.runs.compareTo(a.runs);
        if (r != 0) return r;
        final sr = b.strikeRate.compareTo(a.strikeRate);
        if (sr != 0) return sr;
        return (b.fours + b.sixes).compareTo(a.fours + a.sixes);
      });
      final top = batters.first;
      highestRunScorer = MatchAward(
        kind: MatchAwardKind.highestRunScorer,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: '${top.runs}${top.isOut ? '' : '*'} runs',
        detailLine:
            '${top.ballsFaced} balls · ${top.fours}×4, ${top.sixes}×6 · SR ${top.strikeRate.toStringAsFixed(1)}',
        scoreValue: top.runs.toDouble(),
      );
    }

    // 3. Super Striker of the Match
    MatchAward? superStriker;
    final qualifiedStrikers = statsList
        .where((s) => s.runs > 0 && (s.ballsFaced >= 5 || s.runs >= 10))
        .toList();
    final strikerPool = qualifiedStrikers.isNotEmpty
        ? qualifiedStrikers
        : statsList.where((s) => s.runs > 0 && s.ballsFaced > 0).toList();
    if (strikerPool.isNotEmpty) {
      strikerPool.sort((a, b) {
        final sr = b.strikeRate.compareTo(a.strikeRate);
        if (sr != 0) return sr;
        final r = b.runs.compareTo(a.runs);
        if (r != 0) return r;
        return b.sixes.compareTo(a.sixes);
      });
      final top = strikerPool.first;
      superStriker = MatchAward(
        kind: MatchAwardKind.superStriker,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: 'SR ${top.strikeRate.toStringAsFixed(1)}',
        detailLine:
            '${top.runs} off ${top.ballsFaced} balls · ${top.sixes}×6, ${top.fours}×4',
        scoreValue: top.strikeRate,
      );
    }

    // 4. Best Bowler (wickets -> economy -> runs conceded -> dots)
    MatchAward? bestBowler;
    final bowlers = statsList.where((s) => s.legalBallsBowled > 0).toList();
    if (bowlers.isNotEmpty) {
      bowlers.sort((a, b) {
        final w = b.wickets.compareTo(a.wickets);
        if (w != 0) return w;
        final e = a.economy.compareTo(b.economy);
        if (e != 0) return e;
        final r = a.runsConceded.compareTo(b.runsConceded);
        if (r != 0) return r;
        return b.dots.compareTo(a.dots);
      });
      final top = bowlers.first;
      bestBowler = MatchAward(
        kind: MatchAwardKind.bestBowler,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: '${top.wickets}/${top.runsConceded}',
        detailLine:
            '${top.oversText} ov · Econ ${top.economy.toStringAsFixed(2)} · ${top.dots} dots',
        scoreValue: top.wickets.toDouble(),
      );
    }

    // 5. Best Wicket Taker (wickets -> fewest runs -> most balls bowled)
    MatchAward? bestWicketTaker;
    final wicketTakers = statsList.where((s) => s.wickets > 0).toList();
    if (wicketTakers.isNotEmpty) {
      wicketTakers.sort((a, b) {
        final w = b.wickets.compareTo(a.wickets);
        if (w != 0) return w;
        final r = a.runsConceded.compareTo(b.runsConceded);
        if (r != 0) return r;
        return b.legalBallsBowled.compareTo(a.legalBallsBowled);
      });
      final top = wicketTakers.first;
      bestWicketTaker = MatchAward(
        kind: MatchAwardKind.bestWicketTaker,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: '${top.wickets} wkt${top.wickets == 1 ? '' : 's'}',
        detailLine:
            '${top.wickets}/${top.runsConceded} in ${top.oversText} ov · ${top.maidens} maidens',
        scoreValue: top.wickets.toDouble(),
      );
    }

    // 6. Best Bowling Average (lowest runs per wicket among bowlers with >= 1 wicket)
    MatchAward? bestBowlingAverage;
    if (wicketTakers.isNotEmpty) {
      final byAvg = List<MatchPlayerStats>.from(wicketTakers)
        ..sort((a, b) {
          final avg = a.bowlingAverage.compareTo(b.bowlingAverage);
          if (avg != 0) return avg;
          final w = b.wickets.compareTo(a.wickets);
          if (w != 0) return w;
          return a.economy.compareTo(b.economy);
        });
      final top = byAvg.first;
      bestBowlingAverage = MatchAward(
        kind: MatchAwardKind.bestBowlingAverage,
        playerId: top.playerId,
        playerName: top.playerName,
        teamShortName: top.teamShortName,
        headlineStat: 'Avg ${top.bowlingAverage.toStringAsFixed(2)}',
        detailLine:
            '${top.runsConceded} runs / ${top.wickets} wkt${top.wickets == 1 ? '' : 's'} (${top.oversText} ov)',
        scoreValue: top.bowlingAverage,
      );
    }

    return MatchAwardsSummary(
      mvp: mvp,
      highestRunScorer: highestRunScorer,
      superStriker: superStriker,
      bestBowler: bestBowler,
      bestWicketTaker: bestWicketTaker,
      bestBowlingAverage: bestBowlingAverage,
      totals: MatchTotals(
        totalRuns: totalRuns,
        totalWickets: totalWickets,
        totalLegalBalls: totalLegalBalls,
        totalFours: totalFours,
        totalSixes: totalSixes,
        totalExtras: totalExtras,
        totalDots: totalDots,
        totalWides: totalWides,
        totalNoBalls: totalNoBalls,
        ballsPerOver: bpo,
      ),
      playerStats: statsList,
    );
  }
}

class _MatchAccum {
  _MatchAccum({
    required this.playerId,
    required this.name,
    required this.teamId,
    required this.teamShort,
  });

  final String playerId;
  final String name;
  final String teamId;
  final String teamShort;
  int runs = 0;
  int ballsFaced = 0;
  int fours = 0;
  int sixes = 0;
  bool isOut = false;
  int wickets = 0;
  int legalBallsBowled = 0;
  int runsConceded = 0;
  int maidens = 0;
  int dots = 0;
  int wides = 0;
  int noBalls = 0;
  int catches = 0;
  int runOuts = 0;
  int stumpings = 0;
}
