import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/avatar_helper.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/scorecard_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/cricket_charts.dart';
import '../widgets/player_avatar.dart';

class PlayerStatsScreen extends ConsumerWidget {
  const PlayerStatsScreen({super.key, required this.playerId});

  final String playerId;

  Future<void> _pickPhoto(BuildContext context, WidgetRef ref) async {
    try {
      final dataUrl = await AvatarHelper.pickPhotoAsDataUrl();
      if (dataUrl != null) {
        await ref.read(appDataProvider.notifier).updatePlayerAvatar(
              playerId: playerId,
              avatarUrl: dataUrl,
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile picture saved! It now shows on awards & share cards.'),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final player = data.playerById(playerId);
    final allEntries = data.leaderboards();
    final entry = allEntries.where((e) => e.playerId == playerId).firstOrNull;

    final personalShots = data.ballEvents
        .where((e) =>
            !e.isSuperseded &&
            e.strikerId == playerId &&
            e.wagonWheelX != null &&
            e.wagonWheelY != null)
        .map((e) => WagonShot(
              x: e.wagonWheelX!,
              y: e.wagonWheelY!,
              runs: e.runsOffBat,
              batterId: e.strikerId,
              bowlerId: e.bowlerId,
              isWicket: e.wicketType.isDismissal,
            ))
        .toList();

    final hasPhoto = player?.avatarUrl != null && player!.avatarUrl!.isNotEmpty;

    return AppShell(
      title: player?.fullName ?? 'Player Profile',
      showBack: true,
      maxWidth: 860,
      body: player == null
          ? const Center(child: Text('Player not found.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            PlayerAvatar(
                              name: player.fullName,
                              avatarUrl: player.avatarUrl,
                              radius: 38,
                              highlight: true,
                              showEditBadge: true,
                              onTap: () => _pickPhoto(context, ref),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    player.fullName,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '#${player.jerseyNumber} · ${player.role.name.toUpperCase()} · ${player.bowlingStyle}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (entry != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: CricColors.scarlet.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: CricColors.scarlet.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  '${entry.mvpPoints.toStringAsFixed(1)} MVP',
                                  style: AppTheme.tabular.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: CricColors.ivory,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _pickPhoto(context, ref),
                              icon: const Icon(Icons.add_a_photo_rounded, size: 15),
                              label: Text(hasPhoto ? 'Change Photo' : 'Add Profile Photo'),
                            ),
                            if (hasPhoto) ...[
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => ref
                                    .read(appDataProvider.notifier)
                                    .updatePlayerAvatar(
                                      playerId: playerId,
                                      clear: true,
                                    ),
                                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                label: const Text('Remove'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _StatTile(label: 'Matches', value: '${entry?.matches ?? 0}'),
                    _StatTile(label: 'Runs', value: '${entry?.runs ?? 0}', accent: CricColors.orangeCap),
                    _StatTile(label: 'High Score', value: '${entry?.highScore ?? 0}'),
                    _StatTile(label: 'Strike Rate', value: CricketFormatters.rate(entry?.strikeRate ?? 0, decimals: 1)),
                    _StatTile(label: '4s / 6s', value: '${entry?.fours ?? 0} / ${entry?.sixes ?? 0}'),
                    _StatTile(label: 'Wickets', value: '${entry?.wickets ?? 0}', accent: CricColors.purpleCap),
                    _StatTile(label: 'Economy', value: CricketFormatters.rate(entry?.economy ?? 0)),
                    _StatTile(label: 'Catches/RO', value: '${entry?.catches ?? 0}'),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text('Career Wagon Wheel',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 14),
                        WagonWheelChart(shots: personalShots, size: 260),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.accent});

  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTheme.tabular.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
