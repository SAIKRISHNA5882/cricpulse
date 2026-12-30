import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/avatar_helper.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/team_player.dart';
import '../providers/app_providers.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/app_shell.dart';
import '../widgets/player_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _teamCtrl = TextEditingController();
  final _instaCtrl = TextEditingController();
  final _extraUmpireCtrl = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _teamCtrl.dispose();
    _instaCtrl.dispose();
    _extraUmpireCtrl.dispose();
    super.dispose();
  }

  void _startEdit(UserProfileData profile, String fallbackName) {
    _nameCtrl.text = profile.displayName.isNotEmpty ? profile.displayName : fallbackName;
    _cityCtrl.text = profile.city;
    _teamCtrl.text = profile.teamName;
    _instaCtrl.text = profile.instagramHandle;
    _extraUmpireCtrl.text = '${profile.extraUmpiredMatches}';
    setState(() => _editing = true);
  }

  Future<void> _pickPhoto(UserProfileData profile) async {
    try {
      final dataUrl = await AvatarHelper.pickPhotoAsDataUrl();
      if (dataUrl == null) return;
      await ref.read(userProfileProvider.notifier).updateAvatar(dataUrl);
      if (profile.linkedPlayerId != null && profile.linkedPlayerId!.isNotEmpty) {
        await ref.read(appDataProvider.notifier).updatePlayerAvatar(
              playerId: profile.linkedPlayerId!,
              avatarUrl: dataUrl,
            );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final auth = ref.watch(authProvider);
    final appData = ref.watch(appDataProvider);

    final effectiveName =
        profile.displayName.isNotEmpty && profile.displayName != 'Official Scorer'
            ? profile.displayName
            : auth.displayName;

    // Collect all players across teams to optionally link career stats
    final allPlayers = <Player>[];
    for (final t in appData.teams) {
      allPlayers.addAll(t.players);
    }

    // Resolve linked player stats
    final linkedPlayer = profile.linkedPlayerId != null
        ? appData.playerById(profile.linkedPlayerId)
        : allPlayers
            .where((p) =>
                p.fullName.toLowerCase().trim() ==
                effectiveName.toLowerCase().trim())
            .firstOrNull;

    final leaderboards = appData.leaderboards();
    final playerStats = linkedPlayer != null
        ? leaderboards.where((e) => e.playerId == linkedPlayer.id).firstOrNull
        : null;

    // Matches & Tournaments played by linked player
    final playedMatches = linkedPlayer == null
        ? <CricketMatch>[]
        : appData.matches.where((m) {
            final inns = appData.inningsForMatch(m.id);
            final batOrBowlIds = appData.ballEvents
                .where((e) => !e.isSuperseded && e.matchId == m.id)
                .expand((e) => [e.strikerId, e.nonStrikerId, e.bowlerId])
                .toSet();
            final inOpeners = inns.any((i) =>
                i.openingStrikerId == linkedPlayer.id ||
                i.openingNonStrikerId == linkedPlayer.id ||
                i.openingBowlerId == linkedPlayer.id);
            return batOrBowlIds.contains(linkedPlayer.id) || inOpeners;
          }).toList();

    final playedTournamentIds = playedMatches
        .map((m) => m.tournamentId)
        .whereType<String>()
        .toSet();
    final playedTournaments = appData.tournaments
        .where((t) =>
            playedTournamentIds.contains(t.id) ||
            (linkedPlayer != null && t.teamIds.contains(linkedPlayer.teamId)))
        .toList();

    // Matches umpired (auto-matched from Umpire Sign-Off names)
    final umpiredMatches = appData.matches.where((m) {
      final sig = (m.umpireSignature ?? '').trim().toLowerCase();
      final me = effectiveName.trim().toLowerCase();
      return sig.isNotEmpty && me.isNotEmpty && (sig == me || sig.contains(me));
    }).toList();

    final totalUmpired = umpiredMatches.length + profile.extraUmpiredMatches;
    final avatarToShow = profile.avatarUrl ?? linkedPlayer?.avatarUrl;

    return AppShell(
      title: 'My Profile',
      showBack: true,
      maxWidth: 860,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Hero Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PlayerAvatar(
                        name: effectiveName,
                        avatarUrl: avatarToShow,
                        radius: 40,
                        highlight: true,
                        showEditBadge: true,
                        onTap: () => _pickPhoto(profile),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              effectiveName,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: CricColors.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: CricColors.royalBlue,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    profile.role.label.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                                if (profile.city.isNotEmpty)
                                  Text(
                                    '📍 ${profile.city}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: CricColors.secondaryInk,
                                    ),
                                  ),
                              ],
                            ),
                            if (profile.teamName.isNotEmpty ||
                                profile.instagramHandle.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                children: [
                                  if (profile.teamName.isNotEmpty)
                                    Text(
                                      'Team: ${profile.teamName}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: CricColors.secondaryInk,
                                      ),
                                    ),
                                  if (profile.instagramHandle.isNotEmpty)
                                    Text(
                                      '@${profile.instagramHandle.replaceFirst('@', '')}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: CricColors.blazeOrange,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickPhoto(profile),
                        icon: const Icon(Icons.add_a_photo_rounded, size: 15),
                        label: Text(
                            avatarToShow != null && avatarToShow.isNotEmpty
                                ? 'Change Photo'
                                : 'Add Photo'),
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          if (_editing) {
                            setState(() => _editing = false);
                          } else {
                            _startEdit(profile, auth.displayName);
                          }
                        },
                        icon: Icon(
                          _editing ? Icons.close_rounded : Icons.edit_rounded,
                          size: 15,
                        ),
                        label: Text(_editing ? 'Cancel' : 'Edit Profile'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/auth'),
                        icon: const Icon(Icons.switch_account_rounded, size: 15),
                        label: const Text('Account / Sign In'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Edit Form
          if (_editing) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Update Profile Details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Your Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your Role',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CricColors.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: UserProfileRole.values
                          .map((r) => ChoiceChip(
                                label: Text(r.label),
                                selected: profile.role == r,
                                onSelected: (_) => ref
                                    .read(userProfileProvider.notifier)
                                    .updateProfile(role: r),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'City / Village',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _teamCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Team Name',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _instaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instagram Handle (optional)',
                        hintText: 'e.g. @saikrishna_cricket',
                        prefixIcon: Icon(Icons.camera_alt_outlined),
                      ),
                    ),
                    if (allPlayers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('link-${profile.linkedPlayerId}'),
                        initialValue: allPlayers
                                .any((p) => p.id == profile.linkedPlayerId)
                            ? profile.linkedPlayerId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Link My Player Stats (optional)',
                          prefixIcon: Icon(Icons.sports_cricket_rounded),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Not linked (auto-match by name)'),
                          ),
                          ...allPlayers.map((p) {
                            final tm = appData.teamById(p.teamId);
                            return DropdownMenuItem<String?>(
                              value: p.id,
                              child: Text(
                                '${p.fullName} (${tm?.shortName ?? ''})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }),
                        ],
                        onChanged: (v) => ref
                            .read(userProfileProvider.notifier)
                            .updateProfile(
                              linkedPlayerId: v,
                              clearLinkedPlayer: v == null,
                            ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _extraUmpireCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Previous Umpired Matches (outside this app)',
                        prefixIcon: Icon(Icons.gavel_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final extra =
                              int.tryParse(_extraUmpireCtrl.text.trim()) ?? 0;
                          final cleanName = _nameCtrl.text.trim();
                          await ref
                              .read(userProfileProvider.notifier)
                              .updateProfile(
                                displayName: cleanName.isEmpty
                                    ? effectiveName
                                    : cleanName,
                                city: _cityCtrl.text.trim(),
                                teamName: _teamCtrl.text.trim(),
                                instagramHandle: _instaCtrl.text.trim(),
                                extraUmpiredMatches: extra.clamp(0, 9999),
                              );
                          if (cleanName.isNotEmpty) {
                            await ref
                                .read(authProvider.notifier)
                                .updateDisplayName(cleanName);
                          }
                          if (mounted) {
                            setState(() => _editing = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Profile saved!')),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Save Profile'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Career Summary Grid (shows BOTH Player stats & Umpire stats clearly!)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ProfileStatCard(
                label: 'Tournaments Played',
                value: '${playedTournaments.length}',
                icon: Icons.emoji_events_rounded,
                accent: CricColors.blazeOrange,
              ),
              _ProfileStatCard(
                label: 'Matches Played',
                value: '${playedMatches.length}',
                icon: Icons.sports_cricket_rounded,
                accent: CricColors.royalBlue,
              ),
              _ProfileStatCard(
                label: 'Matches Umpired',
                value: '$totalUmpired',
                icon: Icons.verified_user_rounded,
                accent: CricColors.subtlePositive,
              ),
              _ProfileStatCard(
                label: 'Runs Scored',
                value: '${playerStats?.runs ?? 0}',
                icon: Icons.bolt_rounded,
                accent: CricColors.blazeOrange,
              ),
              _ProfileStatCard(
                label: 'Wickets Taken',
                value: '${playerStats?.wickets ?? 0}',
                icon: Icons.sports_baseball_rounded,
                accent: CricColors.royalBlue,
              ),
              _ProfileStatCard(
                label: 'MVP Points',
                value: (playerStats?.mvpPoints ?? 0).toStringAsFixed(1),
                icon: Icons.star_rounded,
                accent: CricColors.royalBlue,
              ),
            ],
          ),

          if (playerStats != null && linkedPlayer != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.analytics_rounded,
                    color: CricColors.royalBlue),
                title: Text(
                  'Detailed Career Stats for ${linkedPlayer.fullName}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  'High Score: ${playerStats.highScore} · SR ${CricketFormatters.rate(playerStats.strikeRate, decimals: 1)} · Econ ${CricketFormatters.rate(playerStats.economy)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/player/${linkedPlayer.id}'),
              ),
            ),
          ],

          // Tournaments Played
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOURNAMENTS PLAYED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (playedTournaments.isEmpty)
                    const Text(
                      'No tournaments linked yet. Tap "Edit Profile" to link your player name from any team.',
                      style: TextStyle(
                          fontSize: 12.5, color: CricColors.secondaryInk),
                    )
                  else
                    ...playedTournaments.map((t) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.emoji_events_rounded,
                              color: CricColors.blazeOrange),
                          title: Text(t.name,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(
                              '${t.venue} · ${t.rulesConfig.presetLabel} · ${t.season}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/tournament/${t.id}'),
                        )),
                ],
              ),
            ),
          ),

          // Matches Umpired / Played
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.role == UserProfileRole.umpire
                        ? 'MATCHES UMPIRED'
                        : 'RECENT MATCHES PLAYED & UMPIRED',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (umpiredMatches.isEmpty && playedMatches.isEmpty)
                    const Text(
                      'When you finish a match and sign off with your name as umpire (or link your player profile), your matches automatically show up here.',
                      style: TextStyle(
                          fontSize: 12.5, color: CricColors.secondaryInk),
                    )
                  else ...[
                    ...umpiredMatches.map((m) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.verified_user_rounded,
                              color: CricColors.subtlePositive),
                          title: Text(m.title,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(
                              'Umpired · ${m.venue}${m.resultSummary.isNotEmpty ? ' · ${m.resultSummary}' : ''}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/match/${m.id}'),
                        )),
                    ...playedMatches
                        .where((m) => !umpiredMatches.any((u) => u.id == m.id))
                        .take(10)
                        .map((m) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.sports_cricket_rounded,
                                  color: CricColors.royalBlue),
                              title: Text(m.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                  'Played · ${m.venue}${m.resultSummary.isNotEmpty ? ' · ${m.resultSummary}' : ''}'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => context.push('/match/${m.id}'),
                            )),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          // Quick link to About CricPulse
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded,
                  color: CricColors.royalBlue),
              title: const Text('About CricPulse & Founder',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('App info, developer credits & Instagram'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/about'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 162,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(height: 6),
              Text(
                value,
                style: AppTheme.tabular.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: CricColors.primaryInk,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: CricColors.secondaryInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
