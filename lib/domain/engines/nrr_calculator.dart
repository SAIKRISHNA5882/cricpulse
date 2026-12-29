import '../models/ball_event.dart';
import '../models/match_models.dart';
import '../models/team_player.dart';
import '../models/tournament_models.dart';
import 'scorecard_projector.dart';

/// ICC Net Run Rate calculator with full-quota all-out rule.
class NRRCalculator {
  const NRRCalculator._();

  /// Computes NRR = (Runs Scored / Overs Faced) - (Runs Conceded / Overs Bowled).
  static double calculateNRR({
    required int runsFor,
    required int ballsFor,
    required int runsAgainst,
    required int ballsAgainst,
    int ballsPerOver = 6,
  }) {
    final bpo = ballsPerOver <= 0 ? 6 : ballsPerOver;
    if (ballsFor <= 0 || ballsAgainst <= 0) return 0.0;
    final runRateFor = runsFor / (ballsFor / bpo);
    final runRateAgainst = runsAgainst / (ballsAgainst / bpo);
    return runRateFor - runRateAgainst;
  }

  /// ICC All-Out Rule: if a team is bowled out before its allotted overs,
  /// the full quota of overs is used when calculating NRR.
  static int adjustedBallsForNRR({
    required int actualLegalBalls,
    required int maxQuotaBalls,
    required bool isAllOut,
  }) {
    if (isAllOut && maxQuotaBalls > 0) {
      return maxQuotaBalls;
    }
    return actualLegalBalls;
  }

  /// Computes complete tournament Points Table & NRR standings from matches.
  static List<StandingRow> computeStandings({
    required Tournament tournament,
    required List<Team> teams,
    required List<CricketMatch> matches,
    required List<InningsRecord> allInnings,
    required List<BallEvent> allEvents,
  }) {
    final teamMap = {for (final t in teams) t.id: t};
    final accum = <String, _StandingAccum>{};

    for (final teamId in tournament.teamIds) {
      final team = teamMap[teamId];
      if (team == null) continue;
      accum[teamId] = _StandingAccum(
        teamId: teamId,
        teamName: team.name,
        shortName: team.shortName,
        groupName: tournament.teamGroups[teamId] ?? 'A',
      );
    }

    final countedMatches = matches.where((m) =>
        m.tournamentId == tournament.id &&
        !m.isSuperOver &&
        (m.status == MatchStatus.completed ||
            m.status == MatchStatus.tied ||
            m.status == MatchStatus.abandoned));

    for (final match in countedMatches) {
      final a = accum[match.teamAId];
      final b = accum[match.teamBId];
      if (a == null || b == null) continue;

      a.played += 1;
      b.played += 1;

      if (match.status == MatchStatus.abandoned) {
        a.noResult += 1;
        b.noResult += 1;
        a.points += tournament.pointsNoResult;
        b.points += tournament.pointsNoResult;
        a.form.add('NR');
        b.form.add('NR');
        continue;
      }

      if (match.status == MatchStatus.tied && match.winnerTeamId == null) {
        a.tied += 1;
        b.tied += 1;
        a.points += tournament.pointsTie;
        b.points += tournament.pointsTie;
        a.form.add('T');
        b.form.add('T');
      } else if (match.winnerTeamId == match.teamAId) {
        a.won += 1;
        b.lost += 1;
        a.points += tournament.pointsWin;
        b.points += tournament.pointsLoss;
        a.form.add('W');
        b.form.add('L');
      } else if (match.winnerTeamId == match.teamBId) {
        b.won += 1;
        a.lost += 1;
        b.points += tournament.pointsWin;
        a.points += tournament.pointsLoss;
        b.form.add('W');
        a.form.add('L');
      }

      // Compute NRR contributions from innings projections
      final matchInnings = allInnings
          .where((i) => i.matchId == match.id && !i.isSuperOver)
          .toList()
        ..sort((x, y) => x.inningsNumber.compareTo(y.inningsNumber));

      for (final inn in matchInnings) {
        final isSecondInnings = inn.inningsNumber == 2;
        final snap = ScorecardProjector.project(
          innings: inn,
          rules: match.rulesConfig,
          events: allEvents,
          revisedTargetRuns: isSecondInnings ? match.revisedTargetRuns : null,
          revisedOversBalls: isSecondInnings ? match.revisedOversBalls : null,
        );

        final quotaBalls = (isSecondInnings && match.revisedOversBalls != null)
            ? match.revisedOversBalls!
            : (inn.maxBalls > 0
                ? inn.maxBalls
                : match.rulesConfig.maxBallsPerInnings);

        final adjBalls = adjustedBallsForNRR(
          actualLegalBalls: snap.legalBalls,
          maxQuotaBalls: quotaBalls,
          isAllOut: snap.isAllOut,
        );

        final batAccum = accum[inn.battingTeamId];
        final bowlAccum = accum[inn.bowlingTeamId];
        if (batAccum != null) {
          batAccum.runsFor += snap.totalRuns;
          batAccum.ballsFor += adjBalls;
        }
        if (bowlAccum != null) {
          bowlAccum.runsAgainst += snap.totalRuns;
          bowlAccum.ballsAgainst += adjBalls;
        }
      }
    }

    final rows = accum.values
        .map((s) => StandingRow(
              teamId: s.teamId,
              teamName: s.teamName,
              shortName: s.shortName,
              groupName: s.groupName,
              played: s.played,
              won: s.won,
              lost: s.lost,
              tied: s.tied,
              noResult: s.noResult,
              points: s.points,
              runsFor: s.runsFor,
              ballsFor: s.ballsFor,
              runsAgainst: s.runsAgainst,
              ballsAgainst: s.ballsAgainst,
              nrr: calculateNRR(
                runsFor: s.runsFor,
                ballsFor: s.ballsFor,
                runsAgainst: s.runsAgainst,
                ballsAgainst: s.ballsAgainst,
                ballsPerOver: tournament.rulesConfig.ballsPerOver,
              ),
              form: s.form.length > 5
                  ? s.form.sublist(s.form.length - 5)
                  : s.form,
            ))
        .toList();

    rows.sort((a, b) {
      final ptsCmp = b.points.compareTo(a.points);
      if (ptsCmp != 0) return ptsCmp;
      final nrrCmp = b.nrr.compareTo(a.nrr);
      if (nrrCmp != 0) return nrrCmp;
      return b.won.compareTo(a.won);
    });

    return rows;
  }
}

class _StandingAccum {
  _StandingAccum({
    required this.teamId,
    required this.teamName,
    required this.shortName,
    required this.groupName,
  });

  final String teamId;
  final String teamName;
  final String shortName;
  final String groupName;
  int played = 0;
  int won = 0;
  int lost = 0;
  int tied = 0;
  int noResult = 0;
  int points = 0;
  int runsFor = 0;
  int ballsFor = 0;
  int runsAgainst = 0;
  int ballsAgainst = 0;
  final List<String> form = [];
}
