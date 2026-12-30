import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/engines/tournament_calculator.dart';
import '../../domain/models/tournament_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/player_avatar.dart';
import '../widgets/social_award_card_dialog.dart';

class TournamentHubScreen extends ConsumerWidget {
  const TournamentHubScreen({super.key, required this.tournamentId});

  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final tournament = data.tournamentById(tournamentId);
    if (tournament == null) {
      return AppShell(
        title: 'Tournament Hub',
        showBack: true,
        body: const Center(child: Text('Tournament not found.')),
      );
    }

    final standings = data.standingsForTournament(tournament);
    final fixtures = data.matches
        .where((m) => m.tournamentId == tournament.id)
        .toList()
      ..sort((a, b) => a.matchNumber.compareTo(b.matchNumber));
    final allStats = data.leaderboards(tournamentId: tournament.id);
    final orange = TournamentStatsCalculator.orangeCap(allStats);
    final purple = TournamentStatsCalculator.purpleCap(allStats);
    final mvp = TournamentStatsCalculator.mvpRankings(allStats);
    final superStrikers = allStats
        .where((e) => e.runs > 0 && (e.ballsFaced >= 5 || e.runs >= 10))
        .toList()
      ..sort((a, b) => b.strikeRate.compareTo(a.strikeRate));
    final bestAvg = allStats.where((e) => e.wickets > 0).toList()
      ..sort((a, b) {
        final cmp = a.bowlingAverage.compareTo(b.bowlingAverage);
        if (cmp != 0) return cmp;
        return b.wickets.compareTo(a.wickets);
      });
    final bestBowlers = allStats.where((e) => e.ballsBowled > 0).toList()
      ..sort((a, b) {
        final w = b.wickets.compareTo(a.wickets);
        if (w != 0) return w;
        final ec = a.economy.compareTo(b.economy);
        if (ec != 0) return ec;
        return a.runsConceded.compareTo(b.runsConceded);
      });

