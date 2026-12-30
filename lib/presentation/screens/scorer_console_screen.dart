import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/engines/match_awards_calculator.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/scorecard_models.dart';
import '../../domain/models/team_player.dart';
import '../providers/app_providers.dart';
import '../widgets/ball_chip.dart';
import '../widgets/cricket_animations.dart';
import '../widgets/cricket_charts.dart';
import '../widgets/match_awards_panel.dart';
import '../widgets/sync_status_badge.dart';

class ScorerConsoleScreen extends ConsumerStatefulWidget {
  const ScorerConsoleScreen({super.key, required this.matchId});

  final String matchId;

  @override
  ConsumerState<ScorerConsoleScreen> createState() =>
      _ScorerConsoleScreenState();
}

class _ScorerConsoleScreenState extends ConsumerState<ScorerConsoleScreen> {
  bool _askWagonWheel = false;
  String? _selectedBowlerOverride;
  bool _bootstrapped = false;
  final Set<String> _openersPromptedInningsIds = {};

  CelebrationType? _celebrationType;
  String _celebrationSubtitle = '';
  int _celebrationKey = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_bootstrapped) {
        _bootstrapped = true;
        ref.read(appDataProvider.notifier).startInningsIfMissing(widget.matchId);
      }
    });
  }

  /// Opens a clear picker to choose Opening Striker, Non-Striker, and Bowler
  /// from the actual batting & bowling teams.
  Future<void> _showOpeningPlayersPopup({
    required InningsRecord innings,
    required Team batTeam,
    required Team bowlTeam,
  }) async {
    if (batTeam.players.isEmpty || bowlTeam.players.isEmpty) return;

    String strikerId = batTeam.players.any((p) => p.id == innings.openingStrikerId)
        ? innings.openingStrikerId!
        : batTeam.players.first.id;

    String nonStrikerId =
        batTeam.players.any((p) => p.id == innings.openingNonStrikerId && p.id != strikerId)
            ? innings.openingNonStrikerId!
            : batTeam.players.firstWhere(
                (p) => p.id != strikerId,
                orElse: () => batTeam.players.first,
              ).id;

    String bowlerId = bowlTeam.players.any((p) => p.id == innings.openingBowlerId)
        ? innings.openingBowlerId!
        : bowlTeam.players.first.id;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Opening Players (Inn ${innings.inningsNumber})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                '${batTeam.name} batting · ${bowlTeam.name} bowling',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BATTING — ${batTeam.name.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('popup-s-$strikerId'),
                    initialValue: strikerId,
                    decoration: const InputDecoration(
                      labelText: 'Opening Batsman 1 (On Strike *)',
                      prefixIcon: Icon(Icons.sports_cricket_rounded),
                    ),
                    items: batTeam.players
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(p.fullName, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setD(() {
                        strikerId = v;
                        if (nonStrikerId == strikerId && batTeam.players.length > 1) {
                          nonStrikerId = batTeam.players
                              .firstWhere((p) => p.id != strikerId)
                              .id;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('popup-ns-$nonStrikerId'),
                    initialValue: nonStrikerId,
                    decoration: const InputDecoration(
                      labelText: 'Opening Batsman 2 (Runner)',
                      prefixIcon: Icon(Icons.directions_run_rounded),
                    ),
                    items: batTeam.players
                        .where((p) => batTeam.players.length == 1 || p.id != strikerId)
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(p.fullName, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setD(() => nonStrikerId = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'BOWLING — ${bowlTeam.name.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: Theme.of(ctx).colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('popup-bw-$bowlerId'),
                    initialValue: bowlerId,
                    decoration: const InputDecoration(
                      labelText: 'Opening Bowler',
                      prefixIcon: Icon(Icons.sports_baseball_rounded),
                    ),
                    items: bowlTeam.players
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(p.fullName, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setD(() => bowlerId = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text(
                  'Confirm Openers & Start!',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      await ref.read(appDataProvider.notifier).updateInningsOpeners(
            inningsId: innings.id,
            strikerId: strikerId,
            nonStrikerId: nonStrikerId,
            bowlerId: bowlerId,
          );
      setState(() => _selectedBowlerOverride = bowlerId);
    }
  }

  void _triggerCelebration(CelebrationType type, String subtitle) {
    setState(() {
      _celebrationKey++;
      _celebrationType = type;
      _celebrationSubtitle = subtitle;
    });
  }

  Future<void> _submitDelivery({
    required CricketMatch match,
    required InningsRecord innings,
    required InningsSnapshot snap,
    required Team batTeam,
    required Team bowlTeam,
    int runsOffBat = 0,
    ExtraType extraType = ExtraType.none,
    int extraRuns = 0,
    WicketType wicketType = WicketType.none,
    String? dismissedId,
    String? fielderId,
    String? newBatterId,
    bool isNoBallFoot = true,
  }) async {
    HapticFeedback.lightImpact();

    double? wwX;
    double? wwY;
    if (_askWagonWheel &&
        extraType != ExtraType.wide &&
        extraType != ExtraType.penalty &&
        runsOffBat > 0) {
      final point = await _showWagonWheelPicker();
      if (point != null) {
        wwX = point.dx;
        wwY = point.dy;
      }
    }

    final prevOversCount = snap.overSummaries.length;

    // Trigger immediate bat/ball/fireworks/wicket animation!
    final strikerName = ref.read(appDataProvider).playerById(snap.strikerId)?.shortName ?? 'Batter';
    if (wicketType.isDismissal) {
      _triggerCelebration(CelebrationType.wicket, '$strikerName — ${wicketType.displayLabel}');
    } else if (runsOffBat == 6) {
      _triggerCelebration(CelebrationType.six, 'Massive hit by $strikerName!');
    } else if (runsOffBat == 4) {
      _triggerCelebration(CelebrationType.four, 'Super shot by $strikerName!');
    } else if (runsOffBat == 1 || runsOffBat == 3) {
      _triggerCelebration(CelebrationType.strikeSwap, '$runsOffBat run · Strike Changed');
    } else if (extraType == ExtraType.none) {
      _triggerCelebration(
        CelebrationType.batAndBall,
        runsOffBat == 0 ? 'Dot Ball' : '$runsOffBat Runs!',
      );
    }

    await ref.read(appDataProvider.notifier).recordBall(
          match: match,
          innings: innings,
          currentSnapshot: snap,
          runsOffBat: runsOffBat,
          extraType: extraType,
          extraRuns: extraRuns,
          wicketType: wicketType,
          dismissedPlayerId: dismissedId,
          fielderId: fielderId,
          newBatterId: newBatterId,
          overrideBowlerId: _selectedBowlerOverride ?? snap.currentBowlerId,
          wagonWheelX: wwX,
          wagonWheelY: wwY,
          isNoBallFoot: isNoBallFoot,
        );
    setState(() => _selectedBowlerOverride = null);

    // Check post-ball state for automatic Over Completed + Next Bowler popups!
    if (!mounted) return;
    final updatedData = ref.read(appDataProvider);
    final updatedMatch = updatedData.matchById(match.id);
    if (updatedMatch == null) return;
    final updatedInns = updatedData.inningsForMatch(match.id);
    if (updatedInns.isEmpty) return;
    final currentInn = updatedInns.last;
    if (currentInn.id != innings.id) return;
    final postSnap = updatedData.projectInnings(currentInn, updatedMatch);
    if (postSnap == null) return;

    if (postSnap.overSummaries.length > prevOversCount && !postSnap.isInningsComplete) {
      final completedOver = postSnap.overSummaries.last;
      // Give fireworks/boundary animation a quick beat to shine before showing Over popup
      final delayMs = (runsOffBat == 6 || runsOffBat == 4 || wicketType.isDismissal) ? 900 : 250;
      await Future<void>.delayed(Duration(milliseconds: delayMs));
      if (!mounted) return;
      await _showOverCompletedDialog(
        over: completedOver,
        bowlTeam: bowlTeam,
        snap: postSnap,
        ballsPerOver: updatedMatch.rulesConfig.ballsPerOver,
      );
    } else if (postSnap.isInningsComplete && updatedMatch.status == MatchStatus.completed) {
      final delayMs = (runsOffBat == 6 || runsOffBat == 4 || wicketType.isDismissal) ? 950 : 350;
      await Future<void>.delayed(Duration(milliseconds: delayMs));
      if (!mounted) return;
      await _showMatchCompletedAwardsDialog(updatedMatch);
    }
  }

  /// Automatic Over Completed Analysis Popup -> chains into Select Next Bowler Popup!
  Future<void> _showOverCompletedDialog({
    required OverSummary over,
    required Team bowlTeam,
    required InningsSnapshot snap,
    required int ballsPerOver,
  }) async {
    final fours = over.balls.where((b) => b.runsOffBat == 4).length;
    final sixes = over.balls.where((b) => b.runsOffBat == 6).length;
    final dots = over.balls
        .where((b) => b.extraType == ExtraType.none && b.runsOffBat == 0 && !b.wicketType.isDismissal)
        .length;
    final extras = over.balls.fold<int>(0, (sum, b) => sum + b.extraRuns);
    final bowlerName = ref.read(appDataProvider).playerById(over.bowlerId)?.fullName ?? 'Bowler';

    final pickNext = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: CricColors.pitchGreen.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.check_circle_rounded, color: CricColors.pitchGreen, size: 28),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Over ${over.overNumber + 1} Completed!',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    'Bowled by $bowlerName',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: over.balls.map((e) => BallChip(event: e, size: 34)).toList(),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.35,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _OverStatBox(label: 'RUNS', value: '${over.runs}', color: CricColors.royalBlue),
                _OverStatBox(label: 'WICKETS', value: '${over.wickets}', color: CricColors.wicketRed),
                _OverStatBox(label: 'EXTRAS', value: '$extras', color: CricColors.extraCyan),
                _OverStatBox(label: 'FOURS', value: '$fours', color: CricColors.electricSky),
                _OverStatBox(label: 'SIXES', value: '$sixes', color: CricColors.saffron),
                _OverStatBox(label: 'DOTS', value: '$dots', color: CricColors.pitchGreen),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Team Score: ${snap.totalRuns}/${snap.wickets}',
              style: AppTheme.tabular.copyWith(fontSize: 15, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: CricColors.royalBlue),
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.sports_baseball_rounded),
              label: const Text(
                'Select Next Bowler →',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );

    if (pickNext == true && mounted) {
      await _showNextBowlerPopup(
        bowlTeam: bowlTeam,
        snap: snap,
        ballsPerOver: ballsPerOver,
      );
    }
  }

  /// Automatic Next Bowler Picker displaying the bowling team's actual players.
  Future<void> _showNextBowlerPopup({
    required Team bowlTeam,
    required InningsSnapshot snap,
    required int ballsPerOver,
  }) async {
    final picked = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Next Bowler',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            Text(
              'Bowling Team: ${bowlTeam.name}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: bowlTeam.players.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (ctx, i) {
              final p = bowlTeam.players[i];
              final line = snap.bowlerLine(p.id);
              final isLast = p.id == snap.previousOverBowlerId;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isLast
                        ? CricColors.amberBoundary
                        : Theme.of(ctx).colorScheme.outline,
                  ),
                ),
                leading: CircleAvatar(
                  backgroundColor: isLast
                      ? CricColors.amberBoundary.withValues(alpha: 0.2)
                      : CricColors.royalBlue.withValues(alpha: 0.14),
                  child: Text(
                    '${p.jerseyNumber > 0 ? p.jerseyNumber : i + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: isLast ? CricColors.saffron : CricColors.royalBlue,
                    ),
                  ),
                ),
                title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  isLast
                      ? 'Bowled last over · ${line?.wickets ?? 0}-${line?.runsConceded ?? 0} (${CricketFormatters.ballsToOvers(line?.legalBalls ?? 0, ballsPerOver: ballsPerOver)})'
                      : line != null
                          ? '${line.wickets}-${line.runsConceded} (${CricketFormatters.ballsToOvers(line.legalBalls, ballsPerOver: ballsPerOver)} ov)'
                          : 'Not bowled yet',
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: isLast ? CricColors.saffron : CricColors.royalBlue,
                ),
                onTap: () => Navigator.pop(ctx, p.id),
              );
            },
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      final pName = bowlTeam.players.where((p) => p.id == picked).firstOrNull?.fullName ?? 'Bowler';
      setState(() => _selectedBowlerOverride = picked);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Next Bowler selected: $pName')),
      );
    }
  }

  /// Dedicated "Who is the Next Batsman?" popup after a wicket falls!
  Future<String?> _showNextBatsmanPopup({
    required Team batTeam,
    required List<Player> availableBatters,
  }) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Next Batsman',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            Text(
              'Batting Team: ${batTeam.name}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: availableBatters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (ctx, i) {
              final p = availableBatters[i];
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Theme.of(ctx).colorScheme.outline),
                ),
                leading: CircleAvatar(
                  backgroundColor: CricColors.pitchGreen.withValues(alpha: 0.16),
                  child: const Icon(Icons.sports_cricket_rounded,
                      size: 18, color: CricColors.pitchGreen),
                ),
                title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('#${p.jerseyNumber > 0 ? p.jerseyNumber : i + 1} · ${p.role.label}'),
                trailing: const Icon(Icons.chevron_right_rounded, color: CricColors.pitchGreen),
                onTap: () => Navigator.pop(ctx, p.id),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<Offset?> _showWagonWheelPicker() async {
    Offset? picked;
    return showModalBottomSheet<Offset?>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Tap Where the Ball Went (Optional)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                WagonWheelChart(
                  shots: const [],
                  size: 250,
                  selectedPoint: picked,
                  onTapPosition: (x, y) => setModalState(() => picked = Offset(x, y)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, null),
                        child: const Text('Skip'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, picked),
                        child: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openExtrasDialog({
    required CricketMatch match,
    required InningsRecord innings,
    required InningsSnapshot snap,
    required Team batTeam,
    required Team bowlTeam,
    required ExtraType extraType,
  }) async {
    int extraRuns = extraType == ExtraType.wide ? match.rulesConfig.wideRuns : 1;
    int batRuns = 0;
    bool footNb = true;
    WicketType extraWicket = WicketType.none;
    String dismissedId = snap.strikerId ?? batTeam.players.first.id;
    String? fielderId =
        bowlTeam.players.isNotEmpty ? bowlTeam.players.first.id : null;

    final isFreeHit = snap.isFreeHitActive;
    final ruleHint = switch (extraType) {
      ExtraType.noBall => isFreeHit
          ? '⚡ Free Hit STAYS ON! +1 No-Ball, re-bowl this ball, and the NEXT ball is STILL a Free Hit. Only Run Out is allowed.'
          : '⚡ Next ball is a FREE HIT! +1 No-Ball, re-bowl this ball. Bowled, Caught, LBW & Stumped are NOT OUT — only Run Out counts.',
      ExtraType.wide => isFreeHit
          ? '⚡ Free Hit STAYS ON! Because this is a Wide, re-bowl this ball and the NEXT ball is STILL a Free Hit. Only Run Out counts (Stumped is NOT OUT).'
          : '+1 Wide run, re-bowl this ball. Stumped & Run Out are allowed (Bowled, Caught & LBW are NOT OUT).',
      ExtraType.bye || ExtraType.legBye => isFreeHit
          ? 'Legal ball — Free Hit ENDS after this ball.'
          : 'Legal ball — counts toward the over.',
      _ => '',
    };

    final allowedExtraWickets = <WicketType>[
      WicketType.none,
      WicketType.runOut,
      if (extraType == ExtraType.wide && !isFreeHit) WicketType.stumped,
    ];

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    switch (extraType) {
                      ExtraType.wide =>
                        isFreeHit ? 'Wide Ball (Free Hit Stays ON!)' : 'Wide Ball',
                      ExtraType.noBall =>
                        isFreeHit ? 'No-Ball (Free Hit Stays ON!)' : 'No-Ball (Next Ball Free Hit!)',
                      ExtraType.bye => 'Byes',
                      ExtraType.legBye => 'Leg Byes',
                      _ => 'Extras',
                    },
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  if (ruleHint.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (extraType == ExtraType.noBall || isFreeHit)
                            ? const Color(0xFFFFF7ED)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (extraType == ExtraType.noBall || isFreeHit)
                              ? const Color(0xFFFDBA74)
                              : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Text(
                        ruleHint,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: (extraType == ExtraType.noBall || isFreeHit)
                              ? const Color(0xFFC2410C)
                              : const Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(extraType == ExtraType.wide
                      ? 'Total wide runs (1 wide + extra runs):'
                      : extraType == ExtraType.noBall
                          ? 'Runs hit by bat (+1 No-Ball auto added):'
                          : 'How many runs?'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final v in extraType == ExtraType.noBall
                          ? [0, 1, 2, 3, 4, 6]
                          : [1, 2, 3, 4, 5])
                        ChoiceChip(
                          label: Text('$v'),
                          selected: (extraType == ExtraType.noBall ? batRuns : extraRuns) == v,
                          onSelected: (_) => setM(() {
                            if (extraType == ExtraType.noBall) {
                              batRuns = v;
                            } else {
                              extraRuns = v;
                            }
                          }),
                        ),
                    ],
                  ),
                  if (extraType == ExtraType.wide || extraType == ExtraType.noBall) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Wicket on this delivery? (optional)',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: allowedExtraWickets
                          .map((w) => ChoiceChip(
                                label: Text(w == WicketType.none ? 'No Wicket' : w.displayLabel),
                                selected: extraWicket == w,
                                onSelected: (_) => setM(() => extraWicket = w),
                              ))
                          .toList(),
                    ),
                    if (extraWicket != WicketType.none) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey('ex-out-$dismissedId'),
                        initialValue: dismissedId,
                        decoration: const InputDecoration(labelText: 'Who got Out?'),
                        items: [
                          if (snap.strikerId != null)
                            DropdownMenuItem(
                              value: snap.strikerId,
                              child: Text(
                                '${batTeam.players.firstWhere((p) => p.id == snap.strikerId, orElse: () => batTeam.players.first).fullName} (Batting)',
                              ),
                            ),
                          if (extraWicket == WicketType.runOut && snap.nonStrikerId != null)
                            DropdownMenuItem(
                              value: snap.nonStrikerId,
                              child: Text(
                                '${batTeam.players.firstWhere((p) => p.id == snap.nonStrikerId, orElse: () => batTeam.players.first).fullName} (Runner)',
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setM(() => dismissedId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey('ex-fld-$fielderId'),
                        initialValue: fielderId,
                        decoration: InputDecoration(
                          labelText: extraWicket == WicketType.stumped
                              ? 'Wicket-keeper'
                              : 'Fielder (Run Out)',
                        ),
                        items: bowlTeam.players
                            .map((p) => DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                            .toList(),
                        onChanged: (v) => setM(() => fielderId = v),
                      ),
                    ],
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Add Ball'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      String? nextBatterId;
      final remainingWkts =
          match.rulesConfig.maxWicketsPerInnings - (snap.wickets + 1);
      if (extraWicket.isDismissal && remainingWkts > 0) {
        final alreadyOut = {...snap.dismissedIds, dismissedId};
        final candidates = batTeam.players
            .where((p) =>
                !alreadyOut.contains(p.id) &&
                p.id != snap.strikerId &&
                p.id != snap.nonStrikerId)
            .toList();
        if (candidates.isNotEmpty) {
          nextBatterId = await _showNextBatsmanPopup(
            batTeam: batTeam,
            availableBatters: candidates,
          );
          if (!mounted) return;
        }
      }

      await _submitDelivery(
        match: match,
        innings: innings,
        snap: snap,
        batTeam: batTeam,
        bowlTeam: bowlTeam,
        runsOffBat: extraType == ExtraType.noBall ? batRuns : 0,
        extraType: extraType,
        extraRuns:
            extraType == ExtraType.noBall ? match.rulesConfig.noBallRuns : extraRuns,
        wicketType: extraWicket,
        dismissedId: extraWicket != WicketType.none ? dismissedId : null,
        fielderId: extraWicket != WicketType.none ? fielderId : null,
        newBatterId: nextBatterId,
        isNoBallFoot: footNb,
      );
    }
  }

  Future<void> _openWicketSheet({
    required CricketMatch match,
    required InningsRecord innings,
    required InningsSnapshot snap,
    required Team batTeam,
    required Team bowlTeam,
  }) async {
    final availableWickets = WicketType.values.where((w) {
      if (w == WicketType.none) return false;
      if (w == WicketType.onePitchCatch && !match.rulesConfig.allowOnePitchCatch) {
        return false;
      }
      if (snap.isFreeHitActive && !w.allowedOnFreeHit) return false;
      return true;
    }).toList();

    var selectedType = availableWickets.first;
    var dismissedId = snap.strikerId ?? batTeam.players.first.id;
    String? fielderId = bowlTeam.players.isNotEmpty ? bowlTeam.players.first.id : null;
    int runsBeforeOut = 0;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bolt_rounded, color: CricColors.wicketRed),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          snap.isFreeHitActive
                              ? 'Wicket (FREE HIT — Run Out only)'
                              : 'How was the Batsman Out?',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  if (snap.isFreeHitActive) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDBA74)),
                      ),
                      child: const Text(
                        'FREE HIT RULE: Bowled, Caught, LBW, Stumped & Hit Wicket are NOT OUT. Only Run Out counts! (After a legal Free Hit ball, Free Hit ends.)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableWickets
                        .map((w) => ChoiceChip(
                              label: Text(w.displayLabel),
                              selected: selectedType == w,
                              onSelected: (_) => setM(() => selectedType = w),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  if (selectedType == WicketType.runOut ||
                      selectedType == WicketType.retiredHurt) ...[
                    DropdownButtonFormField<String>(
                      initialValue: dismissedId,
                      decoration: const InputDecoration(labelText: 'Who got Out?'),
                      items: [
                        if (snap.strikerId != null)
                          DropdownMenuItem(
                            value: snap.strikerId,
                            child: Text(
                              '${batTeam.players.firstWhere((p) => p.id == snap.strikerId, orElse: () => batTeam.players.first).fullName} (Batting)',
                            ),
                          ),
                        if (snap.nonStrikerId != null)
                          DropdownMenuItem(
                            value: snap.nonStrikerId,
                            child: Text(
                              '${batTeam.players.firstWhere((p) => p.id == snap.nonStrikerId, orElse: () => batTeam.players.first).fullName} (Runner)',
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setM(() => dismissedId = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text('Runs taken before out: ',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        for (final r in [0, 1, 2])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text('$r'),
                              selected: runsBeforeOut == r,
                              onSelected: (_) => setM(() => runsBeforeOut = r),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (selectedType == WicketType.caught ||
                      selectedType == WicketType.runOut ||
                      selectedType == WicketType.stumped ||
                      selectedType == WicketType.onePitchCatch) ...[
                    DropdownButtonFormField<String>(
                      initialValue: fielderId,
                      decoration: const InputDecoration(labelText: 'Who caught / ran out?'),
                      items: bowlTeam.players
                          .map((p) =>
                              DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                          .toList(),
                      onChanged: (v) => setM(() => fielderId = v),
                    ),
                    const SizedBox(height: 14),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: CricColors.wicketRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text(
                        'OUT! Confirm Wicket',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    // Immediately show the dedicated "Select Next Batsman" popup if team isn't all out!
    final availableNewBatters = batTeam.players
        .where((p) =>
            !snap.dismissedIds.contains(p.id) &&
            p.id != snap.strikerId &&
            p.id != snap.nonStrikerId)
        .toList();

    final willBeAllOut = (snap.wickets + 1) >= match.rulesConfig.maxWicketsPerInnings;
    String? newBatterId;
    if (!willBeAllOut && availableNewBatters.isNotEmpty) {
      newBatterId = await _showNextBatsmanPopup(
        batTeam: batTeam,
        availableBatters: availableNewBatters,
      );
    }

    if (!mounted) return;
    await _submitDelivery(
      match: match,
      innings: innings,
      snap: snap,
      batTeam: batTeam,
      bowlTeam: bowlTeam,
      runsOffBat: runsBeforeOut,
      wicketType: selectedType,
      dismissedId: dismissedId,
      fielderId: fielderId,
      newBatterId: newBatterId,
    );
  }

  Future<void> _openEditBallSheet(BallEvent event) async {
    int runs = event.runsOffBat;
    ExtraType extra = event.extraType;
    int extraRuns = event.extraRuns;
    WicketType wicket = event.wicketType;

    final save = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit Ball ${event.overNumber}.${event.ballInOver}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [0, 1, 2, 3, 4, 6]
                      .map((r) => ChoiceChip(
                            label: Text('$r'),
                            selected: runs == r,
                            onSelected: (_) => setM(() => runs = r),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ExtraType>(
                  initialValue: extra,
                  decoration: const InputDecoration(labelText: 'Extra Type'),
                  items: ExtraType.values
                      .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setM(() => extra = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<WicketType>(
                  initialValue: wicket,
                  decoration: const InputDecoration(labelText: 'Wicket'),
                  items: WicketType.values
                      .map((w) =>
                          DropdownMenuItem(value: w, child: Text(w.displayLabel)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setM(() => wicket = v);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Save Change'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (save == true) {
      await ref.read(appDataProvider.notifier).editBallEvent(
            original: event,
            runsOffBat: runs,
            extraType: extra,
            extraRuns: extra == ExtraType.none ? 0 : (extraRuns == 0 ? 1 : extraRuns),
            wicketType: wicket,
          );
    }
  }

  Future<void> _openDlsDialog(CricketMatch match) async {
    final targetCtrl = TextEditingController(
      text: '${match.revisedTargetRuns ?? match.targetRuns ?? 120}',
    );
    final oversCtrl = TextEditingController(
      text:
          '${(match.revisedOversBalls ?? match.rulesConfig.maxBallsPerInnings) ~/ match.rulesConfig.ballsPerOver}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Target (Rain / DLS)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'New Target Runs'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: oversCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'New Total Overs'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      final t = int.tryParse(targetCtrl.text) ?? 120;
      final o = int.tryParse(oversCtrl.text) ?? 20;
      await ref.read(appDataProvider.notifier).applyDlsTarget(
            matchId: match.id,
            revisedTarget: t,
            revisedOvers: o,
            notes: 'Revised to $t in $o overs',
          );
    }
  }

  MatchAwardsSummary _computeMatchAwards(CricketMatch match) {
    final data = ref.read(appDataProvider);
    final inns = data.inningsForMatch(match.id);
    final snaps = inns.map((i) => data.projectInnings(i, match)!).toList();
    return MatchAwardsCalculator.compute(
      match: match,
      innings: inns,
      events: data.ballEvents,
      teams: data.teams,
      precomputedSnapshots: snaps,
    );
  }

  /// Post-match Awards & Player Tags summary popup (auto-shown when match finishes).
  Future<void> _showMatchCompletedAwardsDialog(CricketMatch match) async {
    final awards = _computeMatchAwards(match);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: CricColors.scarlet.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CricColors.scarlet.withValues(alpha: 0.65)),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: CricColors.coral,
                size: 26,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Match Complete — Awards!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    match.resultSummary.isNotEmpty
                        ? match.resultSummary
                        : match.title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CricColors.coral,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MVP, Super Striker, Best Bowler, Best Bowling Avg, Best Wicket Taker & Highest Run Scorer:',
                  style: TextStyle(fontSize: 11.5, color: CricColors.roseSand),
                ),
                const SizedBox(height: 12),
                MatchAwardsCompactList(
                  summary: awards,
                  matchTitle: match.title,
                  matchId: match.id,
                  resultSummary: match.resultSummary,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'view'),
            child: const Text('Full Scorecard & Tags'),
          ),
          if (!match.isLocked)
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, 'lock'),
              icon: const Icon(Icons.lock_rounded, size: 16),
              label: const Text('Finish & Lock'),
            )
          else
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'close'),
              child: const Text('Done'),
            ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'view') {
      context.push('/match/${match.id}');
    } else if (action == 'lock') {
      await _openSignOffDialog(match);
    }
  }

  Future<void> _openSignOffDialog(CricketMatch match) async {
    final awards = _computeMatchAwards(match);
    final capA = TextEditingController();
    final capB = TextEditingController();
    final ump = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Finish & Lock Match'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (awards.hasAnyAward) ...[
                  const Text(
                    'FINAL MATCH AWARDS & TAGS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                      color: CricColors.coral,
                    ),
                  ),
                  const SizedBox(height: 8),
                  MatchAwardsCompactList(
                    summary: awards,
                    matchTitle: match.title,
                    matchId: match.id,
                    resultSummary: match.resultSummary,
                  ),
                  const Divider(height: 20),
                ],
                const Text(
                  'Enter captain and umpire names to lock this scorecard and finalize awards.',
                  style: TextStyle(fontSize: 12, color: CricColors.roseSand),
                ),
                const SizedBox(height: 12),
                TextField(controller: capA, decoration: const InputDecoration(labelText: 'Captain 1 Name')),
                const SizedBox(height: 8),
                TextField(controller: capB, decoration: const InputDecoration(labelText: 'Captain 2 Name')),
                const SizedBox(height: 8),
                TextField(controller: ump, decoration: const InputDecoration(labelText: 'Umpire Name')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.lock_rounded, size: 16),
            label: const Text('Lock Score'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(appDataProvider.notifier).lockMatchSignOff(
            matchId: match.id,
            captainA: capA.text.isEmpty ? 'Captain 1' : capA.text,
            captainB: capB.text.isEmpty ? 'Captain 2' : capB.text,
            umpire: ump.text.isEmpty ? 'Umpire' : ump.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Match finished, awards finalized & locked!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final match = data.matchById(widget.matchId);
    if (match == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scorer')),
        body: const Center(child: Text('Match not found.')),
      );
    }

    final inns = data.inningsForMatch(match.id);
    if (inns.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final currentInn = inns.last;
    final snap = data.projectInnings(currentInn, match)!;
    final batTeam = data.teamById(currentInn.battingTeamId);
    final bowlTeam = data.teamById(currentInn.bowlingTeamId);
    if (batTeam == null || bowlTeam == null) {
      return const Scaffold(body: Center(child: Text('Missing team data.')));
    }

    final activeBowlerId = _selectedBowlerOverride ?? snap.currentBowlerId;
    final striker = data.playerById(snap.strikerId);
    final nonStriker = data.playerById(snap.nonStrikerId);
    final bowler = data.playerById(activeBowlerId);
    final strikerLine = snap.batterLine(snap.strikerId);
    final nonStrikerLine = snap.batterLine(snap.nonStrikerId);
    final bowlerLine = snap.bowlerLine(activeBowlerId);

    final oversStr = CricketFormatters.ballsToOvers(
      snap.legalBalls,
      ballsPerOver: match.rulesConfig.ballsPerOver,
    );

    if (snap.activeEvents.isEmpty &&
        !match.isLocked &&
        !_openersPromptedInningsIds.contains(currentInn.id)) {
      _openersPromptedInningsIds.add(currentInn.id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showOpeningPlayersPopup(
            innings: currentInn,
            batTeam: batTeam,
            bowlTeam: bowlTeam,
          );
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(match.title, overflow: TextOverflow.ellipsis),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        actions: [
          const SyncStatusBadge(compact: true),
          IconButton(
            tooltip: 'View Live Scorecard & Share',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => context.push('/match/${match.id}'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final notifier = ref.read(appDataProvider.notifier);
              switch (v) {
                case 'openers':
                  await _showOpeningPlayersPopup(
                    innings: currentInn,
                    batTeam: batTeam,
                    bowlTeam: bowlTeam,
                  );
                case 'swap':
                  await notifier.recordBall(
                    match: match,
                    innings: currentInn,
                    currentSnapshot: snap,
                    isManualStrikeSwap: true,
                  );
                  _triggerCelebration(CelebrationType.strikeSwap, 'Strike Swapped');
                case 'penalty':
                  await notifier.recordBall(
                    match: match,
                    innings: currentInn,
                    currentSnapshot: snap,
                    extraType: ExtraType.penalty,
                    extraRuns: 5,
                  );
                case 'dls':
                  await _openDlsDialog(match);
                case 'declare':
                  await notifier.declareInnings(currentInn, match);
                case 'start2':
                  setState(() => _selectedBowlerOverride = null);
                  await notifier.startSecondInnings(match.id);
                case 'superover':
                  final so = await notifier.launchSuperOver(match);
                  if (context.mounted) context.go('/score/${so.id}');
                case 'lock':
                  await _openSignOffDialog(match);
                case 'overlay':
                  context.push('/overlay/${match.id}');
                case 'rules':
                  context.push('/rules');
              }
            },
            itemBuilder: (ctx) => [
              if (snap.activeEvents.isEmpty && !match.isLocked)
                const PopupMenuItem(
                  value: 'openers',
                  child: Text('Select / Change Openers'),
                ),
              const PopupMenuItem(value: 'swap', child: Text('Change Strike')),
              const PopupMenuItem(value: 'penalty', child: Text('Add +5 Penalty Runs')),
              const PopupMenuItem(value: 'dls', child: Text('Change Target (Rain / DLS)')),
              const PopupMenuItem(value: 'declare', child: Text('End / Declare Innings')),
              if (currentInn.inningsNumber == 1 && snap.isInningsComplete)
                const PopupMenuItem(value: 'start2', child: Text('Start 2nd Innings')),
              if (match.status == MatchStatus.tied)
                const PopupMenuItem(value: 'superover', child: Text('Play Super Over')),
              const PopupMenuItem(
                value: 'rules',
                child: Text('No-Ball, Wide & Free Hit Rules'),
              ),
              const PopupMenuItem(value: 'overlay', child: Text('TV / YouTube Live Ticker')),
              if (!match.isLocked)
                const PopupMenuItem(value: 'lock', child: Text('Finish & Lock Match')),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // 1. Pro Performance Light Daylight Scoreboard Hero
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFEFF6FF),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: snap.isFreeHitActive
                          ? CricColors.blazeOrange
                          : CricColors.border,
                      width: snap.isFreeHitActive ? 2.2 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: CricColors.primaryInk.withValues(alpha: 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${batTeam.name.toUpperCase()} · BATTING',
                                style: const TextStyle(
                                  color: CricColors.royalBlue,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                transitionBuilder: (child, anim) => FadeTransition(
                                  opacity: anim,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.35),
                                      end: Offset.zero,
                                    ).animate(CurvedAnimation(
                                      parent: anim,
                                      curve: Curves.easeOutCubic,
                                    )),
                                    child: child,
                                  ),
                                ),
                                child: Text(
                                  '${snap.totalRuns}/${snap.wickets}',
                                  key: ValueKey('${snap.totalRuns}/${snap.wickets}'),
                                  style: AppTheme.tabular.copyWith(
                                    color: CricColors.primaryInk,
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '($oversStr${match.rulesConfig.oversPerInnings > 0 ? '/${snap.maxBalls ~/ match.rulesConfig.ballsPerOver}' : ''})',
                              style: AppTheme.tabular.copyWith(
                                color: CricColors.secondaryInk,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Run Rate ${CricketFormatters.rate(snap.currentRunRate)}',
                                style: AppTheme.tabular.copyWith(
                                  color: const Color(0xFF15803D),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              if (snap.requiredRunRate != null)
                                Text(
                                  'Need Rate ${CricketFormatters.rate(snap.requiredRunRate!)}',
                                  style: AppTheme.tabular.copyWith(
                                    color: const Color(0xFFEA580C),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                )
                              else
                                Text(
                                  'Est. Score ${snap.projectedScore}',
                                  style: AppTheme.tabular.copyWith(
                                    color: CricColors.secondaryInk,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      if (snap.targetRuns != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            snap.targetAchieved
                                ? 'Target Reached!'
                                : 'Need ${snap.runsNeeded} runs in ${snap.ballsRemaining} balls (Target ${snap.targetRuns})',
                            style: const TextStyle(
                              color: Color(0xFFEA580C),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      if (snap.isFreeHitActive) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: CricColors.saffron,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '⚡ FREE HIT — Only Run Out allowed!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 2. Active Batsmen & Bowler Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _CreasePill(
                                  name: striker?.shortName ?? 'Pick Batsman 1',
                                  runs: strikerLine?.runs ?? 0,
                                  balls: strikerLine?.balls ?? 0,
                                  isStriker: true,
                                  onTap: () {
                                    if (snap.activeEvents.isEmpty && !match.isLocked) {
                                      _showOpeningPlayersPopup(
                                        innings: currentInn,
                                        batTeam: batTeam,
                                        bowlTeam: bowlTeam,
                                      );
                                      return;
                                    }
                                    ref.read(appDataProvider.notifier).recordBall(
                                          match: match,
                                          innings: currentInn,
                                          currentSnapshot: snap,
                                          isManualStrikeSwap: true,
                                        );
                                    _triggerCelebration(
                                      CelebrationType.strikeSwap,
                                      'Strike Changed',
                                    );
                                  },
                                ),
                              ),
                              IconButton(
                                tooltip: 'Change Strike',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.swap_horiz_rounded,
                                    color: CricColors.royalBlue),
                                onPressed: () {
                                  ref.read(appDataProvider.notifier).recordBall(
                                        match: match,
                                        innings: currentInn,
                                        currentSnapshot: snap,
                                        isManualStrikeSwap: true,
                                      );
                                  _triggerCelebration(
                                    CelebrationType.strikeSwap,
                                    'Strike Changed',
                                  );
                                },
                              ),
                              Expanded(
                                child: _CreasePill(
                                  name: nonStriker?.shortName ?? 'Pick Batsman 2',
                                  runs: nonStrikerLine?.runs ?? 0,
                                  balls: nonStrikerLine?.balls ?? 0,
                                  isStriker: false,
                                  onTap: snap.activeEvents.isEmpty && !match.isLocked
                                      ? () => _showOpeningPlayersPopup(
                                            innings: currentInn,
                                            batTeam: batTeam,
                                            bowlTeam: bowlTeam,
                                          )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.sports_baseball_rounded,
                                  size: 18, color: CricColors.saffron),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${bowler?.fullName ?? 'Bowler'}  '
                                  '${bowlerLine?.wickets ?? 0}-${bowlerLine?.runsConceded ?? 0} '
                                  '(${CricketFormatters.ballsToOvers(bowlerLine?.legalBalls ?? 0, ballsPerOver: match.rulesConfig.ballsPerOver)})',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.tabular.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _showNextBowlerPopup(
                                  bowlTeam: bowlTeam,
                                  snap: snap,
                                  ballsPerOver: match.rulesConfig.ballsPerOver,
                                ),
                                icon: const Icon(Icons.swap_calls_rounded, size: 16),
                                label: Text(snap.needsNewBowler ? 'Pick Next!' : 'Change'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Recent Balls Strip (tap any ball to edit!)
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    itemCount: snap.activeEvents.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final ev = snap.activeEvents[snap.activeEvents.length - 1 - idx];
                      return GestureDetector(
                        onTap: match.isLocked ? null : () => _openEditBallSheet(ev),
                        child: BallChip(event: ev),
                      );
                    },
                  ),
                ),

                // Innings Complete / Match Finished Banner
                if (snap.isInningsComplete || match.isLocked)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Card(
                      color: CricColors.pitchGreen.withValues(alpha: 0.14),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events_rounded, color: CricColors.pitchGreen),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                match.isLocked
                                    ? 'Match Finished & Locked'
                                    : match.status == MatchStatus.tied
                                        ? 'Match Tied! Play Super Over?'
                                        : currentInn.inningsNumber == 1
                                            ? '1st Innings Done — Target ${snap.totalRuns + 1}'
                                            : match.resultSummary.isNotEmpty
                                                ? match.resultSummary
                                                : 'Match Finished!',
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                            if (!match.isLocked &&
                                currentInn.inningsNumber == 1 &&
                                snap.isInningsComplete)
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: CricColors.pitchGreen),
                                onPressed: () {
                                  setState(() => _selectedBowlerOverride = null);
                                  ref
                                      .read(appDataProvider.notifier)
                                      .startSecondInnings(match.id);
                                },
                                child: const Text('Start 2nd Innings'),
                              )
                            else if (!match.isLocked && match.status == MatchStatus.tied)
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: CricColors.saffron),
                                onPressed: () async {
                                  final so = await ref
                                      .read(appDataProvider.notifier)
                                      .launchSuperOver(match);
                                  if (context.mounted) context.go('/score/${so.id}');
                                },
                                child: const Text('Super Over'),
                              )
                            else if (!match.isLocked) ...[
                              OutlinedButton(
                                onPressed: () => _showMatchCompletedAwardsDialog(match),
                                child: const Text('Awards'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: () => _openSignOffDialog(match),
                                child: const Text('Finish'),
                              ),
                            ] else
                              FilledButton.icon(
                                onPressed: () => _showMatchCompletedAwardsDialog(match),
                                icon: const Icon(Icons.emoji_events_rounded, size: 16),
                                label: const Text('Awards'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                const Spacer(),

                // Optional Shot Direction toggle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.radar_rounded, size: 16, color: CricColors.pitchGreen),
                      const SizedBox(width: 6),
                      const Text('Ask where ball went (Shot Map)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Switch.adaptive(
                        value: _askWagonWheel,
                        onChanged: (v) => setState(() => _askWagonWheel = v),
                      ),
                    ],
                  ),
                ),

                // 4. Big Vibrant Thumb-First Keypad!
                if (!match.isLocked && !snap.isInningsComplete)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (final r in [0, 1, 2, 3])
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: _PadButton(
                                    label: '$r',
                                    subLabel: r == 0
                                        ? 'DOT'
                                        : (r == 1 || r == 3)
                                            ? '⇄ SWAP'
                                            : null,
                                    height: 60,
                                    bgColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    fgColor: Theme.of(context).colorScheme.onSurface,
                                    onTap: () => _submitDelivery(
                                      match: match,
                                      innings: currentInn,
                                      snap: snap,
                                      batTeam: batTeam,
                                      bowlTeam: bowlTeam,
                                      runsOffBat: r,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: '4',
                                  subLabel: 'FOUR',
                                  height: 64,
                                  bgColor: Theme.of(context).colorScheme.secondary,
                                  fgColor: Theme.of(context).colorScheme.onSecondary,
                                  onTap: () => _submitDelivery(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    runsOffBat: 4,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: '6',
                                  subLabel: 'BOOM! SIX',
                                  height: 64,
                                  bgColor: Theme.of(context).colorScheme.primary,
                                  fgColor: Theme.of(context).colorScheme.onPrimary,
                                  onTap: () => _submitDelivery(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    runsOffBat: 6,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'WD',
                                  subLabel: 'WIDE',
                                  height: 64,
                                  bgColor: CricColors.extraCyan.withValues(alpha: 0.16),
                                  fgColor: CricColors.extraCyan,
                                  onTap: () => _openExtrasDialog(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    extraType: ExtraType.wide,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'NB',
                                  subLabel: 'FREE HIT',
                                  height: 64,
                                  bgColor: CricColors.freeHitViolet.withValues(alpha: 0.16),
                                  fgColor: CricColors.freeHitViolet,
                                  onTap: () => _openExtrasDialog(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    extraType: ExtraType.noBall,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'BYE',
                                  height: 54,
                                  bgColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  fgColor: Theme.of(context).colorScheme.onSurface,
                                  onTap: () => _openExtrasDialog(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    extraType: ExtraType.bye,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'LB',
                                  height: 54,
                                  bgColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  fgColor: Theme.of(context).colorScheme.onSurface,
                                  onTap: () => _openExtrasDialog(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                    extraType: ExtraType.legBye,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'OUT',
                                  subLabel: 'WICKET',
                                  height: 54,
                                  bgColor: CricColors.wicketRed,
                                  fgColor: Colors.white,
                                  onTap: () => _openWicketSheet(
                                    match: match,
                                    innings: currentInn,
                                    snap: snap,
                                    batTeam: batTeam,
                                    bowlTeam: bowlTeam,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: _PadButton(
                                  label: 'UNDO',
                                  height: 54,
                                  bgColor: const Color(0xFF334155),
                                  fgColor: Colors.white,
                                  onTap: () {
                                    HapticFeedback.mediumImpact();
                                    ref.read(appDataProvider.notifier).undoLastBall(currentInn.id);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Live Bat/Ball, FOUR, BOOM SIX Rocket & WICKET Stumps Animation Layer!
          if (_celebrationType != null)
            Positioned.fill(
              child: CricketCelebrationOverlay(
                key: ValueKey(_celebrationKey),
                type: _celebrationType!,
                subtitle: _celebrationSubtitle,
                onDone: () {
                  if (mounted) {
                    setState(() => _celebrationType = null);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _OverStatBox extends StatelessWidget {
  const _OverStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: AppTheme.tabular.copyWith(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreasePill extends StatelessWidget {
  const _CreasePill({
    required this.name,
    required this.runs,
    required this.balls,
    required this.isStriker,
    this.onTap,
  });

  final String name;
  final int runs;
  final int balls;
  final bool isStriker;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isStriker
              ? CricColors.pitchGreen.withValues(alpha: 0.14)
              : Colors.transparent,
          border: Border.all(
            color: isStriker
                ? CricColors.pitchGreen
                : Theme.of(context).colorScheme.outline,
            width: isStriker ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                isStriker ? '$name*' : name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: isStriker ? FontWeight.w900 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              '$runs($balls)',
              style: AppTheme.tabular.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: isStriker ? CricColors.pitchGreenDark : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    required this.label,
    this.subLabel,
    required this.height,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final String label;
  final String? subLabel;
  final double height;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      elevation: 1,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: label.length > 3 ? 13 : 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (subLabel != null)
                Text(
                  subLabel!,
                  style: TextStyle(
                    color: fgColor.withValues(alpha: 0.88),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
