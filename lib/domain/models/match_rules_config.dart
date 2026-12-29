import 'package:equatable/equatable.dart';

enum MatchPresetType { boxTurf, tapeBall, t20, odi, multiDayTest, custom }

enum FreeHitRule { none, allNoBalls, footNoBallsOnly }

enum TieBreakerRule { superOver, bowlOut, shared }

class PowerplayPhase extends Equatable {
  const PowerplayPhase({
    required this.name,
    required this.startOver,
    required this.endOver,
    required this.maxFieldersOutside,
  });

  final String name;
  final int startOver; // 1-indexed inclusive
  final int endOver; // 1-indexed inclusive
  final int maxFieldersOutside;

  bool containsOver(int zeroIndexedOver) {
    final oneIndexed = zeroIndexedOver + 1;
    return oneIndexed >= startOver && oneIndexed <= endOver;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'start_over': startOver,
        'end_over': endOver,
        'max_fielders_outside': maxFieldersOutside,
      };

  factory PowerplayPhase.fromJson(Map<String, dynamic> json) => PowerplayPhase(
        name: json['name'] as String? ?? 'P1',
        startOver: (json['start_over'] as num?)?.toInt() ?? 1,
        endOver: (json['end_over'] as num?)?.toInt() ?? 6,
        maxFieldersOutside:
            (json['max_fielders_outside'] as num?)?.toInt() ?? 2,
      );

  @override
  List<Object?> get props => [name, startOver, endOver, maxFieldersOutside];
}

/// Configurable rule specification serialized to/from JSON (`MatchRulesConfig`).
/// Powers Box/Turf, Tape-Ball, T20, ODI, Multi-Day/Test, and custom formats.
class MatchRulesConfig extends Equatable {
  const MatchRulesConfig({
    required this.presetType,
    required this.presetLabel,
    required this.oversPerInnings,
    required this.ballsPerOver,
    required this.playersPerTeam,
    required this.maxOversPerBowler,
    required this.inningsPerTeam,
    required this.wideRuns,
    required this.noBallRuns,
    required this.reballOnWide,
    required this.reballOnNoBall,
    required this.freeHitRule,
    required this.allowLastManBatting,
    required this.allowOnePitchCatch,
    required this.allowWallRuns,
    required this.wallRunsValue,
    required this.allowDeclarations,
    required this.allowFollowOn,
    required this.followOnDeficitRuns,
    required this.tieBreaker,
    required this.powerplays,
    required this.dlsEnabled,
  });

  final MatchPresetType presetType;
  final String presetLabel;
  final int oversPerInnings; // 0 = unlimited (Multi-Day / Test)
  final int ballsPerOver;
  final int playersPerTeam;
  final int maxOversPerBowler; // 0 = unlimited
  final int inningsPerTeam; // 1 for limited overs, 2 for Test
  final int wideRuns;
  final int noBallRuns;
  final bool reballOnWide;
  final bool reballOnNoBall;
  final FreeHitRule freeHitRule;
  final bool allowLastManBatting;
  final bool allowOnePitchCatch;
  final bool allowWallRuns;
  final int wallRunsValue;
  final bool allowDeclarations;
  final bool allowFollowOn;
  final int followOnDeficitRuns;
  final TieBreakerRule tieBreaker;
  final List<PowerplayPhase> powerplays;
  final bool dlsEnabled;

  int get maxBallsPerInnings =>
      oversPerInnings <= 0 ? 0 : oversPerInnings * ballsPerOver;

  int get maxWicketsPerInnings =>
      allowLastManBatting ? playersPerTeam : (playersPerTeam - 1).clamp(1, 10);

  bool get isMultiDay => inningsPerTeam >= 2 || oversPerInnings == 0;

  PowerplayPhase? activePowerplay(int zeroIndexedOver) {
    for (final p in powerplays) {
      if (p.containsOver(zeroIndexedOver)) return p;
    }
    return null;
  }

