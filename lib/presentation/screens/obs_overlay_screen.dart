import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../providers/app_providers.dart';
import '../widgets/ball_chip.dart';

/// Transparent / chroma-key (`?chroma=1`) lower-third live ticker route
/// designed for OBS Studio and YouTube Live browser sources.
class ObsOverlayScreen extends ConsumerWidget {
  const ObsOverlayScreen({
    super.key,
    required this.matchId,
    this.chromaKey = false,
  });

  final String matchId;
  final bool chromaKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final match = data.matchById(matchId);

    if (match == null) {
      return Scaffold(
        backgroundColor: chromaKey ? const Color(0xFF00FF00) : Colors.transparent,
        body: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xE60B1120),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CricColors.wicketRed),
            ),
            child: const Text(
              'Match not found for overlay.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    final inns = data.inningsForMatch(match.id);
    final currentInn = inns.isNotEmpty ? inns.last : null;
    final snap = currentInn != null ? data.projectInnings(currentInn, match) : null;
    final batTeam = currentInn != null ? data.teamById(currentInn.battingTeamId) : null;
    final bowlTeam = currentInn != null ? data.teamById(currentInn.bowlingTeamId) : null;
    final striker = data.playerById(snap?.strikerId);
    final nonStriker = data.playerById(snap?.nonStrikerId);
    final bowler = data.playerById(snap?.currentBowlerId);
    final strikerLine = snap?.batterLine(snap.strikerId);
    final nonStrikerLine = snap?.batterLine(snap.nonStrikerId);
    final bowlerLine = snap?.bowlerLine(snap.currentBowlerId);

    return Scaffold(
      backgroundColor: chromaKey ? const Color(0xFF00FF00) : Colors.transparent,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1180),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xF00B1120), Color(0xF00E2940)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: snap?.isFreeHitActive == true
                    ? CricColors.freeHitViolet
                    : CricColors.pitchGreen,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 6)),
              ],
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 10,
              children: [
                // Team & Score Pill
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: CricColors.pitchGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${batTeam?.shortName ?? 'BAT'} v ${bowlTeam?.shortName ?? 'BWL'}',
                        style: const TextStyle(
                          color: Color(0xFF042F1E),
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      snap != null ? '${snap.totalRuns}/${snap.wickets}' : '0/0',
                      style: AppTheme.tabular.copyWith(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      snap != null
                          ? '(${CricketFormatters.ballsToOvers(snap.legalBalls, ballsPerOver: match.rulesConfig.ballsPerOver)})'
                          : '(0.0)',
                      style: AppTheme.tabular.copyWith(
                        color: Colors.white70,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),

                // Batters
                if (snap != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${striker?.shortName ?? '-'}*  ${strikerLine?.runs ?? 0}(${strikerLine?.balls ?? 0})',
                            style: AppTheme.tabular.copyWith(
                              color: CricColors.pitchGreen,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${nonStriker?.shortName ?? '-'}   ${nonStrikerLine?.runs ?? 0}(${nonStrikerLine?.balls ?? 0})',
                            style: AppTheme.tabular.copyWith(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 22),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${bowler?.shortName ?? '-'} ${bowlerLine?.wickets ?? 0}-${bowlerLine?.runsConceded ?? 0}',
                            style: AppTheme.tabular.copyWith(
                              color: CricColors.electricSky,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            snap.targetRuns != null
                                ? 'NEED ${snap.runsNeeded} OFF ${snap.ballsRemaining}'
                                : 'CRR ${CricketFormatters.rate(snap.currentRunRate)}',
                            style: AppTheme.tabular.copyWith(
                              color: CricColors.amberBoundary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                // Recent Balls + Free Hit indicator
                if (snap != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (snap.isFreeHitActive)
                        Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: CricColors.freeHitViolet,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'FREE HIT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ...snap.activeEvents.reversed
                          .take(6)
                          .toList()
                          .reversed
                          .map((e) => Padding(
                                padding: const EdgeInsets.only(left: 5),
                                child: BallChip(event: e, size: 28),
                              )),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
