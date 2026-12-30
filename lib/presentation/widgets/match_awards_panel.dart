import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/engines/match_awards_calculator.dart';
import '../providers/app_providers.dart';
import 'player_avatar.dart';
import 'social_award_card_dialog.dart';

IconData awardIcon(MatchAwardKind kind) => switch (kind) {
      MatchAwardKind.mvp => Icons.emoji_events_rounded,
      MatchAwardKind.highestRunScorer => Icons.sports_cricket_rounded,
      MatchAwardKind.superStriker => Icons.bolt_rounded,
      MatchAwardKind.bestBowler => Icons.sports_baseball_rounded,
      MatchAwardKind.bestWicketTaker => Icons.whatshot_rounded,
      MatchAwardKind.bestBowlingAverage => Icons.analytics_rounded,
    };

List<(String, String)> _buildStatChips(MatchPlayerStats? s, MatchAwardKind kind) {
  if (s == null) return const [];
  return switch (kind) {
    MatchAwardKind.mvp => [
        ('Runs', '${s.runs}(${s.ballsFaced})'),
        ('Wickets', '${s.wickets}/${s.runsConceded}'),
        ('Field', '${s.fieldingDismissals}'),
      ],
    MatchAwardKind.highestRunScorer => [
        ('Runs', '${s.runs}${s.isOut ? '' : '*'}'),
        ('Balls', '${s.ballsFaced}'),
        ('SR', s.strikeRate.toStringAsFixed(1)),
      ],
    MatchAwardKind.superStriker => [
        ('SR', s.strikeRate.toStringAsFixed(1)),
        ('4s / 6s', '${s.fours}/${s.sixes}'),
        ('Runs', '${s.runs}'),
      ],
    MatchAwardKind.bestBowler ||
    MatchAwardKind.bestWicketTaker ||
    MatchAwardKind.bestBowlingAverage => [
        ('Figures', '${s.wickets}/${s.runsConceded}'),
        ('Overs', s.oversText),
        ('Econ', s.economy.toStringAsFixed(2)),
      ],
  };
}

SocialAwardCardData buildMatchAwardCardData({
  required MatchAward award,
  required MatchAwardsSummary summary,
  String matchTitle = '',
  String matchId = '',
  String resultSummary = '',
}) {
  final pStats = summary.playerStats
      .where((p) => p.playerId == award.playerId)
      .firstOrNull;
  return SocialAwardCardData(
    playerId: award.playerId,
    playerName: award.playerName,
    teamShortName: award.teamShortName,
    badgeLabel: award.kind.title,
    categoryLabel: 'Match Award',
    headlineStat: award.headlineStat,
    detailLine: award.detailLine,
    contextTitle: matchTitle,
    subtitle: resultSummary,
    shareUrl: matchId.isNotEmpty
        ? AppConfig.matchShareUrl(matchId)
        : AppConfig.publicWebBaseUrl,
    icon: awardIcon(award.kind),
    isHero: award.kind == MatchAwardKind.mvp,
    statChips: _buildStatChips(pStats, award.kind),
  );
}

/// Compact player award tag pill styled for Pro Performance Light.
class AwardTagPill extends StatelessWidget {
  const AwardTagPill({
    super.key,
    required this.kind,
    this.compact = false,
  });