  /// Factory presets
  factory MatchRulesConfig.t20() => const MatchRulesConfig(
        presetType: MatchPresetType.t20,
        presetLabel: 'T20',
        oversPerInnings: 20,
        ballsPerOver: 6,
        playersPerTeam: 11,
        maxOversPerBowler: 4,
        inningsPerTeam: 1,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.allNoBalls,
        allowLastManBatting: false,
        allowOnePitchCatch: false,
        allowWallRuns: false,
        wallRunsValue: 1,
        allowDeclarations: false,
        allowFollowOn: false,
        followOnDeficitRuns: 0,
        tieBreaker: TieBreakerRule.superOver,
        powerplays: [
          PowerplayPhase(
              name: 'P1', startOver: 1, endOver: 6, maxFieldersOutside: 2),
        ],
        dlsEnabled: true,
      );

  factory MatchRulesConfig.odi() => const MatchRulesConfig(
        presetType: MatchPresetType.odi,
        presetLabel: 'ODI (50 Ov)',
        oversPerInnings: 50,
        ballsPerOver: 6,
        playersPerTeam: 11,
        maxOversPerBowler: 10,
        inningsPerTeam: 1,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.allNoBalls,
        allowLastManBatting: false,
        allowOnePitchCatch: false,
        allowWallRuns: false,
        wallRunsValue: 1,
        allowDeclarations: false,
        allowFollowOn: false,
        followOnDeficitRuns: 0,
        tieBreaker: TieBreakerRule.superOver,
        powerplays: [
          PowerplayPhase(
              name: 'P1', startOver: 1, endOver: 10, maxFieldersOutside: 2),
          PowerplayPhase(
              name: 'P2', startOver: 11, endOver: 40, maxFieldersOutside: 4),
          PowerplayPhase(
              name: 'P3', startOver: 41, endOver: 50, maxFieldersOutside: 5),
        ],
        dlsEnabled: true,
      );

  factory MatchRulesConfig.boxTurf({
    int overs = 8,
    int players = 7,
    bool lastManStanding = true,
  }) =>
      MatchRulesConfig(
        presetType: MatchPresetType.boxTurf,
        presetLabel: 'Box / Turf',
        oversPerInnings: overs,
        ballsPerOver: 6,
        playersPerTeam: players.clamp(6, 11),
        maxOversPerBowler: (overs / 3).ceil().clamp(1, overs),
        inningsPerTeam: 1,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.footNoBallsOnly,
        allowLastManBatting: lastManStanding,
        allowOnePitchCatch: true,
        allowWallRuns: true,
        wallRunsValue: 2,
        allowDeclarations: false,
        allowFollowOn: false,
        followOnDeficitRuns: 0,
        tieBreaker: TieBreakerRule.superOver,
        powerplays: const [
          PowerplayPhase(
              name: 'P1', startOver: 1, endOver: 2, maxFieldersOutside: 2),
        ],
        dlsEnabled: false,
      );

  factory MatchRulesConfig.tapeBall({
    int overs = 10,
    TieBreakerRule tieBreaker = TieBreakerRule.bowlOut,
  }) =>
      MatchRulesConfig(
        presetType: MatchPresetType.tapeBall,
        presetLabel: 'Tape-Ball / Gully',
        oversPerInnings: overs,
        ballsPerOver: 6,
        playersPerTeam: 8,
        maxOversPerBowler: (overs / 3).ceil().clamp(1, overs),
        inningsPerTeam: 1,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.allNoBalls,
        allowLastManBatting: true,
        allowOnePitchCatch: true,
        allowWallRuns: false,
        wallRunsValue: 1,
        allowDeclarations: false,
        allowFollowOn: false,
        followOnDeficitRuns: 0,
        tieBreaker: tieBreaker,
        powerplays: const [
          PowerplayPhase(
              name: 'P1', startOver: 1, endOver: 3, maxFieldersOutside: 2),
        ],
        dlsEnabled: false,
      );

  factory MatchRulesConfig.multiDayTest({int followOnDeficit = 200}) =>
      MatchRulesConfig(
        presetType: MatchPresetType.multiDayTest,
        presetLabel: 'Multi-Day / Test',
        oversPerInnings: 90,
        ballsPerOver: 6,
        playersPerTeam: 11,
        maxOversPerBowler: 0,
        inningsPerTeam: 2,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.none,
        allowLastManBatting: false,
        allowOnePitchCatch: false,
        allowWallRuns: false,
        wallRunsValue: 1,
        allowDeclarations: true,
        allowFollowOn: true,
        followOnDeficitRuns: followOnDeficit,
        tieBreaker: TieBreakerRule.shared,
        powerplays: const [],
        dlsEnabled: false,
      );

