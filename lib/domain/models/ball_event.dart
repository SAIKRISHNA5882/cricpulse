import 'package:equatable/equatable.dart';

enum ExtraType { none, wide, noBall, bye, legBye, penalty }

enum WicketType {
  none,
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
  hitBallTwice,
  obstructingField,
  timedOut,
  retiredOut,
  retiredHurt,
  onePitchCatch,
}

extension WicketTypeX on WicketType {
  bool get isDismissal => this != WicketType.none && this != WicketType.retiredHurt;

  bool get creditsBowler => switch (this) {
        WicketType.bowled ||
        WicketType.caught ||
        WicketType.lbw ||
        WicketType.stumped ||
        WicketType.hitWicket ||
        WicketType.onePitchCatch =>
          true,
        _ => false,
      };

  bool get allowedOnFreeHit => switch (this) {
        WicketType.runOut ||
        WicketType.hitBallTwice ||
        WicketType.obstructingField ||
        WicketType.retiredHurt ||
        WicketType.retiredOut =>
          true,
        _ => false,
      };

  /// ICC Law 21.18: On a No-Ball, batters cannot be Bowled, Caught, LBW,
  /// Stumped, or Hit Wicket — only Run Out, Hit Ball Twice, or Obstructing Field.
  bool get allowedOnNoBall => allowedOnFreeHit;

  /// ICC Law 22.7: On a Wide (non-Free-Hit), batters can be Stumped, Run Out,
  /// Hit Wicket, or Obstructing Field — never Bowled, Caught, LBW, or 1-Pitch Catch.
  bool get allowedOnWide => switch (this) {
        WicketType.runOut ||
        WicketType.stumped ||
        WicketType.hitWicket ||
        WicketType.obstructingField ||
        WicketType.retiredHurt ||
        WicketType.retiredOut =>
          true,
        _ => false,
      };

  String get displayLabel => switch (this) {
        WicketType.none => 'Not Out',
        WicketType.bowled => 'Bowled',
        WicketType.caught => 'Caught',
        WicketType.lbw => 'LBW',
        WicketType.runOut => 'Run Out',
        WicketType.stumped => 'Stumped',
        WicketType.hitWicket => 'Hit Wicket',
        WicketType.hitBallTwice => 'Hit Ball Twice',
        WicketType.obstructingField => 'Obstructing Field',
        WicketType.timedOut => 'Timed Out',
        WicketType.retiredOut => 'Retired Out',
        WicketType.retiredHurt => 'Retired Hurt',
        WicketType.onePitchCatch => '1-Pitch Catch',
      };

  String get shortCode => switch (this) {
        WicketType.bowled => 'b',
        WicketType.caught => 'c',
        WicketType.lbw => 'lbw',
        WicketType.runOut => 'run out',
        WicketType.stumped => 'st',
        WicketType.hitWicket => 'hit wkt',
        WicketType.hitBallTwice => 'hit twice',
        WicketType.obstructingField => 'obstr',
        WicketType.timedOut => 'timed out',
        WicketType.retiredOut => 'ret out',
        WicketType.retiredHurt => 'ret hurt',
        WicketType.onePitchCatch => '1p c',
        WicketType.none => '',
      };
}

enum SyncStatus { pending, synced, failed }

