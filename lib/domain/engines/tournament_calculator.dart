import '../models/ball_event.dart';
import '../models/match_models.dart';
import '../models/team_player.dart';
import '../models/tournament_models.dart';
import 'scorecard_projector.dart';

/// Computes Orange Cap, Purple Cap, MVP Leaderboard, and Player Career profiles.
class TournamentStatsCalculator {
  const TournamentStatsCalculator._();

  static List<LeaderboardEntry> computeLeaderboards({
    required List<CricketMatch> matches,
    required List<InningsRecord> innings,
    required List<BallEvent> events,
    required List<Team> teams,
    String? tournamentId,
  }) {
    final playerMap = <String, Player>{};
    final teamShortMap = <String, String>{};
    for (final t in teams) {
      teamShortMap[t.id] = t.shortName;
      for (final p in t.players) {
        playerMap[p.id] = p;
      }
    }

    final scopedMatchIds = matches
        .where((m) => tournamentId == null || m.tournamentId == tournamentId)
        .map((m) => m.id)
        .toSet();

    final accums = <String, _PlayerAccum>{};

    _PlayerAccum ensure(String id) {
      return accums.putIfAbsent(id, () {
        final p = playerMap[id];
        return _PlayerAccum(
          playerId: id,
          name: p?.fullName ?? id,
          teamShort: p != null ? (teamShortMap[p.teamId] ?? '') : '',
        );
      });
    }

    final scopedMatches = matches.where((m) => scopedMatchIds.contains(m.id));
    for (final m in scopedMatches) {
      final mInnings = innings.where((i) => i.matchId == m.id);
      final matchPlayers = <String>{};

      for (final inn in mInnings) {
        final snap = ScorecardProjector.project(
          innings: inn,
          rules: m.rulesConfig,
          events: events,
        );

        for (final b in snap.battingCard) {
          final a = ensure(b.playerId);
          a.runs += b.runs;
          a.ballsFaced += b.balls;
          a.fours += b.fours;
          a.sixes += b.sixes;
          if (b.runs > a.highScore) a.highScore = b.runs;
          matchPlayers.add(b.playerId);
        }

        for (final bw in snap.bowlingCard) {
          final a = ensure(bw.playerId);
          a.wickets += bw.wickets;
          a.ballsBowled += bw.legalBalls;
          a.runsConceded += bw.runsConceded;
          matchPlayers.add(bw.playerId);
        }

        for (final ev in snap.activeEvents) {
          if (ev.fielderId != null &&
              (ev.wicketType == WicketType.caught ||
                  ev.wicketType == WicketType.runOut ||
                  ev.wicketType == WicketType.stumped ||
                  ev.wicketType == WicketType.onePitchCatch)) {
            final a = ensure(ev.fielderId!);
            a.catches += 1;
            matchPlayers.add(ev.fielderId!);
          }
        }
      }

      for (final pid in matchPlayers) {
        ensure(pid).matches += 1;
      }
    }

    return accums.values.map((a) {
      // Weighted MVP index: runs, boundaries, wickets, economy bonus, fielding
      final mvp = (a.runs * 1.0) +
          (a.fours * 0.5) +
          (a.sixes * 1.5) +
          (a.wickets * 18.0) +
          (a.catches * 6.0);
      return LeaderboardEntry(
        playerId: a.playerId,
        playerName: a.name,
        teamShortName: a.teamShort,
        matches: a.matches,
        runs: a.runs,
        ballsFaced: a.ballsFaced,
        fours: a.fours,
        sixes: a.sixes,
        highScore: a.highScore,
        wickets: a.wickets,
        ballsBowled: a.ballsBowled,
        runsConceded: a.runsConceded,
        catches: a.catches,
        mvpPoints: mvp,
      );
    }).toList();
  }

  static List<LeaderboardEntry> orangeCap(List<LeaderboardEntry> entries) {
    final sorted = List<LeaderboardEntry>.from(entries)
      ..sort((a, b) {
        final r = b.runs.compareTo(a.runs);
        if (r != 0) return r;
        return b.strikeRate.compareTo(a.strikeRate);
      });
    return sorted;
  }

  static List<LeaderboardEntry> purpleCap(List<LeaderboardEntry> entries) {
    final sorted = List<LeaderboardEntry>.from(entries)
      ..sort((a, b) {
        final w = b.wickets.compareTo(a.wickets);
        if (w != 0) return w;
        return a.economy.compareTo(b.economy);
      });
    return sorted;
  }

  static List<LeaderboardEntry> mvpRankings(List<LeaderboardEntry> entries) {
    final sorted = List<LeaderboardEntry>.from(entries)
      ..sort((a, b) => b.mvpPoints.compareTo(a.mvpPoints));
    return sorted;
  }
}

class _PlayerAccum {
  _PlayerAccum({
    required this.playerId,
    required this.name,
    required this.teamShort,
  });

  final String playerId;
  final String name;
  final String teamShort;
  int matches = 0;
  int runs = 0;
  int ballsFaced = 0;
  int fours = 0;
  int sixes = 0;
  int highScore = 0;
  int wickets = 0;
  int ballsBowled = 0;
  int runsConceded = 0;
  int catches = 0;
}
