import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/match_rules_config.dart';
import '../../domain/models/team_player.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';

const _uuid = Uuid();

class QuickMatchScreen extends ConsumerStatefulWidget {
  const QuickMatchScreen({super.key});

  @override
  ConsumerState<QuickMatchScreen> createState() => _QuickMatchScreenState();
}

class _QuickMatchScreenState extends ConsumerState<QuickMatchScreen> {
  final _teamANameCtrl = TextEditingController();
  final _teamAPlayersCtrl = TextEditingController();
  final _teamBNameCtrl = TextEditingController();
  final _teamBPlayersCtrl = TextEditingController();
  final _venueCtrl = TextEditingController(text: 'Local Cricket Ground');

  int _overs = 10;
  String _style = 'tennis'; // box | tennis | normal
  bool _tossWinnerIsA = true;
  TossDecision _tossDecision = TossDecision.bat;
  bool _useCustomTeams = true;
  String? _existingTeamAId;
  String? _existingTeamBId;

  @override
  void dispose() {
    _teamANameCtrl.dispose();
    _teamAPlayersCtrl.dispose();
    _teamBNameCtrl.dispose();
    _teamBPlayersCtrl.dispose();
    _venueCtrl.dispose();
    super.dispose();
  }

  Team _buildCustomTeam(String rawName, String rawPlayers, String colorHex) {
    final name = rawName.trim();
    final id = _uuid.v4();
    final parts = rawPlayers
        .split(RegExp(r'[,\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final names = parts.length >= 2
        ? parts
        : [
            ...parts,
            for (var i = parts.length + 1; i <= 7; i++) '$name Player $i',
          ];

    final short = name.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final shortName = short.isEmpty
        ? 'TM'
        : short.substring(0, short.length >= 3 ? 3 : short.length);

    return Team(
      id: id,
      name: name,
      shortName: shortName,
      city: _venueCtrl.text.trim(),
      primaryColor: colorHex,
      players: List.generate(
        names.length,
        (i) => Player(
          id: _uuid.v4(),
          teamId: id,
          fullName: names[i],
          jerseyNumber: i + 1,
          isCaptain: i == 0,
          role: i == 0
              ? PlayerRole.batter
              : i >= names.length - 2
                  ? PlayerRole.bowler
                  : PlayerRole.allRounder,
          avatarColor: colorHex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(appDataProvider).teams;

    final existingA = teams.isNotEmpty
        ? teams.firstWhere((t) => t.id == _existingTeamAId, orElse: () => teams.first)
        : null;
    final existingB = teams.length > 1
        ? teams.firstWhere((t) => t.id == _existingTeamBId,
            orElse: () => teams.firstWhere((t) => t.id != existingA?.id))
        : null;

    return AppShell(
      title: 'Quick Match',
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
                  const Text('1. Choose Teams',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Type New Team Names'),
                        selected: _useCustomTeams,
                        onSelected: (_) => setState(() => _useCustomTeams = true),
                      ),
                      ChoiceChip(
                        label: const Text('Pick Saved Teams'),
                        selected: !_useCustomTeams,
                        onSelected: (_) => setState(() => _useCustomTeams = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_useCustomTeams) ...[
                    TextField(
                      controller: _teamANameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Team 1 Name (e.g. Tigers XI)',
                        prefixIcon: Icon(Icons.groups_rounded, color: CricColors.royalBlue),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _teamAPlayersCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Team 1 Players (comma separated, optional)',
                        hintText: 'Ravi, Suresh, Kiran, Vijay, Raju, Manoj',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _teamBNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Team 2 Name (e.g. Super Kings)',
                        prefixIcon: Icon(Icons.groups_rounded, color: CricColors.pitchGreen),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _teamBPlayersCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Team 2 Players (comma separated, optional)',
                        hintText: 'Sai, Mahesh, Ganesh, Anil, Prakash, Prasad',
                      ),
                    ),
                  ] else ...[
                    DropdownButtonFormField<String>(
                      initialValue: existingA?.id,
                      decoration: const InputDecoration(labelText: 'Team 1'),
                      items: teams
                          .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _existingTeamAId = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: existingB?.id,
                      decoration: const InputDecoration(labelText: 'Team 2'),
                      items: teams
                          .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                          .toList(),
                      onChanged: (v) => setState(() => _existingTeamBId = v),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _venueCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ground / Place',
                      prefixIcon: Icon(Icons.location_on_rounded, color: CricColors.saffron),
                    ),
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
                  const Text('2. Overs & Match Style',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [4, 6, 8, 10, 12, 15, 20, 50]
                        .map((ov) => ChoiceChip(
                              label: Text('$ov Overs'),
                              selected: _overs == ov,
                              onSelected: (_) => setState(() => _overs = ov),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Gully / Box Cricket'),
                        selected: _style == 'box',
                        onSelected: (_) => setState(() => _style = 'box'),
                      ),
                      ChoiceChip(
                        label: const Text('Tennis Ball'),
                        selected: _style == 'tennis',
                        onSelected: (_) => setState(() => _style = 'tennis'),
                      ),
                      ChoiceChip(
                        label: const Text('Regular Cricket'),
                        selected: _style == 'normal',
                        onSelected: (_) => setState(() => _style = 'normal'),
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
                  const Text('3. Toss',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(_useCustomTeams
                            ? (_teamANameCtrl.text.trim().isEmpty
                                ? 'Team 1'
                                : _teamANameCtrl.text.trim())
                            : (existingA?.name ?? 'Team 1')),
                        selected: _tossWinnerIsA,
                        onSelected: (_) => setState(() => _tossWinnerIsA = true),
                      ),
                      ChoiceChip(
                        label: Text(_useCustomTeams
                            ? (_teamBNameCtrl.text.trim().isEmpty
                                ? 'Team 2'
                                : _teamBNameCtrl.text.trim())
                            : (existingB?.name ?? 'Team 2')),
                        selected: !_tossWinnerIsA,
                        onSelected: (_) => setState(() => _tossWinnerIsA = false),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Batting First'),
                        selected: _tossDecision == TossDecision.bat,
                        onSelected: (_) => setState(() => _tossDecision = TossDecision.bat),
                      ),
                      ChoiceChip(
                        label: const Text('Bowling First'),
                        selected: _tossDecision == TossDecision.bowl,
                        onSelected: (_) => setState(() => _tossDecision = TossDecision.bowl),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Next step: pick the 2 opening batsmen and opening bowler before ball 1.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: CricColors.pitchGreen),
              onPressed: () async {
                Team? tA;
                Team? tB;
                if (_useCustomTeams) {
                  if (_teamANameCtrl.text.trim().isEmpty ||
                      _teamBNameCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter both Team 1 and Team 2 names.')),
                    );
                    return;
                  }
                  tA = _buildCustomTeam(
                    _teamANameCtrl.text,
                    _teamAPlayersCtrl.text,
                    '#1D4ED8',
                  );
                  tB = _buildCustomTeam(
                    _teamBNameCtrl.text,
                    _teamBPlayersCtrl.text,
                    '#16A34A',
                  );
                } else {
                  tA = existingA;
                  tB = existingB;
                }
                if (tA == null || tB == null || tA.id == tB.id) return;

                final rules = switch (_style) {
                  'box' => MatchRulesConfig.boxTurf(overs: _overs, players: 8),
                  'tennis' => MatchRulesConfig.tapeBall(overs: _overs),
                  _ => MatchRulesConfig.t20().copyWith(
                      oversPerInnings: _overs,
                      presetLabel: '$_overs Overs',
                    ),
                };

                final match = await ref.read(appDataProvider.notifier).createQuickMatch(
                      teamA: tA,
                      teamB: tB,
                      rules: rules,
                      venue: _venueCtrl.text,
                      tossWinnerId: _tossWinnerIsA ? tA.id : tB.id,
                      tossDecision: _tossDecision,
                    );
                if (context.mounted) context.go('/score/${match.id}');
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Start Scoring Match!',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
