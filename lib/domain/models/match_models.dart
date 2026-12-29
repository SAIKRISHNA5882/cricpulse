import 'package:equatable/equatable.dart';
import 'match_rules_config.dart';

enum MatchStatus { scheduled, live, inningsBreak, completed, abandoned, tied }

enum TossDecision { bat, bowl }

enum InningsStatus { inProgress, completed, declared, allOut }

class InningsRecord extends Equatable {
  const InningsRecord({
    required this.id,
    required this.matchId,
    required this.inningsNumber,
    required this.battingTeamId,
    required this.bowlingTeamId,
    this.status = InningsStatus.inProgress,
    this.isSuperOver = false,
    this.isDeclared = false,
    this.isFollowOn = false,
    this.maxBalls = 120,
    this.targetRuns,
    this.openingStrikerId,
    this.openingNonStrikerId,
    this.openingBowlerId,
  });

  final String id;
  final String matchId;
  final int inningsNumber;
  final String battingTeamId;
  final String bowlingTeamId;
  final InningsStatus status;
  final bool isSuperOver;
  final bool isDeclared;
  final bool isFollowOn;
  final int maxBalls;
  final int? targetRuns;
  final String? openingStrikerId;
  final String? openingNonStrikerId;
  final String? openingBowlerId;

  InningsRecord copyWith({
    InningsStatus? status,
    bool? isDeclared,
    bool? isFollowOn,
    int? maxBalls,
    int? targetRuns,
    String? openingStrikerId,
    String? openingNonStrikerId,
    String? openingBowlerId,
  }) =>
      InningsRecord(
        id: id,
        matchId: matchId,
        inningsNumber: inningsNumber,
        battingTeamId: battingTeamId,
        bowlingTeamId: bowlingTeamId,
        status: status ?? this.status,
        isSuperOver: isSuperOver,
        isDeclared: isDeclared ?? this.isDeclared,
        isFollowOn: isFollowOn ?? this.isFollowOn,
        maxBalls: maxBalls ?? this.maxBalls,
        targetRuns: targetRuns ?? this.targetRuns,
        openingStrikerId: openingStrikerId ?? this.openingStrikerId,
        openingNonStrikerId: openingNonStrikerId ?? this.openingNonStrikerId,
        openingBowlerId: openingBowlerId ?? this.openingBowlerId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'match_id': matchId,
        'innings_number': inningsNumber,
        'batting_team_id': battingTeamId,
        'bowling_team_id': bowlingTeamId,
        'status': status.name,
        'is_super_over': isSuperOver,
        'is_declared': isDeclared,
        'is_follow_on': isFollowOn,
        'max_balls': maxBalls,
        'target_runs': targetRuns,
        'opening_striker_id': openingStrikerId,
        'opening_non_striker_id': openingNonStrikerId,
        'opening_bowler_id': openingBowlerId,
      };

  factory InningsRecord.fromJson(Map<String, dynamic> json) => InningsRecord(
        id: json['id'] as String,
        matchId: json['match_id'] as String,
        inningsNumber: (json['innings_number'] as num?)?.toInt() ?? 1,
        battingTeamId: json['batting_team_id'] as String,
        bowlingTeamId: json['bowling_team_id'] as String,
        status: InningsStatus.values.firstWhere(
          (e) => e.name == (json['status'] as String? ?? 'inProgress'),
          orElse: () => InningsStatus.inProgress,
        ),
        isSuperOver: json['is_super_over'] as bool? ?? false,
        isDeclared: json['is_declared'] as bool? ?? false,
        isFollowOn: json['is_follow_on'] as bool? ?? false,
        maxBalls: (json['max_balls'] as num?)?.toInt() ?? 120,
        targetRuns: (json['target_runs'] as num?)?.toInt(),
        openingStrikerId: json['opening_striker_id'] as String?,
        openingNonStrikerId: json['opening_non_striker_id'] as String?,
        openingBowlerId: json['opening_bowler_id'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        matchId,
        inningsNumber,
        battingTeamId,
        bowlingTeamId,
        status,
        isSuperOver,
        isDeclared,
        isFollowOn,
        maxBalls,
        targetRuns,
        openingStrikerId,
        openingNonStrikerId,
        openingBowlerId,
      ];
}

class CricketMatch extends Equatable {
  const CricketMatch({
    required this.id,
    this.tournamentId,
    required this.title,
    this.stage = 'League',
    this.groupName,
    this.roundNumber = 1,
    this.matchNumber = 1,
    required this.teamAId,
    required this.teamBId,
    this.tossWinnerId,
    this.tossDecision,
    required this.rulesConfig,
    this.status = MatchStatus.scheduled,
    required this.scheduledAt,
    this.venue = 'Central Turf Arena',
    this.targetRuns,
    this.revisedTargetRuns,
    this.revisedOversBalls,
    this.dlsNotes,
    this.winnerTeamId,
    this.resultSummary = '',
    this.isSuperOver = false,
    this.parentMatchId,
    this.lockedAt,
    this.captainASignature,
    this.captainBSignature,
    this.umpireSignature,
  });

  final String id;
  final String? tournamentId;
  final String title;
  final String stage;
  final String? groupName;
  final int roundNumber;
  final int matchNumber;
  final String teamAId;
  final String teamBId;
  final String? tossWinnerId;
  final TossDecision? tossDecision;
  final MatchRulesConfig rulesConfig;
  final MatchStatus status;
  final DateTime scheduledAt;
  final String venue;
  final int? targetRuns;
  final int? revisedTargetRuns;
  final int? revisedOversBalls;
  final String? dlsNotes;
  final String? winnerTeamId;
  final String resultSummary;
  final bool isSuperOver;
  final String? parentMatchId;
  final DateTime? lockedAt;
  final String? captainASignature;
  final String? captainBSignature;
  final String? umpireSignature;

