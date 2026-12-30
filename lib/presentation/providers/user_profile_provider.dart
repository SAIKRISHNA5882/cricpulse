import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserProfileRole { player, umpire, scorer, organizer }

extension UserProfileRoleX on UserProfileRole {
  String get label => switch (this) {
        UserProfileRole.player => 'Player',
        UserProfileRole.umpire => 'Umpire',
        UserProfileRole.scorer => 'Scorer',
        UserProfileRole.organizer => 'Organizer',
      };
}

class UserProfileData {
  const UserProfileData({
    this.displayName = 'Official Scorer',
    this.role = UserProfileRole.player,
    this.city = '',
    this.teamName = '',
    this.instagramHandle = '',
    this.avatarUrl,
    this.linkedPlayerId,
    this.extraUmpiredMatches = 0,
    this.founderName = 'Sai Krishna',
    this.founderInstagram = '',
    this.founderBio = 'Creator & Developer of CricPulse — built for local cricket players, umpires, scorers & tournaments.',
  });

  final String displayName;
  final UserProfileRole role;
  final String city;
  final String teamName;
  final String instagramHandle;
  final String? avatarUrl;
  final String? linkedPlayerId;
  final int extraUmpiredMatches;
  final String founderName;
  final String founderInstagram;
  final String founderBio;

  UserProfileData copyWith({
    String? displayName,
    UserProfileRole? role,
    String? city,
    String? teamName,
    String? instagramHandle,
    String? avatarUrl,
    bool clearAvatar = false,
    String? linkedPlayerId,
    bool clearLinkedPlayer = false,
    int? extraUmpiredMatches,
    String? founderName,
    String? founderInstagram,
    String? founderBio,
  }) =>
      UserProfileData(
        displayName: displayName ?? this.displayName,
        role: role ?? this.role,
        city: city ?? this.city,
        teamName: teamName ?? this.teamName,
        instagramHandle: instagramHandle ?? this.instagramHandle,
        avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
        linkedPlayerId:
            clearLinkedPlayer ? null : (linkedPlayerId ?? this.linkedPlayerId),
        extraUmpiredMatches: extraUmpiredMatches ?? this.extraUmpiredMatches,
        founderName: founderName ?? this.founderName,
        founderInstagram: founderInstagram ?? this.founderInstagram,
        founderBio: founderBio ?? this.founderBio,
      );

  Map<String, dynamic> toJson() => {
        'display_name': displayName,
        'role': role.name,
        'city': city,
        'team_name': teamName,
        'instagram_handle': instagramHandle,
        if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
        if (linkedPlayerId != null && linkedPlayerId!.isNotEmpty)
          'linked_player_id': linkedPlayerId,
        'extra_umpired_matches': extraUmpiredMatches,
        'founder_name': founderName,
        'founder_instagram': founderInstagram,
        'founder_bio': founderBio,
      };

  factory UserProfileData.fromJson(Map<String, dynamic> json) =>
      UserProfileData(
        displayName: json['display_name'] as String? ?? 'Official Scorer',
        role: UserProfileRole.values.firstWhere(
          (e) => e.name == (json['role'] as String? ?? 'player'),
          orElse: () => UserProfileRole.player,
        ),
        city: json['city'] as String? ?? '',
        teamName: json['team_name'] as String? ?? '',
        instagramHandle: json['instagram_handle'] as String? ?? '',
        avatarUrl: json['avatar_url'] as String?,
        linkedPlayerId: json['linked_player_id'] as String?,
        extraUmpiredMatches:
            (json['extra_umpired_matches'] as num?)?.toInt() ?? 0,
        founderName: json['founder_name'] as String? ?? 'Sai Krishna',
        founderInstagram: json['founder_instagram'] as String? ?? '',
        founderBio: json['founder_bio'] as String? ??
            'Creator & Developer of CricPulse — built for local cricket players, umpires, scorers & tournaments.',
      );
}

class UserProfileNotifier extends Notifier<UserProfileData> {
  static const _storageKey = 'cricpulse_user_profile_v1';

  @override
  UserProfileData build() {
    _load();
    return const UserProfileData();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        state = UserProfileData.fromJson(json);
      }
    } catch (_) {
      // Keep defaults on malformed cache
    }
  }

  Future<void> _persist(UserProfileData next) async {
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(next.toJson()));
    } catch (_) {
      // Non-fatal on restricted storage
    }
  }

  Future<void> updateProfile({
    String? displayName,
    UserProfileRole? role,
    String? city,
    String? teamName,
    String? instagramHandle,
    String? linkedPlayerId,
    bool clearLinkedPlayer = false,
    int? extraUmpiredMatches,
  }) =>
      _persist(state.copyWith(
        displayName: displayName,
        role: role,
        city: city,
        teamName: teamName,
        instagramHandle: instagramHandle,
        linkedPlayerId: linkedPlayerId,
        clearLinkedPlayer: clearLinkedPlayer,
        extraUmpiredMatches: extraUmpiredMatches,
      ));

  Future<void> updateAvatar(String? avatarUrl, {bool clear = false}) =>
      _persist(state.copyWith(avatarUrl: avatarUrl, clearAvatar: clear));

  Future<void> updateFounderInfo({
    String? name,
    String? instagram,
    String? bio,
  }) =>
      _persist(state.copyWith(
        founderName: name,
        founderInstagram: instagram,
        founderBio: bio,
      ));
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfileData>(
  UserProfileNotifier.new,
);
