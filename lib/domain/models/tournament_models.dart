import 'package:equatable/equatable.dart';
import 'match_rules_config.dart';

enum TournamentFormat { league, knockout, groupKnockout, swiss }

extension TournamentFormatX on TournamentFormat {
  String get label => switch (this) {
        TournamentFormat.league => 'League / Round-Robin',
        TournamentFormat.knockout => 'Knockout / Playoffs',
        TournamentFormat.groupKnockout => 'Group + Knockout',
        TournamentFormat.swiss => 'Swiss System',
      };
}

enum TournamentStatus { upcoming, live, completed }

class Tournament extends Equatable {
  const Tournament({
    required this.id,
    required this.name,
    this.season = '2026',
    this.venue = 'City Cricket Ground',
    required this.format,
    required this.rulesConfig,
    required this.startDate,
    this.endDate,
    this.status = TournamentStatus.live,
    this.teamIds = const [],
    this.teamGroups = const {},
    this.shareCode = '',
    this.pointsWin = 2,
    this.pointsTie = 1,
    this.pointsNoResult = 1,
    this.pointsLoss = 0,
  });

  final String id;
  final String name;
  final String season;
  final String venue;
  final TournamentFormat format;
  final MatchRulesConfig rulesConfig;
  final DateTime startDate;
  final DateTime? endDate;
  final TournamentStatus status;
  final List<String> teamIds;
  final Map<String, String> teamGroups; // teamId -> groupName ("A", "B")
  final String shareCode;
  final int pointsWin;
  final int pointsTie;
  final int pointsNoResult;
  final int pointsLoss;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'season': season,
        'venue': venue,
        'format': format.name,
        'preset_type': rulesConfig.presetType.name,
        'rules_config': rulesConfig.toJson(),
        'start_date': startDate.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'status': status.name,
        'share_code': shareCode,
        'points_win': pointsWin,
        'points_tie': pointsTie,
        'points_no_result': pointsNoResult,
        'points_loss': pointsLoss,
      };

  factory Tournament.fromJson(Map<String, dynamic> json,
          {List<String> teamIds = const [],
          Map<String, String> teamGroups = const {}}) =>
      Tournament(
        id: json['id'] as String,
        name: json['name'] as String,
        season: json['season'] as String? ?? '2026',
        venue: json['venue'] as String? ?? '',
        format: TournamentFormat.values.firstWhere(
          (e) => e.name == (json['format'] as String? ?? 'league'),
          orElse: () => TournamentFormat.league,
        ),
        rulesConfig: json['rules_config'] is Map<String, dynamic>
            ? MatchRulesConfig.fromJson(
                json['rules_config'] as Map<String, dynamic>)
            : MatchRulesConfig.t20(),
        startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
            DateTime.now(),
        endDate: json['end_date'] == null
            ? null
            : DateTime.tryParse(json['end_date'] as String),
        status: TournamentStatus.values.firstWhere(
          (e) => e.name == (json['status'] as String? ?? 'live'),
          orElse: () => TournamentStatus.live,
        ),
        teamIds: teamIds,
        teamGroups: teamGroups,
        shareCode: json['share_code'] as String? ?? '',
        pointsWin: (json['points_win'] as num?)?.toInt() ?? 2,
        pointsTie: (json['points_tie'] as num?)?.toInt() ?? 1,
        pointsNoResult: (json['points_no_result'] as num?)?.toInt() ?? 1,
        pointsLoss: (json['points_loss'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        season,
        venue,
        format,
        rulesConfig,
        status,
        teamIds,
        teamGroups,
        shareCode,
      ];
}

class StandingRow extends Equatable {
  const StandingRow({
    required this.teamId,
    required this.teamName,
    required this.shortName,
    required this.groupName,
    required this.played,
    required this.won,
    required this.lost,
    required this.tied,
    required this.noResult,
    required this.points,
    required this.runsFor,
    required this.ballsFor,
    required this.runsAgainst,
    required this.ballsAgainst,
    required this.nrr,
    required this.form,
  });

  final String teamId;
  final String teamName;
  final String shortName;
  final String groupName;
  final int played;
  final int won;
  final int lost;
  final int tied;
  final int noResult;
  final int points;
  final int runsFor;
  final int ballsFor; // adjusted using ICC all-out quota rule
  final int runsAgainst;
  final int ballsAgainst; // adjusted using ICC all-out quota rule
  final double nrr;
  final List<String> form; // e.g., ["W", "W", "L"]

  @override
  List<Object?> get props =>
      [teamId, played, won, lost, tied, noResult, points, nrr, form];
}

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.playerId,
    required this.playerName,
    required this.teamShortName,
    this.matches = 0,
    this.runs = 0,
    this.ballsFaced = 0,
    this.fours = 0,
    this.sixes = 0,
    this.highScore = 0,
    this.wickets = 0,
    this.ballsBowled = 0,
    this.runsConceded = 0,
    this.catches = 0,
    this.mvpPoints = 0,
  });

  final String playerId;
  final String playerName;
  final String teamShortName;
  final int matches;
  final int runs;
  final int ballsFaced;
  final int fours;
  final int sixes;
  final int highScore;
  final int wickets;
  final int ballsBowled;
  final int runsConceded;
  final int catches;
  final double mvpPoints;

  double get strikeRate => ballsFaced == 0 ? 0.0 : (runs / ballsFaced) * 100.0;
  double get economy =>
      ballsBowled == 0 ? 0.0 : (runsConceded / (ballsBowled / 6.0));
  double get bowlingAverage =>
      wickets == 0 ? 0.0 : runsConceded / wickets;

  @override
  List<Object?> get props => [
        playerId,
        runs,
        ballsFaced,
        wickets,
        runsConceded,
        catches,
        mvpPoints,
      ];
}