  factory MatchRulesConfig.superOver() => const MatchRulesConfig(
        presetType: MatchPresetType.custom,
        presetLabel: 'Super Over',
        oversPerInnings: 1,
        ballsPerOver: 6,
        playersPerTeam: 3, // 2 wickets ends a super over
        maxOversPerBowler: 1,
        inningsPerTeam: 1,
        wideRuns: 1,
        noBallRuns: 1,
        reballOnWide: true,
        reballOnNoBall: true,
        freeHitRule: FreeHitRule.allNoBalls,
        allowLastManBatting: false,
        allowOnePitchCatch: false,
        allowWallRuns: false,
        wallRunsValue: 1,
        allowDeclarations: false,
        allowFollowOn: false,
        followOnDeficitRuns: 0,
        tieBreaker: TieBreakerRule.superOver,
        powerplays: [],
        dlsEnabled: false,
      );

  factory MatchRulesConfig.fromPreset(MatchPresetType preset) {
    switch (preset) {
      case MatchPresetType.boxTurf:
        return MatchRulesConfig.boxTurf();
      case MatchPresetType.tapeBall:
        return MatchRulesConfig.tapeBall();
      case MatchPresetType.t20:
        return MatchRulesConfig.t20();
      case MatchPresetType.odi:
        return MatchRulesConfig.odi();
      case MatchPresetType.multiDayTest:
        return MatchRulesConfig.multiDayTest();
      case MatchPresetType.custom:
        return MatchRulesConfig.t20().copyWith(
          presetType: MatchPresetType.custom,
          presetLabel: 'Custom',
        );
    }
  }

