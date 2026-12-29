import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/match_rules_config.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';

class QuickMatchScreen extends ConsumerStatefulWidget {
  const QuickMatchScreen({super.key});

  @override
  ConsumerState<QuickMatchScreen> createState() => _QuickMatchScreenState();
}

class _QuickMatchScreenState extends ConsumerState<QuickMatchScreen> {
  MatchPresetType _preset = MatchPresetType.t20;
  MatchRulesConfig _rules = MatchRulesConfig.t20();
  String? _teamAId;
  String? _teamBId;
  bool _tossWinnerIsA = true;
  TossDecision _tossDecision = TossDecision.bat;
  final _venueCtrl = TextEditingController(text: 'Central Turf Arena');

  @override
  void dispose() {
    _venueCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(MatchPresetType preset) {
    setState(() {
      _preset = preset;
      _rules = MatchRulesConfig.fromPreset(preset);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final teams = data.teams;
    final teamA = teams.isNotEmpty
        ? teams.firstWhere((t) => t.id == _teamAId, orElse: () => teams.first)
        : null;
    final teamB = teams.length > 1
        ? teams.firstWhere((t) => t.id == _teamBId,
            orElse: () => teams.firstWhere((t) => t.id != teamA?.id))
        : null;

    return AppShell(
      title: 'Quick Match Setup',
      showBack: true,
      maxWidth: 780,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. Choose Format Preset',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in [
                        (MatchPresetType.boxTurf, 'Box / Turf'),
                        (MatchPresetType.tapeBall, 'Tape-Ball'),
                        (MatchPresetType.t20, 'T20'),
                        (MatchPresetType.odi, 'ODI 50 Ov'),
                        (MatchPresetType.multiDayTest, 'Multi-Day / Test'),
                        (MatchPresetType.custom, 'Custom'),
                      ])
                        ChoiceChip(
                          label: Text(p.$2),
                          selected: _preset == p.$1,
                          onSelected: (_) => _applyPreset(p.$1),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '2. Teams, Venue & Toss',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: teamA?.id,
                          decoration: const InputDecoration(labelText: 'Team A'),
                          items: teams
                              .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                              .toList(),
                          onChanged: (v) => setState(() => _teamAId = v),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: teamB?.id,
                          decoration: const InputDecoration(labelText: 'Team B'),
                          items: teams
                              .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                              .toList(),
                          onChanged: (v) => setState(() => _teamBId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _venueCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ground / Turf Venue',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Toss:', style: TextStyle(fontWeight: FontWeight.w700)),
                      ChoiceChip(
                        label: Text(teamA?.shortName ?? 'Team A'),
                        selected: _tossWinnerIsA,
                        onSelected: (_) => setState(() => _tossWinnerIsA = true),
                      ),
                      ChoiceChip(
                        label: Text(teamB?.shortName ?? 'Team B'),
                        selected: !_tossWinnerIsA,
                        onSelected: (_) => setState(() => _tossWinnerIsA = false),
                      ),
                      const SizedBox(width: 8),
                      const Text('Elected:', style: TextStyle(fontWeight: FontWeight.w700)),
                      ChoiceChip(
                        label: const Text('Bat First'),
                        selected: _tossDecision == TossDecision.bat,
                        onSelected: (_) => setState(() => _tossDecision = TossDecision.bat),
                      ),
                      ChoiceChip(
                        label: const Text('Bowl First'),
                        selected: _tossDecision == TossDecision.bowl,
                        onSelected: (_) => setState(() => _tossDecision = TossDecision.bowl),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '3. MatchRulesConfig Overrides',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  _RuleSlider(
                    label: 'Overs per Innings',
                    value: _rules.oversPerInnings,
                    min: 1,
                    max: 90,
                    onChanged: (v) => setState(() => _rules = _rules.copyWith(oversPerInnings: v)),
                  ),
                  _RuleSlider(
                    label: 'Players per Team',
                    value: _rules.playersPerTeam,
                    min: 6,
                    max: 11,
                    onChanged: (v) => setState(() => _rules = _rules.copyWith(playersPerTeam: v)),
                  ),
                  _RuleSlider(
                    label: 'Max Overs per Bowler (0 = Unlimited)',
                    value: _rules.maxOversPerBowler,
                    min: 0,
                    max: 15,
                    onChanged: (v) => setState(() => _rules = _rules.copyWith(maxOversPerBowler: v)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Last-Man Batting'),
                        selected: _rules.allowLastManBatting,
                        onSelected: (v) =>
                            setState(() => _rules = _rules.copyWith(allowLastManBatting: v)),
                      ),
                      FilterChip(
                        label: const Text('1-Pitch Catch'),
                        selected: _rules.allowOnePitchCatch,
                        onSelected: (v) =>
                            setState(() => _rules = _rules.copyWith(allowOnePitchCatch: v)),
                      ),
                      FilterChip(
                        label: const Text('Wall Runs (+2)'),
                        selected: _rules.allowWallRuns,
                        onSelected: (v) =>
                            setState(() => _rules = _rules.copyWith(allowWallRuns: v)),
                      ),
                      FilterChip(
                        label: const Text('Declarations'),
                        selected: _rules.allowDeclarations,
                        onSelected: (v) =>
                            setState(() => _rules = _rules.copyWith(allowDeclarations: v)),
                      ),
                      FilterChip(
                        label: Text(
                          'Free Hit: ${_rules.freeHitRule == FreeHitRule.allNoBalls ? "All NB" : _rules.freeHitRule == FreeHitRule.footNoBallsOnly ? "Foot NB" : "Off"}',
                        ),
                        selected: _rules.freeHitRule != FreeHitRule.none,
                        onSelected: (_) {
                          final next = switch (_rules.freeHitRule) {
                            FreeHitRule.allNoBalls => FreeHitRule.footNoBallsOnly,
                            FreeHitRule.footNoBallsOnly => FreeHitRule.none,
                            FreeHitRule.none => FreeHitRule.allNoBalls,
                          };
                          setState(() => _rules = _rules.copyWith(freeHitRule: next));
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: (teamA == null || teamB == null || teamA.id == teamB.id)
                  ? null
                  : () async {
                      final match = await ref.read(appDataProvider.notifier).createQuickMatch(
                            teamA: teamA,
                            teamB: teamB,
                            rules: _rules,
                            venue: _venueCtrl.text,
                            tossWinnerId: _tossWinnerIsA ? teamA.id : teamB.id,
                            tossDecision: _tossDecision,
                          );
                      if (context.mounted) context.go('/score/${match.id}');
                    },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Launch Live Scorer Console',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RuleSlider extends StatelessWidget {
  const _RuleSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        SizedBox(
          width: 170,
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.end,
            style: AppTheme.tabular.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
