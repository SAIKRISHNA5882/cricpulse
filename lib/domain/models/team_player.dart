import 'package:equatable/equatable.dart';

enum PlayerRole { batter, bowler, allRounder, wicketKeeper }

enum BattingStyle { rightHand, leftHand }

extension PlayerRoleX on PlayerRole {
  String get label => switch (this) {
        PlayerRole.batter => 'Batter',
        PlayerRole.bowler => 'Bowler',
        PlayerRole.allRounder => 'All-Rounder',
        PlayerRole.wicketKeeper => 'Wicket-Keeper',
      };

  String get shortLabel => switch (this) {
        PlayerRole.batter => 'BAT',
        PlayerRole.bowler => 'BOWL',
        PlayerRole.allRounder => 'AR',
        PlayerRole.wicketKeeper => 'WK',
      };
}

class Player extends Equatable {
  const Player({
    required this.id,
    required this.teamId,
    required this.fullName,
    this.jerseyNumber = 0,
    this.role = PlayerRole.allRounder,
    this.battingStyle = BattingStyle.rightHand,
    this.bowlingStyle = 'Right-arm Medium',
    this.isCaptain = false,
    this.isWicketKeeper = false,
    this.avatarColor = '#10B981',
    this.avatarUrl,
  });

  final String id;
  final String teamId;
  final String fullName;
  final int jerseyNumber;
  final PlayerRole role;
  final BattingStyle battingStyle;
  final String bowlingStyle;
  final bool isCaptain;
  final bool isWicketKeeper;
  final String avatarColor;
  /// Optional photo URL or compact offline `data:image/...;base64,...` URI.
  final String? avatarUrl;

  String get shortName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length <= 1) return fullName;
    return '${parts.first[0]}. ${parts.last}';
  }

  Player copyWith({
    String? id,
    String? teamId,
    String? fullName,
    int? jerseyNumber,
    PlayerRole? role,
    BattingStyle? battingStyle,
    String? bowlingStyle,
    bool? isCaptain,
    bool? isWicketKeeper,
    String? avatarColor,
    String? avatarUrl,
    bool clearAvatarUrl = false,
  }) =>
      Player(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        fullName: fullName ?? this.fullName,
        jerseyNumber: jerseyNumber ?? this.jerseyNumber,
        role: role ?? this.role,
        battingStyle: battingStyle ?? this.battingStyle,
        bowlingStyle: bowlingStyle ?? this.bowlingStyle,
        isCaptain: isCaptain ?? this.isCaptain,
        isWicketKeeper: isWicketKeeper ?? this.isWicketKeeper,
        avatarColor: avatarColor ?? this.avatarColor,
        avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'team_id': teamId,
        'full_name': fullName,
        'jersey_number': jerseyNumber,
        'role': role.name,
        'batting_style': battingStyle.name,
        'bowling_style': bowlingStyle,
        'is_captain': isCaptain,
        'is_wicketkeeper': isWicketKeeper,
        'avatar_color': avatarColor,
        if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        teamId: json['team_id'] as String? ?? '',
        fullName: json['full_name'] as String,
        jerseyNumber: (json['jersey_number'] as num?)?.toInt() ?? 0,
        role: PlayerRole.values.firstWhere(
          (e) => e.name == (json['role'] as String? ?? 'allRounder'),
          orElse: () => PlayerRole.allRounder,
        ),
        battingStyle: BattingStyle.values.firstWhere(
          (e) => e.name == (json['batting_style'] as String? ?? 'rightHand'),
          orElse: () => BattingStyle.rightHand,
        ),
        bowlingStyle: json['bowling_style'] as String? ?? 'Right-arm Medium',
        isCaptain: json['is_captain'] as bool? ?? false,
        isWicketKeeper: json['is_wicketkeeper'] as bool? ?? false,
        avatarColor: json['avatar_color'] as String? ?? '#10B981',
        avatarUrl: json['avatar_url'] as String?,
      );

  @override
  List<Object?> get props => [
        id,
        teamId,
        fullName,
        jerseyNumber,
        role,
        battingStyle,
        bowlingStyle,
        isCaptain,
        isWicketKeeper,
        avatarColor,
        avatarUrl,
      ];
}

class Team extends Equatable {
  const Team({
    required this.id,
    required this.name,
    required this.shortName,
    this.city = '',
    this.primaryColor = '#0EA5E9',
    this.secondaryColor = '#0F172A',
    this.players = const [],
  });

  final String id;
  final String name;
  final String shortName;
  final String city;
  final String primaryColor;
  final String secondaryColor;
  final List<Player> players;

  Team copyWith({
    String? id,
    String? name,
    String? shortName,
    String? city,
    String? primaryColor,
    String? secondaryColor,
    List<Player>? players,
  }) =>
      Team(
        id: id ?? this.id,
        name: name ?? this.name,
        shortName: shortName ?? this.shortName,
        city: city ?? this.city,
        primaryColor: primaryColor ?? this.primaryColor,
        secondaryColor: secondaryColor ?? this.secondaryColor,
        players: players ?? this.players,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'short_name': shortName,
        'city': city,
        'primary_color': primaryColor,
        'secondary_color': secondaryColor,
      };

  factory Team.fromJson(Map<String, dynamic> json,
          {List<Player> players = const []}) =>
      Team(
        id: json['id'] as String,
        name: json['name'] as String,
        shortName: json['short_name'] as String,
        city: json['city'] as String? ?? '',
        primaryColor: json['primary_color'] as String? ?? '#0EA5E9',
        secondaryColor: json['secondary_color'] as String? ?? '#0F172A',
        players: players,
      );

  @override
  List<Object?> get props => [id, name, shortName, city, primaryColor, players];
}