    return DefaultTabController(
      length: 3,
      child: AppShell(
        title: tournament.name,
        showBack: true,
        actions: [
          IconButton(
            tooltip: 'Copy Tournament Link',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: AppConfig.tournamentShareUrl(tournament.id)),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tournament portal URL copied!')),
              );
            },
          ),
        ],
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded,
                          color: CricColors.amberBoundary, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${tournament.format.label} · ${tournament.rulesConfig.presetLabel}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            Text(
                              '${tournament.teamIds.length} Teams · ${fixtures.length} Matches · ${tournament.venue}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (tournament.shareCode.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: CricColors.pitchGreen.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: CricColors.pitchGreen.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            'CODE: ${tournament.shareCode}',
                            style: const TextStyle(
                              color: CricColors.pitchGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Points Table'),
                Tab(text: 'Matches'),
                Tab(text: 'Top Players'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // TAB 1: Points Table + ICC NRR
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columnSpacing: 18,
                            columns: const [
                              DataColumn(label: Text('#')),
                              DataColumn(label: Text('Team')),
                              DataColumn(label: Text('Grp')),
                              DataColumn(label: Text('P'), numeric: true),
                              DataColumn(label: Text('W'), numeric: true),
                              DataColumn(label: Text('L'), numeric: true),
                              DataColumn(label: Text('T/NR'), numeric: true),
                              DataColumn(label: Text('Pts'), numeric: true),
                              DataColumn(label: Text('NRR'), numeric: true),
                              DataColumn(label: Text('Form')),
                            ],
                            rows: List.generate(standings.length, (i) {
                              final row = standings[i];
                              return DataRow(cells: [
                                DataCell(Text('${i + 1}', style: AppTheme.tabular)),
                                DataCell(Text(row.teamName,
                                    style: const TextStyle(fontWeight: FontWeight.w700))),
                                DataCell(Text(row.groupName)),
                                DataCell(Text('${row.played}', style: AppTheme.tabular)),
                                DataCell(Text('${row.won}', style: AppTheme.tabular)),
                                DataCell(Text('${row.lost}', style: AppTheme.tabular)),
                                DataCell(Text('${row.tied + row.noResult}', style: AppTheme.tabular)),
                                DataCell(Text('${row.points}',
                                    style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w900))),
                                DataCell(Text(
                                  CricketFormatters.nrr(row.nrr),
                                  style: AppTheme.tabular.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: row.nrr >= 0
                                        ? CricColors.pitchGreen
                                        : CricColors.wicketRed,
                                  ),
                                )),
                                DataCell(Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: row.form
                                      .map((f) => Container(
                                            margin: const EdgeInsets.only(right: 4),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: (f == 'W'
                                                      ? CricColors.pitchGreen
                                                      : f == 'L'
                                                          ? CricColors.wicketRed
                                                          : CricColors.amberBoundary)
                                                  .withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              f,
                                              style: const TextStyle(
                                                  fontSize: 10, fontWeight: FontWeight.w800),
                                            ),
                                          ))
                                      .toList(),
                                )),
                              ]);
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'NRR uses the official ICC all-out rule: teams bowled out inside allotted overs are calculated against their full quota of overs.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),

                  // TAB 2: Fixtures & Knockout Bracket Feed
                  ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: fixtures.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final m = fixtures[idx];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: CricColors.electricSky.withValues(alpha: 0.16),
                            child: Text(
                              'M${m.matchNumber}',
                              style: const TextStyle(
                                  color: CricColors.electricSky,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900),
                            ),
                          ),
                          title: Text(m.title,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${m.stage}${m.groupName != null ? ' · Group ${m.groupName}' : ''} · '
                            '${m.resultSummary.isNotEmpty ? m.resultSummary : CricketFormatters.shortDate(m.scheduledAt)}',
                          ),
                          trailing: Wrap(
                            spacing: 6,
                            children: [
                              if (!m.isLocked)
                                TextButton(
                                  onPressed: () => context.push('/score/${m.id}'),
                                  child: const Text('Score'),
                                ),
                              OutlinedButton(
                                onPressed: () => context.push('/match/${m.id}'),
                                child: const Text('View'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // TAB 3: Orange Cap, Purple Cap, MVP, Super Striker, Best Bowler & Best Avg
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _CapBoardCard(
                        title: 'Orange Cap — Most Runs',
                        badgeLabel: 'Orange Cap',
                        color: CricColors.orangeCap,
                        icon: Icons.workspace_premium_rounded,
                        entries: orange.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        headlineBuilder: (e) => '${e.runs} runs',
                        statBuilder: (e) =>
                            '${e.runs} runs (SR ${CricketFormatters.rate(e.strikeRate, decimals: 0)})',
                        chipsBuilder: (e) => [
                          ('Matches', '${e.matches}'),
                          ('4s / 6s', '${e.fours}/${e.sixes}'),
                          ('SR', CricketFormatters.rate(e.strikeRate, decimals: 1)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Purple Cap — Most Wickets',
                        badgeLabel: 'Purple Cap',
                        color: CricColors.purpleCap,
                        icon: Icons.sports_baseball_rounded,
                        entries: purple.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        headlineBuilder: (e) => '${e.wickets} wkts',
                        statBuilder: (e) =>
                            '${e.wickets} wkts (Econ ${CricketFormatters.rate(e.economy)})',
                        chipsBuilder: (e) => [
                          ('Matches', '${e.matches}'),
                          ('Econ', CricketFormatters.rate(e.economy)),
                          ('Avg', e.wickets == 0 ? '—' : e.bowlingAverage.toStringAsFixed(1)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Tournament MVP',
                        badgeLabel: 'Tournament MVP',
                        color: CricColors.scarlet,
                        icon: Icons.emoji_events_rounded,
                        entries: mvp.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        isHero: true,
                        headlineBuilder: (e) => '${e.mvpPoints.toStringAsFixed(1)} pts',
                        statBuilder: (e) => '${e.mvpPoints.toStringAsFixed(1)} pts',
                        chipsBuilder: (e) => [
                          ('Runs', '${e.runs}'),
                          ('Wkts', '${e.wickets}'),
                          ('Catches', '${e.catches}'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Super Striker — Highest Strike Rate',
                        badgeLabel: 'Super Striker',
                        color: CricColors.coral,
                        icon: Icons.bolt_rounded,
                        entries: superStrikers.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        headlineBuilder: (e) =>
                            'SR ${CricketFormatters.rate(e.strikeRate, decimals: 1)}',
                        statBuilder: (e) =>
                            'SR ${CricketFormatters.rate(e.strikeRate, decimals: 1)} (${e.runs}/${e.ballsFaced})',
                        chipsBuilder: (e) => [
                          ('Runs', '${e.runs}'),
                          ('Balls', '${e.ballsFaced}'),
                          ('6s', '${e.sixes}'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Best Bowler — Impact & Economy',
                        badgeLabel: 'Best Bowler',
                        color: CricColors.coral,
                        icon: Icons.whatshot_rounded,
                        entries: bestBowlers.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        headlineBuilder: (e) =>
                            '${e.wickets} wkts · ${CricketFormatters.rate(e.economy)}',
                        statBuilder: (e) =>
                            '${e.wickets} wkts · Econ ${CricketFormatters.rate(e.economy)}',
                        chipsBuilder: (e) => [
                          ('Wkts', '${e.wickets}'),
                          ('Runs', '${e.runsConceded}'),
                          ('Econ', CricketFormatters.rate(e.economy)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Best Bowling Average',
                        badgeLabel: 'Best Bowling Avg',
                        color: CricColors.roseSand,
                        icon: Icons.analytics_rounded,
                        entries: bestAvg.take(5).toList(),
                        data: data,
                        tournamentName: tournament.name,
                        tournamentId: tournament.id,
                        headlineBuilder: (e) =>
                            'Avg ${e.bowlingAverage.toStringAsFixed(2)}',
                        statBuilder: (e) =>
                            'Avg ${e.bowlingAverage.toStringAsFixed(2)} (${e.wickets} wkts)',
                        chipsBuilder: (e) => [
                          ('Wkts', '${e.wickets}'),
                          ('Runs', '${e.runsConceded}'),
                          ('Econ', CricketFormatters.rate(e.economy)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CapBoardCard extends StatelessWidget {
  const _CapBoardCard({
    required this.title,
    required this.badgeLabel,
    required this.color,
    required this.icon,
    required this.entries,
    required this.data,
    required this.tournamentName,
    required this.tournamentId,
    required this.headlineBuilder,
    required this.statBuilder,
    required this.chipsBuilder,
    this.isHero = false,
  });

  final String title;
  final String badgeLabel;
  final Color color;
  final IconData icon;
  final List<LeaderboardEntry> entries;
  final AppDataState data;
  final String tournamentName;
  final String tournamentId;
  final String Function(LeaderboardEntry) headlineBuilder;
  final String Function(LeaderboardEntry) statBuilder;
  final List<(String, String)> Function(LeaderboardEntry) chipsBuilder;
  final bool isHero;

  void _shareEntry(BuildContext context, LeaderboardEntry e, int rank) {
    showSocialAwardCardDialog(
      context,
      data: SocialAwardCardData(
        playerId: e.playerId,
        playerName: e.playerName,
        teamShortName: e.teamShortName,
        badgeLabel: rank == 1 ? badgeLabel : '$badgeLabel #$rank',
        categoryLabel: 'Tournament',
        headlineStat: headlineBuilder(e),
        detailLine: statBuilder(e),
        contextTitle: tournamentName,
        subtitle: rank == 1 ? 'Current Tournament Leader' : 'Rank #$rank Leaderboard',
        shareUrl: AppConfig.tournamentShareUrl(tournamentId),
        icon: icon,
        isHero: isHero || rank == 1,
        statChips: chipsBuilder(e),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                if (entries.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    onPressed: () => _shareEntry(context, entries.first, 1),
                    icon: const Icon(Icons.share_rounded, size: 14),
                    label: const Text('Story', style: TextStyle(fontSize: 11.5)),
                  ),
              ],
            ),
            const Divider(height: 16),
            if (entries.isEmpty)
              const Text('No stats recorded yet.')
            else
              ...List.generate(entries.length, (i) {
                final e = entries[i];
                final avatarUrl = data.playerById(e.playerId)?.avatarUrl;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onTap: () => context.push('/player/${e.playerId}'),
                  leading: SizedBox(
                    width: 58,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          child: Text(
                            '${i + 1}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: i == 0 ? color : CricColors.roseSand,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        PlayerAvatar(
                          name: e.playerName,
                          avatarUrl: avatarUrl,
                          radius: 17,
                          highlight: i == 0,
                          ringColor: i == 0 ? color : CricColors.border,
                        ),
                      ],
                    ),
                  ),
                  title: Text(
                    '${e.playerName} (${e.teamShortName})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  subtitle: i == 0
                      ? Text(
                          '${e.matches} match${e.matches == 1 ? '' : 'es'} · Leader',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: color.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statBuilder(e),
                        style: AppTheme.tabular.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Share Instagram Story Card',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        icon: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: CricColors.roseSand,
                        ),
                        onPressed: () => _shareEntry(context, e, i + 1),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
