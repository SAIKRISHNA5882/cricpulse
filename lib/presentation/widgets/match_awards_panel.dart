import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/engines/match_awards_calculator.dart';

IconData awardIcon(MatchAwardKind kind) => switch (kind) {
      MatchAwardKind.mvp => Icons.emoji_events_rounded,
      MatchAwardKind.highestRunScorer => Icons.sports_cricket_rounded,
      MatchAwardKind.superStriker => Icons.bolt_rounded,
      MatchAwardKind.bestBowler => Icons.sports_baseball_rounded,
      MatchAwardKind.bestWicketTaker => Icons.whatshot_rounded,
      MatchAwardKind.bestBowlingAverage => Icons.analytics_rounded,
    };

/// Compact player award tag pill locked to Umbra Obsidian & Scarlet tones.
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
    final accent = switch (kind) {
      MatchAwardKind.mvp => CricColors.scarlet,
      MatchAwardKind.highestRunScorer => CricColors.coral,
      MatchAwardKind.superStriker => CricColors.coral,
      MatchAwardKind.bestBowler => CricColors.roseSand,
      MatchAwardKind.bestWicketTaker => CricColors.scarlet,
      MatchAwardKind.bestBowlingAverage => CricColors.roseSand,
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: isHero
            ? CricColors.scarlet.withValues(alpha: 0.24)
            : CricColors.elevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isHero
              ? CricColors.scarlet.withValues(alpha: 0.85)
              : accent.withValues(alpha: 0.45),
          width: isHero ? 1.1 : 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            awardIcon(kind),
            size: compact ? 10 : 11.5,
            color: isHero ? CricColors.ivory : accent,
          ),
          const SizedBox(width: 3),
          Text(
            kind.shortTag.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              color: isHero ? CricColors.ivory : accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full post-match Awards, Stats Summary, and Player Tags panel.
class MatchAwardsPanel extends StatelessWidget {
  const MatchAwardsPanel({
    super.key,
    required this.summary,
    this.isCompleted = false,
    this.resultSummary = '',
  });

  final MatchAwardsSummary summary;
  final bool isCompleted;
  final String resultSummary;

  @override
  Widget build(BuildContext context) {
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
        if (summary.mvp != null) _MvpHeroCard(award: summary.mvp!),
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
                        child: _AwardCard(award: award),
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
                          const SizedBox(height: 4),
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
                                  .map((k) => AwardTagPill(kind: k, compact: true))
                                  .toList(),
                            ),
                          ],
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
class MatchAwardsCompactList extends StatelessWidget {
  const MatchAwardsCompactList({
    super.key,
    required this.summary,
  });

  final MatchAwardsSummary summary;

  @override
  Widget build(BuildContext context) {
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
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isMvp
                      ? CricColors.scarlet.withValues(alpha: 0.3)
                      : CricColors.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  awardIcon(a.kind),
                  size: 18,
                  color: isMvp ? CricColors.ivory : CricColors.coral,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.kind.title.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: isMvp ? CricColors.coral : CricColors.roseSand,
                      ),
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
              const SizedBox(width: 8),
              Text(
                a.headlineStat,
                style: AppTheme.tabular.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: isMvp ? CricColors.ivory : CricColors.coral,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _MvpHeroCard extends StatelessWidget {
  const _MvpHeroCard({required this.award});

  final MatchAward award;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/player/${award.playerId}'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              CricColors.scarletDeep.withValues(alpha: 0.65),
              CricColors.card,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: CricColors.scarlet.withValues(alpha: 0.85),
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CricColors.scarlet.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CricColors.coral.withValues(alpha: 0.6)),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 32,
                color: CricColors.ivory,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MVP · PLAYER OF THE MATCH',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: CricColors.coral,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${award.playerName} (${award.teamShortName})',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: CricColors.ivory,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    award.detailLine.isNotEmpty
                        ? award.detailLine
                        : 'Top all-round impact in the match',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: CricColors.roseSand,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: CricColors.canvas.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CricColors.scarlet.withValues(alpha: 0.6)),
              ),
              child: Text(
                award.headlineStat,
                style: AppTheme.tabular.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: CricColors.ivory,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AwardCard extends StatelessWidget {
  const _AwardCard({required this.award});

  final MatchAward award;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/player/${award.playerId}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CricColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CricColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: CricColors.elevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CricColors.coral.withValues(alpha: 0.35)),
              ),
              child: Icon(
                awardIcon(award.kind),
                size: 20,
                color: CricColors.coral,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    award.kind.title.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: CricColors.roseSand,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${award.playerName} (${award.teamShortName})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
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
            const SizedBox(width: 8),
            Text(
              award.headlineStat,
              style: AppTheme.tabular.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: CricColors.coral,
              ),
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