  final MatchAwardKind kind;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isHero = kind == MatchAwardKind.mvp;
    final (Color bg, Color fg, Color bd) = switch (kind) {
      MatchAwardKind.mvp => (
          CricColors.royalBlue,
          Colors.white,
          CricColors.royalBlue,
        ),
      MatchAwardKind.highestRunScorer ||
      MatchAwardKind.superStriker => (
          const Color(0xFFFFF7ED),
          const Color(0xFFC2410C),
          const Color(0xFFFDBA74),
        ),
      MatchAwardKind.bestBowler ||
      MatchAwardKind.bestWicketTaker ||
      MatchAwardKind.bestBowlingAverage => (
          const Color(0xFFEFF6FF),
          const Color(0xFF1D4ED8),
          const Color(0xFFBFDBFE),
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: bd,
          width: isHero ? 1.0 : 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            awardIcon(kind),
            size: compact ? 10 : 11.5,
            color: fg,
          ),
          const SizedBox(width: 3),
          Text(
            kind.shortTag.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full post-match Awards, Stats Summary, Profile Photos, Player Tags & Story Share Cards.
class MatchAwardsPanel extends ConsumerWidget {
  const MatchAwardsPanel({
    super.key,
    required this.summary,
    this.isCompleted = false,
    this.resultSummary = '',
    this.matchTitle = '',
    this.matchId = '',
  });

  final MatchAwardsSummary summary;
  final bool isCompleted;
  final String resultSummary;
  final String matchTitle;
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appData = ref.watch(appDataProvider);

    if (!summary.hasAnyAward) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Score some balls to see live match awards and player tags.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CricColors.roseSand),
          ),
        ),
      );
    }

    final secondaryAwards = <MatchAward>[
      if (summary.highestRunScorer != null) summary.highestRunScorer!,
      if (summary.superStriker != null) summary.superStriker!,
      if (summary.bestBowler != null) summary.bestBowler!,
      if (summary.bestWicketTaker != null) summary.bestWicketTaker!,
      if (summary.bestBowlingAverage != null) summary.bestBowlingAverage!,
    ];

    final t = summary.totals;
    final bpo = t.ballsPerOver <= 0 ? 6 : t.ballsPerOver;
    final oversText = '${t.totalLegalBalls ~/ bpo}.${t.totalLegalBalls % bpo}';

    void openShare(MatchAward award) {
      showSocialAwardCardDialog(
        context,
        data: buildMatchAwardCardData(
          award: award,
          summary: summary,
          matchTitle: matchTitle,
          matchId: matchId,
          resultSummary: resultSummary,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Banner heading
        Row(
          children: [
            Icon(
              isCompleted ? Icons.verified_rounded : Icons.auto_awesome_rounded,
              size: 18,
              color: isCompleted ? CricColors.coral : CricColors.roseSand,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isCompleted
                    ? 'Final Match Awards & Player Tags'
                    : 'Live Award Leaders (Finalized at Match End)',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: CricColors.ivory,
                ),
              ),
            ),
            if (summary.mvp != null)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => openShare(summary.mvp!),
                icon: const Icon(Icons.share_rounded, size: 14),
                label: const Text('Story Card', style: TextStyle(fontSize: 11.5)),
              ),
          ],
        ),
        if (resultSummary.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            resultSummary,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: CricColors.coral,
            ),
          ),
        ],
        const SizedBox(height: 14),

        // Hero MVP Card
        if (summary.mvp != null)
          _MvpHeroCard(
            award: summary.mvp!,
            avatarUrl: appData.playerById(summary.mvp!.playerId)?.avatarUrl,
            onShare: () => openShare(summary.mvp!),
          ),
        const SizedBox(height: 14),

        // Grid of the 5 key match awards
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 520;
            final cardWidth =
                twoCol ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: secondaryAwards
                  .map((award) => SizedBox(
                        width: cardWidth,
                        child: _AwardCard(
                          award: award,
                          avatarUrl:
                              appData.playerById(award.playerId)?.avatarUrl,
                          onShare: () => openShare(award),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 18),

        // Match Totals Strip
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MATCH TOTALS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: CricColors.roseSand,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    _MiniStat(label: 'Total Runs', value: '${t.totalRuns}'),
                    _MiniStat(label: 'Wickets', value: '${t.totalWickets}'),
                    _MiniStat(label: 'Overs', value: oversText),
                    _MiniStat(label: 'Run Rate', value: t.runRate.toStringAsFixed(2)),
                    _MiniStat(label: 'Fours', value: '${t.totalFours}'),
                    _MiniStat(label: 'Sixes', value: '${t.totalSixes}'),
                    _MiniStat(label: 'Dots', value: '${t.totalDots}'),
                    _MiniStat(label: 'Extras', value: '${t.totalExtras}'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Full Player Tags & Impact Leaderboard
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ALL PLAYER TAGS & MATCH IMPACT',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: CricColors.roseSand,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap any player to view stats or add their profile photo.',
                  style: TextStyle(fontSize: 11, color: CricColors.roseSand),
                ),
                const SizedBox(height: 10),
                ...summary.playerStats
                    .where((p) =>
                        p.runs > 0 ||
                        p.ballsFaced > 0 ||
                        p.legalBallsBowled > 0 ||
                        p.wickets > 0 ||
                        p.fieldingDismissals > 0)
                    .map((p) {
                  final tags = summary.tagsForPlayer(p.playerId);
                  final avatarUrl = appData.playerById(p.playerId)?.avatarUrl;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.push('/player/${p.playerId}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: tags.contains(MatchAwardKind.mvp)
                            ? CricColors.scarlet.withValues(alpha: 0.12)
                            : CricColors.elevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: tags.contains(MatchAwardKind.mvp)
                              ? CricColors.scarlet.withValues(alpha: 0.55)
                              : CricColors.border,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PlayerAvatar(
                            name: p.playerName,
                            avatarUrl: avatarUrl,
                            radius: 20,
                            highlight: tags.contains(MatchAwardKind.mvp),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${p.playerName} (${p.teamShortName})',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: CricColors.ivory,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${p.mvpPoints.toStringAsFixed(1)} pts',
                                      style: AppTheme.tabular.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: CricColors.coral,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  children: [
                                    if (p.ballsFaced > 0 || p.runs > 0)
                                      Text(
                                        'Bat: ${p.runs}(${p.ballsFaced}) · SR ${p.strikeRate.toStringAsFixed(1)}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: CricColors.roseSand,
                                        ),
                                      ),
                                    if (p.legalBallsBowled > 0 || p.wickets > 0)
                                      Text(
                                        'Bowl: ${p.wickets}/${p.runsConceded} (${p.oversText} ov · Econ ${p.economy.toStringAsFixed(2)})',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: CricColors.roseSand,
                                        ),
                                      ),
                                    if (p.fieldingDismissals > 0)
                                      Text(
                                        'Field: ${p.fieldingDismissals}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: CricColors.roseSand,
                                        ),
                                      ),
                                  ],
                                ),
                                if (tags.isNotEmpty) ...[
                                  const SizedBox(height: 7),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 5,
                                    children: tags
                                        .map((k) =>
                                            AwardTagPill(kind: k, compact: true))
                                        .toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact list of the 6 match awards for dialogs (Completion Popup & Finish/Lock Sign-Off).
class MatchAwardsCompactList extends ConsumerWidget {
  const MatchAwardsCompactList({
    super.key,
    required this.summary,
    this.matchTitle = '',
    this.matchId = '',
    this.resultSummary = '',
  });

  final MatchAwardsSummary summary;
  final String matchTitle;
  final String matchId;
  final String resultSummary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appData = ref.watch(appDataProvider);
    final awards = summary.allAwards;
    if (awards.isEmpty) {
      return const Text(
        'No player stats recorded yet.',
        style: TextStyle(fontSize: 12, color: CricColors.roseSand),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: awards.map((a) {
        final isMvp = a.kind == MatchAwardKind.mvp;
        final avatarUrl = appData.playerById(a.playerId)?.avatarUrl;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isMvp
                ? CricColors.scarlet.withValues(alpha: 0.16)
                : CricColors.elevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isMvp
                  ? CricColors.scarlet.withValues(alpha: 0.75)
                  : CricColors.border,
            ),
          ),
          child: Row(
            children: [
              PlayerAvatar(
                name: a.playerName,
                avatarUrl: avatarUrl,
                radius: isMvp ? 22 : 18,
                highlight: isMvp,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          awardIcon(a.kind),
                          size: 11,
                          color: isMvp ? CricColors.coral : CricColors.roseSand,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            a.kind.title.toUpperCase(),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              color: isMvp ? CricColors.coral : CricColors.roseSand,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${a.playerName} (${a.teamShortName})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: CricColors.ivory,
                      ),
                    ),
                    Text(
                      a.detailLine,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: CricColors.roseSand,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    a.headlineStat,
                    style: AppTheme.tabular.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: isMvp ? CricColors.ivory : CricColors.coral,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    tooltip: 'Create Instagram Story Card',
                    icon: const Icon(
                      Icons.share_rounded,
                      size: 15,
                      color: CricColors.roseSand,
                    ),
                    onPressed: () => showSocialAwardCardDialog(
                      context,
                      data: buildMatchAwardCardData(
                        award: a,
                        summary: summary,
                        matchTitle: matchTitle,
                        matchId: matchId,
                        resultSummary: resultSummary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _MvpHeroCard extends StatelessWidget {
  const _MvpHeroCard({
    required this.award,
    required this.avatarUrl,
    required this.onShare,
  });

  final MatchAward award;
  final String? avatarUrl;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/player/${award.playerId}'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [
              Color(0xFFEFF6FF),
              Color(0xFFFFFFFF),
              Color(0xFFFFF7ED),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: CricColors.royalBlue.withValues(alpha: 0.55),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: CricColors.royalBlue.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                PlayerAvatar(
                  name: award.playerName,
                  avatarUrl: avatarUrl,
                  radius: 34,
                  highlight: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            size: 14,
                            color: CricColors.blazeOrange,
                          ),
                          SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'MVP · PLAYER OF THE MATCH',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                color: CricColors.royalBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${award.playerName} (${award.teamShortName})',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: CricColors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        award.detailLine.isNotEmpty
                            ? award.detailLine
                            : 'Top all-round impact in the match',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: CricColors.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: CricColors.royalBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    award.headlineStat,
                    style: AppTheme.tabular.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text('Share Instagram Card', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AwardCard extends StatelessWidget {
  const _AwardCard({
    required this.award,
    required this.avatarUrl,
    required this.onShare,
  });

  final MatchAward award;
  final String? avatarUrl;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/player/${award.playerId}'),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: CricColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CricColors.border),
        ),
        child: Row(
          children: [
            PlayerAvatar(
              name: award.playerName,
              avatarUrl: avatarUrl,
              radius: 23,
              highlight: true,
              ringColor: CricColors.coral.withValues(alpha: 0.6),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(awardIcon(award.kind), size: 11, color: CricColors.coral),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          award.kind.title.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.2,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                            color: CricColors.roseSand,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${award.playerName} (${award.teamShortName})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: CricColors.ivory,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    award.detailLine,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CricColors.roseSand,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  award.headlineStat,
                  style: AppTheme.tabular.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: CricColors.coral,
                  ),
                ),
                IconButton(
                  tooltip: 'Share Card for Instagram / WhatsApp',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  icon: const Icon(
                    Icons.share_rounded,
                    size: 16,
                    color: CricColors.roseSand,
                  ),
                  onPressed: onShare,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTheme.tabular.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: CricColors.ivory,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: CricColors.roseSand,
            ),
          ),
        ],
      ),
    );
  }
}
