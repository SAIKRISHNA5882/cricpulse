import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/cricket_formatters.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/scorecard_models.dart';
import '../../domain/models/team_player.dart';
import '../providers/app_providers.dart';
import '../widgets/ball_chip.dart';
import '../widgets/cricket_charts.dart';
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
                const Text('Tap Shot Direction (Optional)',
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
                        child: const Text('Save Shot'),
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

    final confirmed = await showModalBottomSheet<bool>(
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
                  switch (extraType) {
                    ExtraType.wide => 'Wide Delivery',
                    ExtraType.noBall => 'No-Ball Delivery',
                    ExtraType.bye => 'Byes',
                    ExtraType.legBye => 'Leg Byes',
                    _ => 'Extras',
                  },
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Text(extraType == ExtraType.wide
                    ? 'Total wide runs (1 penalty + runs run):'
                    : extraType == ExtraType.noBall
                        ? 'Runs scored off the bat (+1 NB penalty auto-added):'
                        : 'Select runs scored:'),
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
                if (extraType == ExtraType.noBall) ...[
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Foot-fault No-Ball (triggers Free Hit rule)'),
                    value: footNb,
                    onChanged: (v) => setM(() => footNb = v),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Record Delivery'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      await _submitDelivery(
        match: match,
        innings: innings,
        snap: snap,
        batTeam: batTeam,
        bowlTeam: bowlTeam,
        runsOffBat: extraType == ExtraType.noBall ? batRuns : 0,
        extraType: extraType,
        extraRuns: extraType == ExtraType.noBall ? match.rulesConfig.noBallRuns : extraRuns,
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

    final availableNewBatters = batTeam.players
        .where((p) =>
            !snap.dismissedIds.contains(p.id) &&
            p.id != snap.strikerId &&
            p.id != snap.nonStrikerId)
        .toList();
    String? newBatterId =
        availableNewBatters.isNotEmpty ? availableNewBatters.first.id : null;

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
                      Text(
                        snap.isFreeHitActive
                            ? 'Wicket Details (FREE HIT ACTIVE)'
                            : 'Wicket Details',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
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
                      decoration: const InputDecoration(labelText: 'Dismissed Batter'),
                      items: [
                        if (snap.strikerId != null)
                          DropdownMenuItem(
                            value: snap.strikerId,
                            child: Text(
                              '${batTeam.players.firstWhere((p) => p.id == snap.strikerId, orElse: () => batTeam.players.first).fullName} (Striker)',
                            ),
                          ),
                        if (snap.nonStrikerId != null)
                          DropdownMenuItem(
                            value: snap.nonStrikerId,
                            child: Text(
                              '${batTeam.players.firstWhere((p) => p.id == snap.nonStrikerId, orElse: () => batTeam.players.first).fullName} (Non-Striker)',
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
                        const Text('Runs completed: ',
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
                      decoration: const InputDecoration(labelText: 'Fielder / Keeper'),
                      items: bowlTeam.players
                          .map((p) =>
                              DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                          .toList(),
                      onChanged: (v) => setM(() => fielderId = v),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (availableNewBatters.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: newBatterId,
                      decoration: const InputDecoration(labelText: 'Incoming Batter'),
                      items: availableNewBatters
                          .map((p) =>
                              DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                          .toList(),
                      onChanged: (v) => setM(() => newBatterId = v),
                    ),
                    const SizedBox(height: 14),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: CricColors.wicketRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Confirm Wicket'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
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
                  'Edit Delivery ${event.overNumber}.${event.ballInOver} (Immutable Replay)',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
                    child: const Text('Apply Correction & Replay'),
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
      text: '${(match.revisedOversBalls ?? match.rulesConfig.maxBallsPerInnings) ~/ match.rulesConfig.ballsPerOver}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('DLS / VJD Revised Target'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Revised Target Runs'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: oversCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Revised Total Overs'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apply')),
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

  Future<void> _openSignOffDialog(CricketMatch match) async {
    final capA = TextEditingController();
    final capB = TextEditingController();
    final ump = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Digital Sign-Off & Lock Match'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Once locked, no further ball events or edits can be recorded on this match.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(controller: capA, decoration: const InputDecoration(labelText: 'Captain A Name')),
            const SizedBox(height: 8),
            TextField(controller: capB, decoration: const InputDecoration(labelText: 'Captain B Name')),
            const SizedBox(height: 8),
            TextField(controller: ump, decoration: const InputDecoration(labelText: 'Umpire Name')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.lock_rounded, size: 16),
            label: const Text('Lock Match'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(appDataProvider.notifier).lockMatchSignOff(
            matchId: match.id,
            captainA: capA.text.isEmpty ? 'Captain A' : capA.text,
            captainB: capB.text.isEmpty ? 'Captain B' : capB.text,
            umpire: ump.text.isEmpty ? 'Umpire' : ump.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Match signed off and permanently locked.')),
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
        appBar: AppBar(title: const Text('Scorer Console')),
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
            tooltip: 'Public Scorecard',
            icon: const Icon(Icons.scoreboard_outlined),
            onPressed: () => context.push('/match/${match.id}'),
          ),
          IconButton(
            tooltip: 'OBS Broadcast Overlay',
            icon: const Icon(Icons.cast_connected_rounded),
            onPressed: () => context.push('/overlay/${match.id}'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final notifier = ref.read(appDataProvider.notifier);
              switch (v) {
                case 'swap':
                  await notifier.recordBall(
                    match: match,
                    innings: currentInn,
                    currentSnapshot: snap,
                    isManualStrikeSwap: true,
                  );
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
                  await notifier.startSecondInnings(match.id);
                case 'superover':
                  final so = await notifier.launchSuperOver(match);
                  if (context.mounted) context.go('/score/${so.id}');
                case 'lock':
                  await _openSignOffDialog(match);
                case 'offline':
                  notifier.toggleOfflineSimulation();
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'swap', child: Text('Swap Strike')),
              const PopupMenuItem(value: 'penalty', child: Text('Add +5 Penalty Runs')),
              const PopupMenuItem(value: 'dls', child: Text('DLS / VJD Revised Target')),
              const PopupMenuItem(value: 'declare', child: Text('Declare Innings')),
              if (currentInn.inningsNumber == 1 && snap.isInningsComplete)
                const PopupMenuItem(value: 'start2', child: Text('Start 2nd Innings')),
              if (match.status == MatchStatus.tied)
                const PopupMenuItem(value: 'superover', child: Text('Launch Super Over')),
              const PopupMenuItem(value: 'offline', child: Text('Toggle Offline Mode')),
              if (!match.isLocked)
                const PopupMenuItem(value: 'lock', child: Text('Digital Sign-Off & Lock')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Score Hero Strip
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0E2940), Color(0xFF0A3A2B)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: snap.isFreeHitActive
                      ? CricColors.freeHitViolet
                      : CricColors.pitchGreen.withValues(alpha: 0.4),
                  width: snap.isFreeHitActive ? 2.2 : 1,
                ),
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
                            '${batTeam.shortName} · INN ${currentInn.inningsNumber}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${snap.totalRuns}/${snap.wickets}',
                            style: AppTheme.tabular.copyWith(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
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
                            color: Colors.white70,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'CRR ${CricketFormatters.rate(snap.currentRunRate)}',
                            style: AppTheme.tabular.copyWith(
                              color: CricColors.pitchGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          if (snap.requiredRunRate != null)
                            Text(
                              'RRR ${CricketFormatters.rate(snap.requiredRunRate!)}',
                              style: AppTheme.tabular.copyWith(
                                color: CricColors.amberBoundary,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            )
                          else
                            Text(
                              'Proj ${snap.projectedScore}',
                              style: AppTheme.tabular.copyWith(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          if (snap.activePowerplay != null)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: CricColors.electricSky.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                snap.activePowerplay!.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (snap.targetRuns != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          snap.targetAchieved
                              ? 'Target achieved!'
                              : 'Need ${snap.runsNeeded} off ${snap.ballsRemaining} balls (Target ${snap.targetRuns})',
                          style: const TextStyle(
                            color: CricColors.amberBoundary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (snap.isFreeHitActive) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: CricColors.freeHitViolet,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '⚡ FREE HIT — Only Run Out / Hit Twice / Obstructing allowed',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 2. Active Crease & Bowler Panel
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
                              name: striker?.shortName ?? 'Select Striker',
                              runs: strikerLine?.runs ?? 0,
                              balls: strikerLine?.balls ?? 0,
                              isStriker: true,
                              onTap: () => ref.read(appDataProvider.notifier).recordBall(
                                    match: match,
                                    innings: currentInn,
                                    currentSnapshot: snap,
                                    isManualStrikeSwap: true,
                                  ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Swap Strike',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.swap_horiz_rounded),
                            onPressed: () => ref.read(appDataProvider.notifier).recordBall(
                                  match: match,
                                  innings: currentInn,
                                  currentSnapshot: snap,
                                  isManualStrikeSwap: true,
                                ),
                          ),
                          Expanded(
                            child: _CreasePill(
                              name: nonStriker?.shortName ?? 'Non-Striker',
                              runs: nonStrikerLine?.runs ?? 0,
                              balls: nonStrikerLine?.balls ?? 0,
                              isStriker: false,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.sports_baseball_rounded,
                              size: 16, color: CricColors.electricSky),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${bowler?.fullName ?? 'Bowler'}  '
                              '${bowlerLine?.wickets ?? 0}-${bowlerLine?.runsConceded ?? 0} '
                              '(${CricketFormatters.ballsToOvers(bowlerLine?.legalBalls ?? 0, ballsPerOver: match.rulesConfig.ballsPerOver)})',
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.tabular.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final picked = await showModalBottomSheet<String>(
                                context: context,
                                builder: (ctx) => SafeArea(
                                  child: ListView(
                                    shrinkWrap: true,
                                    children: bowlTeam.players
                                        .map((p) => ListTile(
                                              title: Text(p.fullName),
                                              subtitle: Text(p.bowlingStyle),
                                              trailing: p.id == snap.previousOverBowlerId
                                                  ? const Chip(label: Text('Last Over'))
                                                  : null,
                                              onTap: () => Navigator.pop(ctx, p.id),
                                            ))
                                        .toList(),
                                  ),
                                ),
                              );
                              if (picked != null) {
                                setState(() => _selectedBowlerOverride = picked);
                              }
                            },
                            child: Text(snap.needsNewBowler ? 'Select Next!' : 'Change'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3. Recent Balls Strip (tap any chip to edit!)
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                itemCount: snap.activeEvents.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, idx) {
                  // Show newest balls first or chronological scrolling right
                  final ev = snap.activeEvents[snap.activeEvents.length - 1 - idx];
                  return GestureDetector(
                    onTap: match.isLocked ? null : () => _openEditBallSheet(ev),
                    child: BallChip(event: ev),
                  );
                },
              ),
            ),

            // Status banners for innings break / match completed / locked
            if (snap.isInningsComplete || match.isLocked)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Card(
                  color: CricColors.pitchGreen.withValues(alpha: 0.14),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.flag_rounded, color: CricColors.pitchGreen),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            match.isLocked
                                ? 'Match Locked · Signed by ${match.umpireSignature ?? 'Officials'}'
                                : match.status == MatchStatus.tied
                                    ? 'Match Tied! Launch Super Over?'
                                    : currentInn.inningsNumber == 1
                                        ? '1st Innings Complete — Target ${snap.totalRuns + 1}'
                                        : match.resultSummary.isNotEmpty
                                            ? match.resultSummary
                                            : 'Match Complete!',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (!match.isLocked &&
                            currentInn.inningsNumber == 1 &&
                            snap.isInningsComplete)
                          FilledButton(
                            onPressed: () =>
                                ref.read(appDataProvider.notifier).startSecondInnings(match.id),
                            child: const Text('Start 2nd Inn'),
                          )
                        else if (!match.isLocked && match.status == MatchStatus.tied)
                          FilledButton(
                            onPressed: () async {
                              final so = await ref
                                  .read(appDataProvider.notifier)
                                  .launchSuperOver(match);
                              if (context.mounted) context.go('/score/${so.id}');
                            },
                            child: const Text('Super Over'),
                          )
                        else if (!match.isLocked)
                          FilledButton(
                            onPressed: () => _openSignOffDialog(match),
                            child: const Text('Sign Off'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

            const Spacer(),

            // 4. Wagon-Wheel Speed Toggle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  const Icon(Icons.radar_rounded, size: 16, color: CricColors.pitchGreen),
                  const SizedBox(width: 6),
                  const Text('Prompt Wagon Wheel on runs', style: TextStyle(fontSize: 12)),
                  const Spacer(),
                  Switch.adaptive(
                    value: _askWagonWheel,
                    onChanged: (v) => setState(() => _askWagonWheel = v),
                  ),
                ],
              ),
            ),

            // 5. Thumb-First Action Grid (0, 1, 2, 3, 4, 6, WD, NB, BYE, LB, WICKET, UNDO)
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
                                height: 58,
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
                              height: 62,
                              bgColor: CricColors.electricSky,
                              fgColor: Colors.white,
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
                              subLabel: 'SIX',
                              height: 62,
                              bgColor: CricColors.amberBoundary,
                              fgColor: Colors.black,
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
                              height: 62,
                              bgColor: CricColors.extraCyan.withValues(alpha: 0.2),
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
                              height: 62,
                              bgColor: CricColors.freeHitViolet.withValues(alpha: 0.22),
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
                              label: 'WICKET',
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
                              bgColor: CricColors.darkBorder,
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
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isStriker
              ? CricColors.pitchGreen.withValues(alpha: 0.14)
              : Colors.transparent,
          border: Border.all(
            color: isStriker
                ? CricColors.pitchGreen.withValues(alpha: 0.5)
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                isStriker ? '$name*' : name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: isStriker ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              '$runs($balls)',
              style: AppTheme.tabular.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: isStriker ? CricColors.pitchGreen : null,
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
                  fontSize: label.length > 3 ? 13 : 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (subLabel != null)
                Text(
                  subLabel!,
                  style: TextStyle(
                    color: fgColor.withValues(alpha: 0.8),
                    fontSize: 9,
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
