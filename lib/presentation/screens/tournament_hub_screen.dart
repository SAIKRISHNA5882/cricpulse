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

                  // TAB 3: Orange Cap, Purple Cap & MVP
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _CapBoardCard(
                        title: 'Orange Cap — Most Runs',
                        color: CricColors.orangeCap,
                        icon: Icons.workspace_premium_rounded,
                        entries: orange.take(5).toList(),
                        statBuilder: (e) => '${e.runs} runs (SR ${CricketFormatters.rate(e.strikeRate, decimals: 0)})',
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Purple Cap — Most Wickets',
                        color: CricColors.purpleCap,
                        icon: Icons.sports_baseball_rounded,
                        entries: purple.take(5).toList(),
                        statBuilder: (e) => '${e.wickets} wkts (Econ ${CricketFormatters.rate(e.economy)})',
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'MVP Leaderboard',
                        color: CricColors.pitchGreen,
                        icon: Icons.star_rounded,
                        entries: mvp.take(5).toList(),
                        statBuilder: (e) => '${e.mvpPoints.toStringAsFixed(1)} pts',
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Super Striker — Highest Strike Rate',
                        color: CricColors.coral,
                        icon: Icons.bolt_rounded,
                        entries: superStrikers.take(5).toList(),
                        statBuilder: (e) => 'SR ${CricketFormatters.rate(e.strikeRate, decimals: 1)} (${e.runs}/${e.ballsFaced})',
                      ),
                      const SizedBox(height: 14),
                      _CapBoardCard(
                        title: 'Best Bowling Average',
                        color: CricColors.roseSand,
                        icon: Icons.analytics_rounded,
                        entries: bestAvg.take(5).toList(),
                        statBuilder: (e) => 'Avg ${e.bowlingAverage.toStringAsFixed(2)} (${e.wickets} wkts)',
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
    required this.color,
    required this.icon,
    required this.entries,
    required this.statBuilder,
  });

  final String title;
  final Color color;
  final IconData icon;
  final List<LeaderboardEntry> entries;
  final String Function(LeaderboardEntry) statBuilder;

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
                Text(title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ],
            ),
            const Divider(height: 18),
            if (entries.isEmpty)
              const Text('No stats recorded yet.')
            else
              ...List.generate(entries.length, (i) {
                final e = entries[i];
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onTap: () => context.push('/player/${e.playerId}'),
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: color.withValues(alpha: i == 0 ? 0.9 : 0.2),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: i == 0 ? Colors.white : color,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  title: Text('${e.playerName} (${e.teamShortName})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  trailing: Text(
                    statBuilder(e),
                    style: AppTheme.tabular.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: color,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
