import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/match_rules_config.dart';
import '../../domain/models/tournament_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';

class TournamentWizardScreen extends ConsumerStatefulWidget {
  const TournamentWizardScreen({super.key});

  @override
  ConsumerState<TournamentWizardScreen> createState() =>
      _TournamentWizardScreenState();
}

class _TournamentWizardScreenState
    extends ConsumerState<TournamentWizardScreen> {
  final _nameCtrl = TextEditingController(text: 'Champions Night Cup 2026');
  final _venueCtrl = TextEditingController(text: 'City Sports Complex');
  TournamentFormat _format = TournamentFormat.groupKnockout;
  MatchPresetType _preset = MatchPresetType.t20;
  bool _doubleRound = false;
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _venueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(appDataProvider).teams;
    if (_selectedIds.isEmpty && teams.length >= 4) {
      _selectedIds.addAll(teams.take(4).map((t) => t.id));
    }

    return AppShell(
      title: 'Tournament Wizard',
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
                  const Text('Tournament Details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Tournament Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _venueCtrl,
                    decoration: const InputDecoration(labelText: 'Primary Venue'),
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
                  const Text('Multi-Stage Format',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: TournamentFormat.values
                        .map((f) => ChoiceChip(
                              label: Text(f.label),
                              selected: _format == f,
                              onSelected: (_) => setState(() => _format = f),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('Match Rules Preset',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MatchPresetType.boxTurf,
                      MatchPresetType.tapeBall,
                      MatchPresetType.t20,
                      MatchPresetType.odi,
                      MatchPresetType.multiDayTest,
                    ]
                        .map((p) => ChoiceChip(
                              label: Text(MatchRulesConfig.fromPreset(p).presetLabel),
                              selected: _preset == p,
                              onSelected: (_) => setState(() => _preset = p),
                            ))
                        .toList(),
                  ),
                  if (_format == TournamentFormat.league) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Double Round-Robin (Home & Away)'),
                      value: _doubleRound,
                      onChanged: (v) => setState(() => _doubleRound = v),
                    ),
                  ],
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
                  Text('Select Teams (${_selectedIds.length} selected)',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: teams.map((t) {
                      final selected = _selectedIds.contains(t.id);
                      return FilterChip(
                        label: Text('${t.shortName} · ${t.name}'),
                        selected: selected,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedIds.add(t.id);
                          } else {
                            _selectedIds.remove(t.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _selectedIds.length < 2
                  ? null
                  : () async {
                      final selectedTeams =
                          teams.where((t) => _selectedIds.contains(t.id)).toList();
                      final t = await ref
                          .read(appDataProvider.notifier)
                          .createTournamentWithFixtures(
                            name: _nameCtrl.text,
                            venue: _venueCtrl.text,
                            format: _format,
                            rules: MatchRulesConfig.fromPreset(_preset),
                            selectedTeams: selectedTeams,
                            doubleRoundRobin: _doubleRound,
                          );
                      if (context.mounted) context.go('/tournament/${t.id}');
                    },
              icon: const Icon(Icons.auto_fix_high_rounded),
              label: const Text(
                'Auto-Generate Fixtures & Launch Hub',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
