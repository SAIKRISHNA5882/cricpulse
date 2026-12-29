import 'package:uuid/uuid.dart';
import '../models/match_models.dart';
import '../models/match_rules_config.dart';
import '../models/team_player.dart';
import '../models/tournament_models.dart';

/// Auto-generates fixtures for League/Round-Robin, Knockout/Playoffs,
/// Group + Knockout, and Swiss tournaments.
class FixtureGenerator {
  const FixtureGenerator._();

  static const _uuid = Uuid();

  static List<CricketMatch> generate({
    required String tournamentId,
    required TournamentFormat format,
    required List<Team> teams,
    required MatchRulesConfig rulesConfig,
    required DateTime startDate,
    String venue = 'Central Cricket Arena',
    int slotHoursInterval = 4,
    bool doubleRoundRobin = false,
  }) {
    if (teams.length < 2) return const [];

    return switch (format) {
      TournamentFormat.league => _roundRobin(
          tournamentId: tournamentId,
          teams: teams,
          rulesConfig: rulesConfig,
          startDate: startDate,
          venue: venue,
          slotHoursInterval: slotHoursInterval,
          stage: 'League',
          doubleRound: doubleRoundRobin,
        ),
      TournamentFormat.knockout => _knockout(
          tournamentId: tournamentId,
          teams: teams,
          rulesConfig: rulesConfig,
          startDate: startDate,
          venue: venue,
          slotHoursInterval: slotHoursInterval,
        ),
      TournamentFormat.groupKnockout => _groupKnockout(
          tournamentId: tournamentId,
          teams: teams,
          rulesConfig: rulesConfig,
          startDate: startDate,
          venue: venue,
          slotHoursInterval: slotHoursInterval,
        ),
      TournamentFormat.swiss => _swissOpeningRound(
          tournamentId: tournamentId,
          teams: teams,
          rulesConfig: rulesConfig,
          startDate: startDate,
          venue: venue,
          slotHoursInterval: slotHoursInterval,
        ),
    };
  }

  /// Circle method round-robin supporting odd team counts with automatic bye.
  static List<CricketMatch> _roundRobin({
    required String tournamentId,
    required List<Team> teams,
    required MatchRulesConfig rulesConfig,
    required DateTime startDate,
    required String venue,
    required int slotHoursInterval,
    required String stage,
    String? groupName,
    int startingMatchNo = 1,
    bool doubleRound = false,
  }) {
    final pool = List<Team?>.from(teams);
    if (pool.length.isOdd) pool.add(null); // bye slot

    final n = pool.length;
    final rounds = n - 1;
    final half = n ~/ 2;
    final fixtures = <CricketMatch>[];
    var matchNo = startingMatchNo;

    void emitLeg(bool reverseHomeAway, int roundOffset) {
      final rot = List<Team?>.from(pool);
      for (var r = 0; r < rounds; r++) {
        for (var i = 0; i < half; i++) {
          final t1 = rot[i];
          final t2 = rot[n - 1 - i];
          if (t1 == null || t2 == null) continue;
          final a = reverseHomeAway ? t2 : t1;
          final b = reverseHomeAway ? t1 : t2;
          fixtures.add(CricketMatch(
            id: _uuid.v4(),
            tournamentId: tournamentId,
            title: '${a.shortName} vs ${b.shortName}',
            stage: stage,
            groupName: groupName,
            roundNumber: r + 1 + roundOffset,
            matchNumber: matchNo,
            teamAId: a.id,
            teamBId: b.id,
            rulesConfig: rulesConfig,
            status: MatchStatus.scheduled,
            scheduledAt: startDate.add(Duration(hours: (matchNo - 1) * slotHoursInterval)),
            venue: venue,
          ));
          matchNo++;
        }
        // Rotate all except index 0
        final last = rot.removeLast();
        rot.insert(1, last);
      }
    }

    emitLeg(false, 0);
    if (doubleRound) {
      emitLeg(true, rounds);
    }
    return fixtures;
  }

  static List<CricketMatch> _knockout({
    required String tournamentId,
    required List<Team> teams,
    required MatchRulesConfig rulesConfig,
    required DateTime startDate,
    required String venue,
    required int slotHoursInterval,
  }) {
    final fixtures = <CricketMatch>[];
    final count = teams.length;
    final stage = count >= 8
        ? 'Quarter-Final'
        : count >= 4
            ? 'Semi-Final'
            : 'Final';

    var matchNo = 1;
    for (var i = 0; i + 1 < count; i += 2) {
      final a = teams[i];
      final b = teams[i + 1];
      fixtures.add(CricketMatch(
        id: _uuid.v4(),
        tournamentId: tournamentId,
        title: '$stage $matchNo: ${a.shortName} vs ${b.shortName}',
        stage: stage,
        roundNumber: 1,
        matchNumber: matchNo,
        teamAId: a.id,
        teamBId: b.id,
        rulesConfig: rulesConfig,
        status: MatchStatus.scheduled,
        scheduledAt: startDate.add(Duration(hours: (matchNo - 1) * slotHoursInterval)),
        venue: venue,
      ));
      matchNo++;
    }
    return fixtures;
  }

