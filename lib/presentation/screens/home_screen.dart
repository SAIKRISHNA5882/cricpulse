import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/engines/match_awards_calculator.dart';
import '../../domain/models/match_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/player_avatar.dart';
import '../widgets/world_live_matches_section.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 820;

    if (data.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final liveMatches = data.matches
        .where((m) =>
            m.status == MatchStatus.live ||
            m.status == MatchStatus.inningsBreak ||
            m.status == MatchStatus.tied)
        .toList();
    final upcomingMatches =
        data.matches.where((m) => m.status == MatchStatus.scheduled).toList();
    final completedMatches =
        data.matches.where((m) => m.status == MatchStatus.completed).toList();

    return AppShell(
      title: 'CricPulse',
      body: RefreshIndicator(
        onRefresh: () => ref.read(appDataProvider.notifier).loadAll(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (data.error != null) ...[
              Card(
                color: CricColors.wicketRed.withValues(alpha: 0.14),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Storage error: ${data.error}',
                    style: const TextStyle(
                      color: CricColors.wicketRed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            _HeroActionBanner(
              liveCount: liveMatches.length,
              tournamentCount: data.tournaments.length,
            ),
            const SizedBox(height: 20),
            if (liveMatches.isNotEmpty) ...[
              _SectionHeader(
                icon: Icons.sensors_rounded,
                iconColor: CricColors.wicketRed,
                title: 'Live Now',
                subtitle: '${liveMatches.length} active match${liveMatches.length == 1 ? '' : 'es'}',
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isWide ? 2 : 1,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 222,
                ),
                itemCount: liveMatches.length,
                itemBuilder: (context, idx) =>
                    _MatchCard(match: liveMatches[idx], data: data),
              ),
              const SizedBox(height: 24),
            ],
            _SectionHeader(
              icon: Icons.emoji_events_rounded,
              iconColor: CricColors.amberBoundary,
              title: 'Tournaments',
              subtitle: 'Standings, ICC NRR, brackets & caps',
              trailing: TextButton.icon(
                onPressed: () => context.push('/tournament/new'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create'),
              ),
            ),
            const SizedBox(height: 10),
            if (data.tournaments.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          color: CricColors.blazeOrange,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'No Tournaments Yet',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: CricColors.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Clean start — zero fake demo matches. Create your own real match or tournament!',
                              style: TextStyle(
                                fontSize: 12,
                                color: CricColors.secondaryInk,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed: () => context.push('/quick-match'),
                                  icon: const Icon(Icons.sports_cricket_rounded,
                                      size: 15),
                                  label: const Text('New Match',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed: () =>
                                      context.push('/tournament/new'),
                                  icon: const Icon(Icons.add_rounded, size: 15),
                                  label: const Text('New Tournament',
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: 142,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: data.tournaments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final t = data.tournaments[i];
                    return SizedBox(
                      width: 286,
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => context.push('/tournament/${t.id}'),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: CricColors.pitchGreen.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        t.rulesConfig.presetLabel.toUpperCase(),
                                        style: const TextStyle(
                                          color: CricColors.pitchGreen,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      t.season,
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  t.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${t.teamIds.length} Teams · ${t.venue}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                      'Open Hub',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.secondary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.secondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),
            const WorldLiveMatchesSection(),
            if (upcomingMatches.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                icon: Icons.schedule_rounded,
                iconColor: CricColors.electricSky,
                title: 'Upcoming Fixtures',
                subtitle: '${upcomingMatches.length} scheduled',
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isWide ? 2 : 1,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 205,
                ),
                itemCount: upcomingMatches.length,
                itemBuilder: (context, idx) =>
                    _MatchCard(match: upcomingMatches[idx], data: data),
              ),
            ],
            if (completedMatches.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                icon: Icons.verified_rounded,
                iconColor: CricColors.pitchGreen,
                title: 'Recent Results',
                subtitle: 'Full scorecards & analytics',
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isWide ? 2 : 1,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 240,
                ),
                itemCount: completedMatches.length,
                itemBuilder: (context, idx) =>
                    _MatchCard(match: completedMatches[idx], data: data),
              ),
            ],
            const SizedBox(height: 36),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/quick-match'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Start Match'),
      ),
    );
  }
}

class _HeroActionBanner extends ConsumerWidget {
  const _HeroActionBanner({
    required this.liveCount,
    required this.tournamentCount,
  });

  final int liveCount;
  final int tournamentCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(appDataProvider.select((s) => s.offlineMode));

    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            scheme.surface,
            scheme.primary.withValues(alpha: 0.16),
            scheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.7),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'LIVE CRICKET TELEMETRY',
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Score Cricket Live — Simple & Fast.',
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Create your own teams, set overs, auto-track every ball, and share live scores with friends.',
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.76),
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: offline ? 'Go Online' : 'Offline Mode',
                onPressed: () =>
                    ref.read(appDataProvider.notifier).toggleOfflineSimulation(),
                icon: Icon(
                  offline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                  color: offline ? scheme.primary : CricColors.pitchGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => context.push('/quick-match'),
                icon: const Icon(Icons.sports_cricket_rounded, size: 18),
                label: const Text('Quick Match'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/tournament/new'),
                icon: const Icon(Icons.emoji_events_rounded, size: 18),
                label: const Text('New Tournament'),
              ),
              TextButton.icon(
                onPressed: () => context.push('/auth'),
                icon: const Icon(Icons.person_rounded, size: 18),
                label: const Text('Account'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            subtitle,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.data});

  final CricketMatch match;
  final AppDataState data;

  @override
  Widget build(BuildContext context) {
    final teamA = data.teamById(match.teamAId);
    final teamB = data.teamById(match.teamBId);
    final inns = data.inningsForMatch(match.id);
    final isLive = match.status == MatchStatus.live ||
        match.status == MatchStatus.inningsBreak ||
        match.status == MatchStatus.tied;

    String scoreForTeam(String teamId) {
      for (final i in inns) {
        if (i.battingTeamId == teamId) {
          final snap = data.projectInnings(i, match);
          if (snap != null) {
            final ov = CricketFormatters.ballsToOvers(
              snap.legalBalls,
              ballsPerOver: match.rulesConfig.ballsPerOver,
            );
            return '${snap.totalRuns}/${snap.wickets} ($ov)';
          }
        }
      }
      return match.status == MatchStatus.scheduled ? 'Yet to bat' : '—';
    }

    final MatchAward? mvp = match.status == MatchStatus.completed && inns.isNotEmpty
        ? MatchAwardsCalculator.compute(
            match: match,
            innings: inns,
            events: data.ballEvents,
            teams: data.teams,
          ).mvp
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isLive
                            ? CricColors.wicketRed
                            : match.status == MatchStatus.completed
                                ? CricColors.pitchGreen
                                : CricColors.electricSky)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isLive
                        ? (match.status == MatchStatus.tied ? '● TIED' : '● LIVE')
                        : match.status == MatchStatus.completed
                            ? 'RESULT'
                            : 'UPCOMING',
                    style: TextStyle(
                      color: isLive
                          ? CricColors.wicketRed
                          : match.status == MatchStatus.completed
                              ? CricColors.pitchGreen
                              : CricColors.electricSky,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${match.rulesConfig.presetLabel} · ${match.stage}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                if (match.isLocked)
                  const Tooltip(
                    message: 'Captain/Umpire Sign-Off Locked',
                    child: Icon(Icons.lock_rounded, size: 15, color: CricColors.pitchGreen),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _TeamScoreRow(
              shortName: teamA?.shortName ?? 'TMA',
              name: teamA?.name ?? 'Team A',
              colorHex: teamA?.primaryColor ?? '#0EA5E9',
              score: scoreForTeam(match.teamAId),
            ),
            const SizedBox(height: 8),
            _TeamScoreRow(
              shortName: teamB?.shortName ?? 'TMB',
              name: teamB?.name ?? 'Team B',
              colorHex: teamB?.primaryColor ?? '#10B981',
              score: scoreForTeam(match.teamBId),
            ),
            const SizedBox(height: 8),
            Text(
              match.resultSummary.isNotEmpty
                  ? match.resultSummary
                  : match.targetRuns != null
                      ? 'Target ${match.revisedTargetRuns ?? match.targetRuns} · ${match.venue}'
                      : '${CricketFormatters.shortDate(match.scheduledAt)} · ${match.venue}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isLive
                    ? CricColors.amberBoundary
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            if (mvp != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  PlayerAvatar(
                    name: mvp.playerName,
                    avatarUrl: data.playerById(mvp.playerId)?.avatarUrl,
                    radius: 10,
                    highlight: true,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'MVP: ${mvp.playerName} (${mvp.teamShortName}) · ${mvp.detailLine}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: CricColors.coral,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const Spacer(),
            Row(
              children: [
                if (!match.isLocked)
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: () => context.push('/score/${match.id}'),
                      icon: const Icon(Icons.sports_cricket_rounded, size: 15),
                      label: const Text('Score Live', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                if (!match.isLocked) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    onPressed: () => context.push('/match/${match.id}'),
                    icon: const Icon(Icons.scoreboard_outlined, size: 15),
                    label: Text(
                      match.status == MatchStatus.completed ? 'Scorecard & Awards' : 'Scorecard',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'OBS / YouTube Live Overlay',
                  icon: const Icon(Icons.cast_connected_rounded, size: 18),
                  onPressed: () => context.push('/overlay/${match.id}'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamScoreRow extends StatelessWidget {
  const _TeamScoreRow({
    required this.shortName,
    required this.name,
    required this.colorHex,
    required this.score,
  });

  final String shortName;
  final String name;
  final String colorHex;
  final String score;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.parseHex(colorHex);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Text(
            shortName.substring(0, shortName.length >= 2 ? 2 : 1),
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          score,
          style: AppTheme.tabular.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
