import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/engines/match_awards_calculator.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/scorecard_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/ball_chip.dart';
import '../widgets/cricket_charts.dart';
import '../widgets/match_awards_panel.dart';
import '../widgets/player_avatar.dart';

class MatchCenterScreen extends ConsumerWidget {
  const MatchCenterScreen({super.key, required this.matchId});

  final String matchId;

  void _showShareQrModal(BuildContext context, CricketMatch match) {
    final shareUrl = AppConfig.matchShareUrl(match.id);
    final overlayUrl = AppConfig.overlayShareUrl(match.id);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share Live Scorecard & OBS'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: QrImageView(
                  data: shareUrl,
                  size: 180,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                shareUrl,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              if (!AppConfig.isSupabaseActive) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: CricColors.amberBoundary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Tip: Right now scores save on this phone only. Turn on free Supabase online sync so friends far away see every ball live!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: shareUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Match URL copied!')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('Match URL'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: overlayUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('OBS Overlay URL copied!')),
                        );
                      },
                      icon: const Icon(Icons.cast_connected_rounded, size: 15),
                      label: const Text('OBS Link'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final match = data.matchById(matchId);
    if (match == null) {
      return AppShell(
        title: 'Match Center',
        showBack: true,
        body: const Center(child: Text('Match not found.')),
      );
    }

    final inns = data.inningsForMatch(match.id);
    final snapshots = inns.map((i) => data.projectInnings(i, match)!).toList();
    final awards = MatchAwardsCalculator.compute(
      match: match,
      innings: inns,
      events: data.ballEvents,
      teams: data.teams,
      precomputedSnapshots: snapshots,
    );
    final teamA = data.teamById(match.teamAId);
    final teamB = data.teamById(match.teamBId);
    final activeSnap = snapshots.isNotEmpty ? snapshots.last : null;

    return DefaultTabController(
      length: 4,
      child: AppShell(
        title: match.title,
        showBack: true,
        actions: [
          IconButton(
            tooltip: 'Share QR / OBS Link',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () => _showShareQrModal(context, match),
          ),
          IconButton(
            tooltip: 'OBS Broadcast Strip',
            icon: const Icon(Icons.cast_connected_rounded),
            onPressed: () => context.push('/overlay/${match.id}'),
          ),
        ],
        body: Column(
          children: [
            // Score Summary Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFEFF6FF),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: CricColors.border,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: CricColors.primaryInk.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: match.status == MatchStatus.live
                                ? CricColors.wicketRed
                                : CricColors.royalBlue,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            match.status.name.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${match.rulesConfig.presetLabel} · ${match.venue}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CricColors.secondaryInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!match.isLocked)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: CricColors.royalBlue,
                            ),
                            onPressed: () => context.push('/score/${match.id}'),
                            icon: const Icon(Icons.edit_rounded, size: 15),
                            label: const Text('Score'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < inns.length; i++)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data.teamById(inns[i].battingTeamId)?.name ?? 'Team',
                                style: const TextStyle(
                                  color: CricColors.secondaryInk,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${snapshots[i].totalRuns}/${snapshots[i].wickets} '
                                '(${CricketFormatters.ballsToOvers(snapshots[i].legalBalls, ballsPerOver: match.rulesConfig.ballsPerOver)})',
                                style: AppTheme.tabular.copyWith(
                                  color: CricColors.primaryInk,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    if (match.resultSummary.isNotEmpty || activeSnap?.targetRuns != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        match.resultSummary.isNotEmpty
                            ? match.resultSummary
                            : activeSnap!.targetAchieved
                                ? 'Target achieved!'
                                : 'Need ${activeSnap.runsNeeded} off ${activeSnap.ballsRemaining} balls · RRR ${CricketFormatters.rate(activeSnap.requiredRunRate ?? 0)}',
                        style: const TextStyle(
                          color: Color(0xFFEA580C),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    if (match.status == MatchStatus.completed && awards.mvp != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: CricColors.scarlet.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: CricColors.scarlet.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlayerAvatar(
                              name: awards.mvp!.playerName,
                              avatarUrl: data
                                  .playerById(awards.mvp!.playerId)
                                  ?.avatarUrl,
                              radius: 12,
                              highlight: true,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                'MVP: ${awards.mvp!.playerName} (${awards.mvp!.teamShortName}) · ${awards.mvp!.detailLine}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: CricColors.ivory,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Live Feed'),
                Tab(text: 'Full Scorecard'),
                Tab(text: 'Awards'),
                Tab(text: 'Analytics'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // TAB 1: Commentary & Recent Balls
                  activeSnap == null
                      ? const Center(child: Text('Match has not started yet.'))
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: activeSnap.activeEvents.reversed
                                  .take(12)
                                  .map((e) => BallChip(event: e))
                                  .toList(),
                            ),
                            const SizedBox(height: 16),
                            ...activeSnap.activeEvents.reversed.map((e) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: SizedBox(
                                      width: 48,
                                      child: Center(child: BallChip(event: e, size: 34)),
                                    ),
                                    title: Text(
                                      e.commentary.isNotEmpty ? e.commentary : e.shortToken,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      'Over ${e.overNumber}.${e.ballInOver} · ${e.syncStatus.name}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                )),
                          ],
                        ),

                  // TAB 2: Full Scorecard (Batting, Bowling, Extras, FOW, Partnerships)
                  inns.isEmpty
                      ? const Center(child: Text('No innings recorded yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: inns.length,
                          itemBuilder: (context, idx) {
                            final inn = inns[idx];
                            final snap = snapshots[idx];
                            final bt = data.teamById(inn.battingTeamId);
                            return _InningsScorecardCard(
                              title: '${bt?.name ?? 'Team'} — Innings ${inn.inningsNumber}',
                              snapshot: snap,
                              data: data,
                              awards: awards,
                              ballsPerOver: match.rulesConfig.ballsPerOver,
                            );
                          },
                        ),

                  // TAB 3: Match Awards, Stats & Player Tags
                  MatchAwardsPanel(
                    summary: awards,
                    isCompleted: match.status == MatchStatus.completed,
                    resultSummary: match.resultSummary,
                    matchTitle: match.title,
                    matchId: match.id,
                  ),

                  // TAB 4: Analytics (Manhattan, Worm, Wagon Wheel, Pitch Map)
                  snapshots.isEmpty
                      ? const Center(child: Text('Play some overs to view analytics.'))
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            WormChart(
                              firstInnings: snapshots.first.overSummaries,
                              secondInnings: snapshots.length > 1
                                  ? snapshots[1].overSummaries
                                  : null,
                              firstLabel: teamA?.shortName ?? 'INN 1',
                              secondLabel: snapshots.length > 1
                                  ? (teamB?.shortName ?? 'INN 2')
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            ManhattanChart(
                              overs: activeSnap!.overSummaries,
                              title: 'Manhattan — Runs per Over (Current Innings)',
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              alignment: WrapAlignment.center,
                              children: [
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        const Text('Wagon Wheel',
                                            style: TextStyle(fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 12),
                                        WagonWheelChart(
                                          shots: activeSnap.wagonShots,
                                          size: 240,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        const Text('Pitch Map',
                                            style: TextStyle(fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 12),
                                        PitchMapChart(
                                          dots: activeSnap.pitchDots,
                                          width: 190,
                                          height: 240,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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

class _InningsScorecardCard extends StatelessWidget {
  const _InningsScorecardCard({
    required this.title,
    required this.snapshot,
    required this.data,
    required this.awards,
    required this.ballsPerOver,
  });

  final String title;
  final InningsSnapshot snapshot;
  final AppDataState data;
  final MatchAwardsSummary awards;
  final int ballsPerOver;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                Text(
                  '${snapshot.totalRuns}/${snapshot.wickets} '
                  '(${CricketFormatters.ballsToOvers(snapshot.legalBalls, ballsPerOver: ballsPerOver)})',
                  style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ],
            ),
            const Divider(height: 20),
            const Text('BATTING',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                headingRowHeight: 34,
                dataRowMinHeight: 44,
                dataRowMaxHeight: 72,
                columns: const [
                  DataColumn(label: Text('Batter')),
                  DataColumn(label: Text('R'), numeric: true),
                  DataColumn(label: Text('B'), numeric: true),
                  DataColumn(label: Text('4s'), numeric: true),
                  DataColumn(label: Text('6s'), numeric: true),
                  DataColumn(label: Text('SR'), numeric: true),
                ],
                rows: snapshot.battingCard.map((b) {
                  final p = data.playerById(b.playerId);
                  final batTags = awards
                      .tagsForPlayer(b.playerId)
                      .where((k) =>
                          k == MatchAwardKind.mvp ||
                          k == MatchAwardKind.highestRunScorer ||
                          k == MatchAwardKind.superStriker)
                      .toList();
                  return DataRow(cells: [
                    DataCell(
                      InkWell(
                        onTap: () => context.push('/player/${b.playerId}'),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p?.shortName ?? b.playerId}${b.isOnStrike ? '*' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              b.dismissalText,
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                            if (batTags.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                children: batTags
                                    .map((k) => AwardTagPill(kind: k, compact: true))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    DataCell(Text('${b.runs}', style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w800))),
                    DataCell(Text('${b.balls}', style: AppTheme.tabular)),
                    DataCell(Text('${b.fours}', style: AppTheme.tabular)),
                    DataCell(Text('${b.sixes}', style: AppTheme.tabular)),
                    DataCell(Text(CricketFormatters.rate(b.strikeRate, decimals: 1), style: AppTheme.tabular)),
                  ]);
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Extras: ${snapshot.extras.total} '
              '(WD ${snapshot.extras.wides}, NB ${snapshot.extras.noBalls}, '
              'B ${snapshot.extras.byes}, LB ${snapshot.extras.legByes}, P ${snapshot.extras.penalties})',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const Divider(height: 24),
            const Text('BOWLING',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 22,
                headingRowHeight: 34,
                dataRowMinHeight: 40,
                dataRowMaxHeight: 68,
                columns: const [
                  DataColumn(label: Text('Bowler')),
                  DataColumn(label: Text('O'), numeric: true),
                  DataColumn(label: Text('M'), numeric: true),
                  DataColumn(label: Text('R'), numeric: true),
                  DataColumn(label: Text('W'), numeric: true),
                  DataColumn(label: Text('Econ'), numeric: true),
                ],
                rows: snapshot.bowlingCard.map((bw) {
                  final p = data.playerById(bw.playerId);
                  final bowlTags = awards
                      .tagsForPlayer(bw.playerId)
                      .where((k) =>
                          k == MatchAwardKind.mvp ||
                          k == MatchAwardKind.bestBowler ||
                          k == MatchAwardKind.bestWicketTaker ||
                          k == MatchAwardKind.bestBowlingAverage)
                      .toList();
                  return DataRow(cells: [
                    DataCell(InkWell(
                      onTap: () => context.push('/player/${bw.playerId}'),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p?.shortName ?? bw.playerId,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (bowlTags.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              children: bowlTags
                                  .map((k) => AwardTagPill(kind: k, compact: true))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    )),
                    DataCell(Text(
                        CricketFormatters.ballsToOvers(bw.legalBalls, ballsPerOver: ballsPerOver),
                        style: AppTheme.tabular)),
                    DataCell(Text('${bw.maidens}', style: AppTheme.tabular)),
                    DataCell(Text('${bw.runsConceded}', style: AppTheme.tabular)),
                    DataCell(Text('${bw.wickets}',
                        style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w800))),
                    DataCell(Text(CricketFormatters.rate(bw.economy(ballsPerOver)),
                        style: AppTheme.tabular)),
                  ]);
                }).toList(),
              ),
            ),
            if (snapshot.fallOfWickets.isNotEmpty) ...[
              const Divider(height: 24),
              const Text('FALL OF WICKETS',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: snapshot.fallOfWickets
                    .map((f) => Chip(
                          label: Text(
                            '${f.wicketNumber}-${f.runsAtFall} '
                            '(${data.playerById(f.dismissedPlayerId)?.shortName ?? ''}, '
                            '${CricketFormatters.ballsToOvers(f.legalBallsAtFall, ballsPerOver: ballsPerOver)})',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ))
                    .toList(),
              ),
            ],
            if (snapshot.partnerships.isNotEmpty) ...[
              const Divider(height: 24),
              const Text('PARTNERSHIPS',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
              const SizedBox(height: 8),
              ...snapshot.partnerships.map((ps) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${data.playerById(ps.batter1Id)?.shortName ?? ''} & '
                            '${data.playerById(ps.batter2Id)?.shortName ?? ''}'
                            '${ps.isCurrent ? ' *' : ''}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${ps.runs} (${ps.balls})',
                          style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