/// Immutable event-sourced delivery record. Aggregate scores are NEVER mutated
/// directly; [ScorecardProjector] replays non-superseded [BallEvent]s.
class BallEvent extends Equatable {
  const BallEvent({
    required this.eventUuid,
    required this.inningsId,
    required this.matchId,
    required this.sequenceNo,
    required this.overNumber,
    required this.ballInOver,
    required this.isLegalDelivery,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    this.runsOffBat = 0,
    this.extraType = ExtraType.none,
    this.extraRuns = 0,
    this.penaltyToBatting = true,
    this.wicketType = WicketType.none,
    this.dismissedPlayerId,
    this.fielderId,
    this.newBatterId,
    this.wagonWheelX,
    this.wagonWheelY,
    this.pitchMapX,
    this.pitchMapY,
    this.isFreeHit = false,
    this.isNoBallFoot = false,
    this.isSuperseded = false,
    this.supersedesEventUuid,
    this.isManualStrikeSwap = false,
    this.isRetireReturn = false,
    this.commentary = '',
    required this.clientCreatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String eventUuid;
  final String inningsId;
  final String matchId;
  final int sequenceNo;
  final int overNumber; // 0-indexed over at time of delivery
  final int ballInOver; // 1-indexed ball within over (for display)
  final bool isLegalDelivery;
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;
  final int runsOffBat;
  final ExtraType extraType;
  final int extraRuns;
  final bool penaltyToBatting;
  final WicketType wicketType;
  final String? dismissedPlayerId;
  final String? fielderId;
  final String? newBatterId;
  final double? wagonWheelX; // normalized 0.0..1.0
  final double? wagonWheelY; // normalized 0.0..1.0
  final double? pitchMapX; // normalized 0.0..1.0
  final double? pitchMapY; // normalized 0.0..1.0
  final bool isFreeHit;
  final bool isNoBallFoot;
  final bool isSuperseded;
  final String? supersedesEventUuid;
  final bool isManualStrikeSwap;
  final bool isRetireReturn;
  final String commentary;
  final DateTime clientCreatedAt;
  final SyncStatus syncStatus;

  int get totalRuns => runsOffBat + extraRuns;

  bool get isControlEvent => isManualStrikeSwap || isRetireReturn;

  /// Runs charged against the bowler (byes, leg-byes, and penalties excluded).
  int get bowlerRunsConceded {
    if (isControlEvent) return 0;
    return switch (extraType) {
      ExtraType.bye || ExtraType.legBye || ExtraType.penalty => 0,
      ExtraType.wide => extraRuns,
      ExtraType.noBall => runsOffBat + extraRuns,
      ExtraType.none => runsOffBat,
    };
  }

  /// Display chip token for Recent Balls strip (e.g., "0", "4", "6", "W", "1wd", "4nb").
  String get shortToken {
    if (isManualStrikeSwap) return 'SWAP';
    if (isRetireReturn) return 'RET';
    if (extraType == ExtraType.penalty) return '${extraRuns}P';
    if (wicketType == WicketType.retiredHurt) return 'RH';
    if (extraType == ExtraType.wide) {
      return wicketType.isDismissal
          ? '${extraRuns}wd+W'
          : extraRuns > 1
              ? '${extraRuns}wd'
              : 'WD';
    }
    if (extraType == ExtraType.noBall) {
      final total = runsOffBat + extraRuns;
      return wicketType.isDismissal ? '${total}nb+W' : '${total}nb';
    }
    if (wicketType.isDismissal) {
      return runsOffBat > 0 ? '$runsOffBat+W' : 'W';
    }
    if (extraType == ExtraType.bye) return '${extraRuns}b';
    if (extraType == ExtraType.legBye) return '${extraRuns}lb';
    return '$runsOffBat';
  }

  BallEvent copyWith({
    String? eventUuid,
    String? inningsId,
    String? matchId,
    int? sequenceNo,
    int? overNumber,
    int? ballInOver,
    bool? isLegalDelivery,
    String? strikerId,
    String? nonStrikerId,
    String? bowlerId,
    int? runsOffBat,
    ExtraType? extraType,
    int? extraRuns,
    bool? penaltyToBatting,
    WicketType? wicketType,
    String? dismissedPlayerId,
    String? fielderId,
    String? newBatterId,
    double? wagonWheelX,
    double? wagonWheelY,
    double? pitchMapX,
    double? pitchMapY,
    bool? isFreeHit,
    bool? isNoBallFoot,
    bool? isSuperseded,
    String? supersedesEventUuid,
    bool? isManualStrikeSwap,
    bool? isRetireReturn,
    String? commentary,
    DateTime? clientCreatedAt,
    SyncStatus? syncStatus,
  }) {
    return BallEvent(
      eventUuid: eventUuid ?? this.eventUuid,
      inningsId: inningsId ?? this.inningsId,
      matchId: matchId ?? this.matchId,
      sequenceNo: sequenceNo ?? this.sequenceNo,
      overNumber: overNumber ?? this.overNumber,
      ballInOver: ballInOver ?? this.ballInOver,
      isLegalDelivery: isLegalDelivery ?? this.isLegalDelivery,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      bowlerId: bowlerId ?? this.bowlerId,
      runsOffBat: runsOffBat ?? this.runsOffBat,
      extraType: extraType ?? this.extraType,
      extraRuns: extraRuns ?? this.extraRuns,
      penaltyToBatting: penaltyToBatting ?? this.penaltyToBatting,
      wicketType: wicketType ?? this.wicketType,
      dismissedPlayerId: dismissedPlayerId ?? this.dismissedPlayerId,
      fielderId: fielderId ?? this.fielderId,
      newBatterId: newBatterId ?? this.newBatterId,
      wagonWheelX: wagonWheelX ?? this.wagonWheelX,
      wagonWheelY: wagonWheelY ?? this.wagonWheelY,
      pitchMapX: pitchMapX ?? this.pitchMapX,
      pitchMapY: pitchMapY ?? this.pitchMapY,
      isFreeHit: isFreeHit ?? this.isFreeHit,
      isNoBallFoot: isNoBallFoot ?? this.isNoBallFoot,
      isSuperseded: isSuperseded ?? this.isSuperseded,
      supersedesEventUuid: supersedesEventUuid ?? this.supersedesEventUuid,
      isManualStrikeSwap: isManualStrikeSwap ?? this.isManualStrikeSwap,
      isRetireReturn: isRetireReturn ?? this.isRetireReturn,
      commentary: commentary ?? this.commentary,
      clientCreatedAt: clientCreatedAt ?? this.clientCreatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'event_uuid': eventUuid,
        'innings_id': inningsId,
        'match_id': matchId,
        'sequence_no': sequenceNo,
        'over_number': overNumber,
        'ball_in_over': ballInOver,
        'is_legal_delivery': isLegalDelivery,
        'striker_id': strikerId,
        'non_striker_id': nonStrikerId,
        'bowler_id': bowlerId,
        'runs_off_bat': runsOffBat,
        'extra_type': extraType.name,
        'extra_runs': extraRuns,
        'penalty_to_batting': penaltyToBatting,
        'wicket_type': wicketType.name,
        'dismissed_player_id': dismissedPlayerId,
        'fielder_id': fielderId,
        'new_batter_id': newBatterId,
        'wagon_wheel_x': wagonWheelX,
        'wagon_wheel_y': wagonWheelY,
        'pitch_map_x': pitchMapX,
        'pitch_map_y': pitchMapY,
        'is_free_hit': isFreeHit,
        'is_no_ball_foot': isNoBallFoot,
        'is_superseded': isSuperseded,
        'supersedes_event_uuid': supersedesEventUuid,
        'is_manual_strike_swap': isManualStrikeSwap,
        'is_retire_return': isRetireReturn,
        'commentary': commentary,
        'client_created_at': clientCreatedAt.toIso8601String(),
        'sync_status': syncStatus.name,
      };

  factory BallEvent.fromJson(Map<String, dynamic> json) => BallEvent(
        eventUuid: json['event_uuid'] as String,
        inningsId: json['innings_id'] as String,
        matchId: json['match_id'] as String,
        sequenceNo: (json['sequence_no'] as num).toInt(),
        overNumber: (json['over_number'] as num?)?.toInt() ?? 0,
        ballInOver: (json['ball_in_over'] as num?)?.toInt() ?? 0,
        isLegalDelivery: json['is_legal_delivery'] as bool? ?? true,
        strikerId: json['striker_id'] as String,
        nonStrikerId: json['non_striker_id'] as String,
        bowlerId: json['bowler_id'] as String,
        runsOffBat: (json['runs_off_bat'] as num?)?.toInt() ?? 0,
        extraType: ExtraType.values.firstWhere(
          (e) => e.name == (json['extra_type'] as String? ?? 'none'),
          orElse: () => ExtraType.none,
        ),
        extraRuns: (json['extra_runs'] as num?)?.toInt() ?? 0,
        penaltyToBatting: json['penalty_to_batting'] as bool? ?? true,
        wicketType: WicketType.values.firstWhere(
          (e) => e.name == (json['wicket_type'] as String? ?? 'none'),
          orElse: () => WicketType.none,
        ),
        dismissedPlayerId: json['dismissed_player_id'] as String?,
        fielderId: json['fielder_id'] as String?,
        newBatterId: json['new_batter_id'] as String?,
        wagonWheelX: (json['wagon_wheel_x'] as num?)?.toDouble(),
        wagonWheelY: (json['wagon_wheel_y'] as num?)?.toDouble(),
        pitchMapX: (json['pitch_map_x'] as num?)?.toDouble(),
        pitchMapY: (json['pitch_map_y'] as num?)?.toDouble(),
        isFreeHit: json['is_free_hit'] as bool? ?? false,
        isNoBallFoot: json['is_no_ball_foot'] as bool? ?? false,
        isSuperseded: json['is_superseded'] as bool? ?? false,
        supersedesEventUuid: json['supersedes_event_uuid'] as String?,
        isManualStrikeSwap: json['is_manual_strike_swap'] as bool? ?? false,
        isRetireReturn: json['is_retire_return'] as bool? ?? false,
        commentary: json['commentary'] as String? ?? '',
        clientCreatedAt: DateTime.tryParse(
                json['client_created_at'] as String? ?? '') ??
            DateTime.now(),
        syncStatus: SyncStatus.values.firstWhere(
          (e) => e.name == (json['sync_status'] as String? ?? 'pending'),
          orElse: () => SyncStatus.pending,
        ),
      );

  @override
  List<Object?> get props => [
        eventUuid,
        inningsId,
        matchId,
        sequenceNo,
        overNumber,
        ballInOver,
        isLegalDelivery,
        strikerId,
        nonStrikerId,
        bowlerId,
        runsOffBat,
        extraType,
        extraRuns,
        penaltyToBatting,
        wicketType,
        dismissedPlayerId,
        fielderId,
        newBatterId,
        wagonWheelX,
        wagonWheelY,
        pitchMapX,
        pitchMapY,
        isFreeHit,
        isNoBallFoot,
        isSuperseded,
        supersedesEventUuid,
        isManualStrikeSwap,
        isRetireReturn,
        commentary,
        syncStatus,
      ];
}