  MatchRulesConfig copyWith({
    MatchPresetType? presetType,
    String? presetLabel,
    int? oversPerInnings,
    int? ballsPerOver,
    int? playersPerTeam,
    int? maxOversPerBowler,
    int? inningsPerTeam,
    int? wideRuns,
    int? noBallRuns,
    bool? reballOnWide,
    bool? reballOnNoBall,
    FreeHitRule? freeHitRule,
    bool? allowLastManBatting,
    bool? allowOnePitchCatch,
    bool? allowWallRuns,
    int? wallRunsValue,
    bool? allowDeclarations,
    bool? allowFollowOn,
    int? followOnDeficitRuns,
    TieBreakerRule? tieBreaker,
    List<PowerplayPhase>? powerplays,
    bool? dlsEnabled,
  }) {
    return MatchRulesConfig(
      presetType: presetType ?? this.presetType,
      presetLabel: presetLabel ?? this.presetLabel,
      oversPerInnings: oversPerInnings ?? this.oversPerInnings,
      ballsPerOver: ballsPerOver ?? this.ballsPerOver,
      playersPerTeam: playersPerTeam ?? this.playersPerTeam,
      maxOversPerBowler: maxOversPerBowler ?? this.maxOversPerBowler,
      inningsPerTeam: inningsPerTeam ?? this.inningsPerTeam,
      wideRuns: wideRuns ?? this.wideRuns,
      noBallRuns: noBallRuns ?? this.noBallRuns,
      reballOnWide: reballOnWide ?? this.reballOnWide,
      reballOnNoBall: reballOnNoBall ?? this.reballOnNoBall,
      freeHitRule: freeHitRule ?? this.freeHitRule,
      allowLastManBatting: allowLastManBatting ?? this.allowLastManBatting,
      allowOnePitchCatch: allowOnePitchCatch ?? this.allowOnePitchCatch,
      allowWallRuns: allowWallRuns ?? this.allowWallRuns,
      wallRunsValue: wallRunsValue ?? this.wallRunsValue,
      allowDeclarations: allowDeclarations ?? this.allowDeclarations,
      allowFollowOn: allowFollowOn ?? this.allowFollowOn,
      followOnDeficitRuns: followOnDeficitRuns ?? this.followOnDeficitRuns,
      tieBreaker: tieBreaker ?? this.tieBreaker,
      powerplays: powerplays ?? this.powerplays,
      dlsEnabled: dlsEnabled ?? this.dlsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'preset_type': presetType.name,
        'preset_label': presetLabel,
        'overs_per_innings': oversPerInnings,
        'balls_per_over': ballsPerOver,
        'players_per_team': playersPerTeam,
        'max_overs_per_bowler': maxOversPerBowler,
        'innings_per_team': inningsPerTeam,
        'wide_runs': wideRuns,
        'no_ball_runs': noBallRuns,
        'reball_on_wide': reballOnWide,
        'reball_on_no_ball': reballOnNoBall,
        'free_hit_rule': freeHitRule.name,
        'allow_last_man_batting': allowLastManBatting,
        'allow_one_pitch_catch': allowOnePitchCatch,
        'allow_wall_runs': allowWallRuns,
        'wall_runs_value': wallRunsValue,
        'allow_declarations': allowDeclarations,
        'allow_follow_on': allowFollowOn,
        'follow_on_deficit_runs': followOnDeficitRuns,
        'tie_breaker': tieBreaker.name,
        'powerplays': powerplays.map((p) => p.toJson()).toList(),
        'dls_enabled': dlsEnabled,
      };

  factory MatchRulesConfig.fromJson(Map<String, dynamic> json) {
    final presetName = json['preset_type'] as String? ?? 't20';
    final freeHitName = json['free_hit_rule'] as String? ?? 'allNoBalls';
    final tieName = json['tie_breaker'] as String? ?? 'superOver';
    final ppList = (json['powerplays'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(PowerplayPhase.fromJson)
            .toList() ??
        const [];

    return MatchRulesConfig(
      presetType: MatchPresetType.values.firstWhere(
        (e) => e.name == presetName,
        orElse: () => MatchPresetType.t20,
      ),
      presetLabel: json['preset_label'] as String? ?? 'T20',
      oversPerInnings: (json['overs_per_innings'] as num?)?.toInt() ?? 20,
      ballsPerOver: (json['balls_per_over'] as num?)?.toInt() ?? 6,
      playersPerTeam: (json['players_per_team'] as num?)?.toInt() ?? 11,
      maxOversPerBowler: (json['max_overs_per_bowler'] as num?)?.toInt() ?? 4,
      inningsPerTeam: (json['innings_per_team'] as num?)?.toInt() ?? 1,
      wideRuns: (json['wide_runs'] as num?)?.toInt() ?? 1,
      noBallRuns: (json['no_ball_runs'] as num?)?.toInt() ?? 1,
      reballOnWide: json['reball_on_wide'] as bool? ?? true,
      reballOnNoBall: json['reball_on_no_ball'] as bool? ?? true,
      freeHitRule: FreeHitRule.values.firstWhere(
        (e) => e.name == freeHitName,
        orElse: () => FreeHitRule.allNoBalls,
      ),
      allowLastManBatting: json['allow_last_man_batting'] as bool? ?? false,
      allowOnePitchCatch: json['allow_one_pitch_catch'] as bool? ?? false,
      allowWallRuns: json['allow_wall_runs'] as bool? ?? false,
      wallRunsValue: (json['wall_runs_value'] as num?)?.toInt() ?? 2,
      allowDeclarations: json['allow_declarations'] as bool? ?? false,
      allowFollowOn: json['allow_follow_on'] as bool? ?? false,
      followOnDeficitRuns:
          (json['follow_on_deficit_runs'] as num?)?.toInt() ?? 200,
      tieBreaker: TieBreakerRule.values.firstWhere(
        (e) => e.name == tieName,
        orElse: () => TieBreakerRule.superOver,
      ),
      powerplays: ppList,
      dlsEnabled: json['dls_enabled'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
        presetType,
        presetLabel,
        oversPerInnings,
        ballsPerOver,
        playersPerTeam,
        maxOversPerBowler,
        inningsPerTeam,
        wideRuns,
        noBallRuns,
        reballOnWide,
        reballOnNoBall,
        freeHitRule,
        allowLastManBatting,
        allowOnePitchCatch,
        allowWallRuns,
        wallRunsValue,
        allowDeclarations,
        allowFollowOn,
        followOnDeficitRuns,
        tieBreaker,
        powerplays,
        dlsEnabled,
      ];
}