  static List<CricketMatch> _groupKnockout({
    required String tournamentId,
    required List<Team> teams,
    required MatchRulesConfig rulesConfig,
    required DateTime startDate,
    required String venue,
    required int slotHoursInterval,
  }) {
    final groupA = <Team>[];
    final groupB = <Team>[];
    for (var i = 0; i < teams.length; i++) {
      if (i.isEven) {
        groupA.add(teams[i]);
      } else {
        groupB.add(teams[i]);
      }
    }

    final fixtures = <CricketMatch>[];
    final aMatches = _roundRobin(
      tournamentId: tournamentId,
      teams: groupA,
      rulesConfig: rulesConfig,
      startDate: startDate,
      venue: venue,
      slotHoursInterval: slotHoursInterval,
      stage: 'Group',
      groupName: 'A',
      startingMatchNo: 1,
    );
    fixtures.addAll(aMatches);

    final bMatches = _roundRobin(
      tournamentId: tournamentId,
      teams: groupB,
      rulesConfig: rulesConfig,
      startDate: startDate.add(Duration(hours: aMatches.length * slotHoursInterval)),
      venue: venue,
      slotHoursInterval: slotHoursInterval,
      stage: 'Group',
      groupName: 'B',
      startingMatchNo: aMatches.length + 1,
    );
    fixtures.addAll(bMatches);
    return fixtures;
  }

  static List<CricketMatch> _swissOpeningRound({
    required String tournamentId,
    required List<Team> teams,
    required MatchRulesConfig rulesConfig,
    required DateTime startDate,
    required String venue,
    required int slotHoursInterval,
  }) {
    final half = teams.length ~/ 2;
    final fixtures = <CricketMatch>[];
    for (var i = 0; i < half; i++) {
      final a = teams[i];
      final b = teams[half + i];
      fixtures.add(CricketMatch(
        id: _uuid.v4(),
        tournamentId: tournamentId,
        title: 'R1: ${a.shortName} vs ${b.shortName}',
        stage: 'Swiss',
        roundNumber: 1,
        matchNumber: i + 1,
        teamAId: a.id,
        teamBId: b.id,
        rulesConfig: rulesConfig,
        status: MatchStatus.scheduled,
        scheduledAt: startDate.add(Duration(hours: i * slotHoursInterval)),
        venue: venue,
      ));
    }
    return fixtures;
  }

  /// Generates the next Swiss round pairing teams with equal points/NRR.
  static List<CricketMatch> generateNextSwissRound({
    required String tournamentId,
    required List<StandingRow> standings,
    required List<CricketMatch> existingMatches,
    required MatchRulesConfig rulesConfig,
    required DateTime roundDate,
    String venue = 'Central Cricket Arena',
  }) {
    final playedPairs = <String>{};
    var maxRound = 0;
    for (final m in existingMatches.where((m) => m.tournamentId == tournamentId)) {
      if (m.roundNumber > maxRound) maxRound = m.roundNumber;
      final pair = [m.teamAId, m.teamBId]..sort();
      playedPairs.add('${pair[0]}_${pair[1]}');
    }

    final remaining = List<StandingRow>.from(standings);
    final fixtures = <CricketMatch>[];
    var idx = 0;

    while (remaining.length >= 2) {
      final first = remaining.removeAt(0);
      var pickIndex = 0;
      for (var i = 0; i < remaining.length; i++) {
        final pair = [first.teamId, remaining[i].teamId]..sort();
        if (!playedPairs.contains('${pair[0]}_${pair[1]}')) {
          pickIndex = i;
          break;
        }
      }
      final opp = remaining.removeAt(pickIndex);
      idx++;
      fixtures.add(CricketMatch(
        id: _uuid.v4(),
        tournamentId: tournamentId,
        title: 'R${maxRound + 1}: ${first.shortName} vs ${opp.shortName}',
        stage: 'Swiss',
        roundNumber: maxRound + 1,
        matchNumber: existingMatches.length + idx,
        teamAId: first.teamId,
        teamBId: opp.teamId,
        rulesConfig: rulesConfig,
        status: MatchStatus.scheduled,
        scheduledAt: roundDate.add(Duration(hours: (idx - 1) * 3)),
        venue: venue,
      ));
    }
    return fixtures;
  }

  /// Generates group split map (`teamId -> "A" | "B"`).
  static Map<String, String> assignGroups(List<Team> teams) {
    final map = <String, String>{};
    for (var i = 0; i < teams.length; i++) {
      map[teams[i].id] = i.isEven ? 'A' : 'B';
    }
    return map;
  }
}