  bool get isLocked => lockedAt != null;

  CricketMatch copyWith({
    String? tossWinnerId,
    TossDecision? tossDecision,
    MatchRulesConfig? rulesConfig,
    MatchStatus? status,
    int? targetRuns,
    int? revisedTargetRuns,
    int? revisedOversBalls,
    String? dlsNotes,
    String? winnerTeamId,
    String? resultSummary,
    DateTime? lockedAt,
    String? captainASignature,
    String? captainBSignature,
    String? umpireSignature,
    String? venue,
    DateTime? scheduledAt,
  }) =>
      CricketMatch(
        id: id,
        tournamentId: tournamentId,
        title: title,
        stage: stage,
        groupName: groupName,
        roundNumber: roundNumber,
        matchNumber: matchNumber,
        teamAId: teamAId,
        teamBId: teamBId,
        tossWinnerId: tossWinnerId ?? this.tossWinnerId,
        tossDecision: tossDecision ?? this.tossDecision,
        rulesConfig: rulesConfig ?? this.rulesConfig,
        status: status ?? this.status,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        venue: venue ?? this.venue,
        targetRuns: targetRuns ?? this.targetRuns,
        revisedTargetRuns: revisedTargetRuns ?? this.revisedTargetRuns,
        revisedOversBalls: revisedOversBalls ?? this.revisedOversBalls,
        dlsNotes: dlsNotes ?? this.dlsNotes,
        winnerTeamId: winnerTeamId ?? this.winnerTeamId,
        resultSummary: resultSummary ?? this.resultSummary,
        isSuperOver: isSuperOver,
        parentMatchId: parentMatchId,
        lockedAt: lockedAt ?? this.lockedAt,
        captainASignature: captainASignature ?? this.captainASignature,
        captainBSignature: captainBSignature ?? this.captainBSignature,
        umpireSignature: umpireSignature ?? this.umpireSignature,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tournament_id': tournamentId,
        'title': title,
        'stage': stage,
        'group_name': groupName,
        'round_number': roundNumber,
        'match_number': matchNumber,
        'team_a_id': teamAId,
        'team_b_id': teamBId,
        'toss_winner_id': tossWinnerId,
        'toss_decision': tossDecision?.name,
        'rules_config': rulesConfig.toJson(),
        'status': status.name,
        'scheduled_at': scheduledAt.toIso8601String(),
        'venue': venue,
        'target_runs': targetRuns,
        'revised_target_runs': revisedTargetRuns,
        'revised_overs_balls': revisedOversBalls,
        'dls_notes': dlsNotes,
        'winner_team_id': winnerTeamId,
        'result_summary': resultSummary,
        'is_super_over': isSuperOver,
        'parent_match_id': parentMatchId,
        'locked_at': lockedAt?.toIso8601String(),
        'captain_a_signature': captainASignature,
        'captain_b_signature': captainBSignature,
        'umpire_signature': umpireSignature,
      };

  factory CricketMatch.fromJson(Map<String, dynamic> json) => CricketMatch(
        id: json['id'] as String,
        tournamentId: json['tournament_id'] as String?,
        title: json['title'] as String,
        stage: json['stage'] as String? ?? 'League',
        groupName: json['group_name'] as String?,
        roundNumber: (json['round_number'] as num?)?.toInt() ?? 1,
        matchNumber: (json['match_number'] as num?)?.toInt() ?? 1,
        teamAId: json['team_a_id'] as String,
        teamBId: json['team_b_id'] as String,
        tossWinnerId: json['toss_winner_id'] as String?,
        tossDecision: json['toss_decision'] == null
            ? null
            : TossDecision.values.firstWhere(
                (e) => e.name == json['toss_decision'],
                orElse: () => TossDecision.bat,
              ),
        rulesConfig: json['rules_config'] is Map<String, dynamic>
            ? MatchRulesConfig.fromJson(
                json['rules_config'] as Map<String, dynamic>)
            : MatchRulesConfig.t20(),
        status: MatchStatus.values.firstWhere(
          (e) => e.name == (json['status'] as String? ?? 'scheduled'),
          orElse: () => MatchStatus.scheduled,
        ),
        scheduledAt:
            DateTime.tryParse(json['scheduled_at'] as String? ?? '') ??
                DateTime.now(),
        venue: json['venue'] as String? ?? '',
        targetRuns: (json['target_runs'] as num?)?.toInt(),
        revisedTargetRuns: (json['revised_target_runs'] as num?)?.toInt(),
        revisedOversBalls: (json['revised_overs_balls'] as num?)?.toInt(),
        dlsNotes: json['dls_notes'] as String?,
        winnerTeamId: json['winner_team_id'] as String?,
        resultSummary: json['result_summary'] as String? ?? '',
        isSuperOver: json['is_super_over'] as bool? ?? false,
        parentMatchId: json['parent_match_id'] as String?,
        lockedAt: json['locked_at'] == null
            ? null
            : DateTime.tryParse(json['locked_at'] as String),
        captainASignature: json['captain_a_signature'] as String?,
        captainBSignature: json['captain_b_signature'] as String?,
        umpireSignature: json['umpire_signature'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        tournamentId,
        title,
        stage,
        groupName,
        roundNumber,
        matchNumber,
        teamAId,
        teamBId,
        tossWinnerId,
        tossDecision,
        rulesConfig,
        status,
        venue,
        targetRuns,
        revisedTargetRuns,
        revisedOversBalls,
        dlsNotes,
        winnerTeamId,
        resultSummary,
        isSuperOver,
        lockedAt,
        captainASignature,
        captainBSignature,
        umpireSignature,
      ];
}
