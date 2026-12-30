import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/match_rules_config.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';

const _uuid = Uuid();

const _teamColorPalette = [
  '#1D4ED8',
  '#16A34A',
  '#EA580C',
  '#7C3AED',
  '#DC2626',
  '#0891B2',
  '#CA8A04',
  '#DB2777',
];

/// Simple 3-step Tournament Creator designed for local/gully/village organizers:
/// Step 1: Tournament Name, Place, CREATE YOUR OWN TEAMS & Players, Overs, Type
/// Step 2: Left = Your Teams | Right = Match Fixtures (auto + manual add/delete)
/// Step 3: Pick which match plays FIRST, choose toss, and Start Scoring!
class TournamentWizardScreen extends ConsumerStatefulWidget {
  const TournamentWizardScreen({super.key});

  @override
  ConsumerState<TournamentWizardScreen> createState() =>
      _TournamentWizardScreenState();
}

class _TournamentWizardScreenState
    extends ConsumerState<TournamentWizardScreen> {
  int _step = 0; // 0, 1, 2
  final _tournamentId = _uuid.v4();

  // Step 1 fields
  final _nameCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _teamNameCtrl = TextEditingController();
  final _playerInputCtrl = TextEditingController();
  int _overs = 10;
  TournamentFormat _format = TournamentFormat.league;
  String _matchStyle = 'tennis'; // box | tennis | normal

  // User-created teams (starts empty so user enters their own teams!)
  final List<Team> _customTeams = [];
  final List<String> _draftPlayers = [];

  // Step 2 fixtures
  final List<CricketMatch> _fixtures = [];

  // Step 3 opening match + toss + openers
  String? _firstMatchId;
  bool _tossWinnerIsA = true;
  TossDecision _tossDecision = TossDecision.bat;
  String? _openingStrikerId;
  String? _openingNonStrikerId;
  String? _openingBowlerId;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _venueCtrl.dispose();
    _teamNameCtrl.dispose();
    _playerInputCtrl.dispose();
    super.dispose();
  }

  MatchRulesConfig _buildRules() {
    final base = switch (_matchStyle) {
      'box' => MatchRulesConfig.boxTurf(overs: _overs, players: 8),
      'tennis' => MatchRulesConfig.tapeBall(overs: _overs),
      _ => MatchRulesConfig.t20().copyWith(
          oversPerInnings: _overs,
          presetLabel: '$_overs Overs',
        ),
    };
    return base.copyWith(
      oversPerInnings: _overs,
      presetLabel: switch (_matchStyle) {
        'box' => 'Gully / Box ($_overs Ov)',
        'tennis' => 'Tennis Ball ($_overs Ov)',
        _ => '$_overs Overs',
      },
      maxOversPerBowler: (_overs / 3).ceil().clamp(1, _overs),
    );
  }

  String _autoShortName(String name) {
    final cleaned = name.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '');
    final parts = cleaned.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'TM';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 3 ? 3 : parts.first.length);
    }
    return parts.take(3).map((p) => p[0]).join();
  }

  void _addDraftPlayersFromInput() {
    final raw = _playerInputCtrl.text.trim();
    if (raw.isEmpty) return;
    final names = raw
        .split(RegExp(r'[,\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    setState(() {
      _draftPlayers.addAll(names);
      _playerInputCtrl.clear();
    });
  }

  void _addTeam() {
    final teamName = _teamNameCtrl.text.trim();
    if (teamName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a Team Name first.')),
      );
      return;
    }

    // Add any player text still typed in the box
    if (_playerInputCtrl.text.trim().isNotEmpty) {
      _addDraftPlayersFromInput();
    }

    final teamId = _uuid.v4();
    final color = _teamColorPalette[_customTeams.length % _teamColorPalette.length];

    // If user didn't add players yet, create friendly editable defaults Player 1..6
    final playerNames = _draftPlayers.length >= 2
        ? List<String>.from(_draftPlayers)
        : [
            ..._draftPlayers,
            for (var i = _draftPlayers.length + 1; i <= 6; i++) '$teamName Player $i',
          ];

    final players = List.generate(
      playerNames.length,
      (i) => Player(
        id: _uuid.v4(),
        teamId: teamId,
        fullName: playerNames[i],
        jerseyNumber: i + 1,
        role: i == 0
            ? PlayerRole.batter
            : i >= playerNames.length - 2
                ? PlayerRole.bowler
                : PlayerRole.allRounder,
        isCaptain: i == 0,
        avatarColor: color,
      ),
    );

    final team = Team(
      id: teamId,
      name: teamName,
      shortName: _autoShortName(teamName),
      city: _venueCtrl.text.trim(),
      primaryColor: color,
      players: players,
    );

    setState(() {
      _customTeams.add(team);
      _teamNameCtrl.clear();
      _draftPlayers.clear();
    });
  }

  void _goToStep2Fixtures() {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your Tournament Name.')),
      );
      return;
    }
    if (_customTeams.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least 2 teams to continue.')),
      );
      return;
    }

    final rules = _buildRules();
    final venue = _venueCtrl.text.trim().isEmpty
        ? 'Local Cricket Ground'
        : _venueCtrl.text.trim();

    if (_fixtures.isEmpty) {
      // Auto-build clean round-robin or knockout pairings from user's own teams
      var matchNo = 1;
      if (_format == TournamentFormat.knockout) {
        for (var i = 0; i + 1 < _customTeams.length; i += 2) {
          final a = _customTeams[i];
          final b = _customTeams[i + 1];
          _fixtures.add(CricketMatch(
            id: _uuid.v4(),
            tournamentId: _tournamentId,
            title: 'Match $matchNo: ${a.name} vs ${b.name}',
            stage: 'Knockout',
            roundNumber: 1,
            matchNumber: matchNo,
            teamAId: a.id,
            teamBId: b.id,
            rulesConfig: rules,
            status: MatchStatus.scheduled,
            scheduledAt: DateTime.now().add(Duration(hours: (matchNo - 1) * 2)),
            venue: venue,
          ));
          matchNo++;
        }
      } else {
        for (var i = 0; i < _customTeams.length; i++) {
          for (var j = i + 1; j < _customTeams.length; j++) {
            final a = _customTeams[i];
            final b = _customTeams[j];
            _fixtures.add(CricketMatch(
              id: _uuid.v4(),
              tournamentId: _tournamentId,
              title: 'Match $matchNo: ${a.name} vs ${b.name}',
              stage: _format == TournamentFormat.groupKnockout ? 'Group' : 'League',
              roundNumber: 1,
              matchNumber: matchNo,
              teamAId: a.id,
              teamBId: b.id,
              rulesConfig: rules,
              status: MatchStatus.scheduled,
              scheduledAt: DateTime.now().add(Duration(hours: (matchNo - 1) * 2)),
              venue: venue,
            ));
            matchNo++;
          }
        }
      }
    }

    if (_fixtures.isNotEmpty) {
      _firstMatchId ??= _fixtures.first.id;
    }

    setState(() => _step = 1);
  }

  Future<void> _showAddFixtureDialog() async {
    String teamAId = _customTeams.first.id;
    String teamBId = _customTeams.length > 1 ? _customTeams[1].id : teamAId;
    String stage = 'League';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add New Match'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: teamAId,
                decoration: const InputDecoration(labelText: 'First Team'),
                items: _customTeams
                    .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => teamAId = v);
                },
              ),
              const SizedBox(height: 12),
              const Text('VS', style: TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: teamBId,
                decoration: const InputDecoration(labelText: 'Second Team'),
                items: _customTeams
                    .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => teamBId = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: stage,
                decoration: const InputDecoration(labelText: 'Match Stage'),
                items: const [
                  DropdownMenuItem(value: 'League', child: Text('League Match')),
                  DropdownMenuItem(value: 'Semi-Final', child: Text('Semi-Final')),
                  DropdownMenuItem(value: 'Final', child: Text('Final Match')),
                ],
                onChanged: (v) {
                  if (v != null) setD(() => stage = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: teamAId == teamBId ? null : () => Navigator.pop(ctx, true),
              child: const Text('Add Match'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final a = _customTeams.firstWhere((t) => t.id == teamAId);
      final b = _customTeams.firstWhere((t) => t.id == teamBId);
      final nextNo = _fixtures.length + 1;
      setState(() {
        final match = CricketMatch(
          id: _uuid.v4(),
          tournamentId: _tournamentId,
          title: 'Match $nextNo: ${a.name} vs ${b.name}',
          stage: stage,
          matchNumber: nextNo,
          teamAId: a.id,
          teamBId: b.id,
          rulesConfig: _buildRules(),
          status: MatchStatus.scheduled,
          scheduledAt: DateTime.now().add(Duration(hours: (nextNo - 1) * 2)),
          venue: _venueCtrl.text.trim().isEmpty
              ? 'Local Cricket Ground'
              : _venueCtrl.text.trim(),
        );
        _fixtures.add(match);
        _firstMatchId ??= match.id;
      });
    }
  }

  Future<void> _startTournamentAndFirstMatch() async {
    if (_fixtures.isEmpty || _firstMatchId == null) return;
    setState(() => _saving = true);

    final notifier = ref.read(appDataProvider.notifier);
    await notifier.createCustomTournament(
      name: _nameCtrl.text.trim(),
      venue: _venueCtrl.text.trim(),
      format: _format,
      rules: _buildRules(),
      customTeams: _customTeams,
      customFixtures: _fixtures,
    );

    final firstMatch = _fixtures.firstWhere((m) => m.id == _firstMatchId);
    final tossWinnerId = _tossWinnerIsA ? firstMatch.teamAId : firstMatch.teamBId;

    await notifier.startMatchWithToss(
      matchId: firstMatch.id,
      tossWinnerId: tossWinnerId,
      tossDecision: _tossDecision,
      openingStrikerId: _openingStrikerId,
      openingNonStrikerId: _openingNonStrikerId,
      openingBowlerId: _openingBowlerId,
    );

    if (mounted) {
      context.go('/score/${firstMatch.id}');
    }
  }

  Team? _findTeam(String id) {
    for (final t in _customTeams) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return AppShell(
      title: 'New Tournament',
      showBack: true,
      maxWidth: 1080,
      body: Column(
        children: [
          // Clear 3-step visual progress bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Theme.of(context).colorScheme.surface,
            child: Row(
              children: [
                _StepPill(index: 1, label: 'Info & Teams', active: _step == 0, done: _step > 0),
                const Expanded(child: Divider(indent: 8, endIndent: 8)),
                _StepPill(index: 2, label: 'Fixtures', active: _step == 1, done: _step > 1),
                const Expanded(child: Divider(indent: 8, endIndent: 8)),
                _StepPill(index: 3, label: 'Start Match', active: _step == 2, done: false),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: switch (_step) {
              0 => _buildStep1InfoAndTeams(),
              1 => _buildStep2TeamsAndFixtures(isWide),
              _ => _buildStep3PickFirstMatch(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep1InfoAndTeams() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Tournament Name & Place
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Tournament Name & Place',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tournament Name (e.g. Village Premier Cup)',
                    prefixIcon: Icon(Icons.emoji_events_rounded, color: CricColors.saffron),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _venueCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ground / Conducting Place',
                    prefixIcon: Icon(Icons.location_on_rounded, color: CricColors.pitchGreen),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Create YOUR Own Teams + Players
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '2. Create Your Teams & Players',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Enter each team name and its players. Add at least 2 teams.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _teamNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Team Name (e.g. Royal Boys XI)',
                    prefixIcon: Icon(Icons.groups_rounded, color: CricColors.royalBlue),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _playerInputCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Player Name(s) — separate with comma',
                          hintText: 'Ravi, Suresh, Kiran, Vijay...',
                          prefixIcon: Icon(Icons.person_add_rounded),
                        ),
                        onSubmitted: (_) => _addDraftPlayersFromInput(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: _addDraftPlayersFromInput,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                if (_draftPlayers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(
                      _draftPlayers.length,
                      (i) => InputChip(
                        label: Text(_draftPlayers[i]),
                        onDeleted: () => setState(() => _draftPlayers.removeAt(i)),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: CricColors.pitchGreen),
                    onPressed: _addTeam,
                    icon: const Icon(Icons.group_add_rounded),
                    label: Text(
                      _draftPlayers.isEmpty
                          ? '+ Save Team (auto 6 starter players if empty)'
                          : '+ Save Team (${_draftPlayers.length} players)',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Display created teams right below!
        if (_customTeams.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Your Created Teams (${_customTeams.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          ...List.generate(_customTeams.length, (idx) {
            final t = _customTeams[idx];
            final color = AppTheme.parseHex(t.primaryColor);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: color,
                  child: Text(
                    t.shortName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  '${t.players.length} Players: ${t.players.map((p) => p.fullName).join(', ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: CricColors.wicketRed),
                  onPressed: () => setState(() {
                    _customTeams.removeAt(idx);
                    _fixtures.clear();
                    _firstMatchId = null;
                  }),
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          const Text(
            'Tip: You can add player profile photos anytime on a player’s profile or award share card.',
            style: TextStyle(fontSize: 11.5, color: CricColors.roseSand),
          ),
        ],
        const SizedBox(height: 14),

        // 3. Overs & Simple Match Type
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '3. Overs & Match Type',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                const Text('How many overs per match?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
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
                const SizedBox(height: 14),
                const Text('Which ball / style?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Gully / Box Cricket'),
                      selected: _matchStyle == 'box',
                      onSelected: (_) => setState(() => _matchStyle = 'box'),
                    ),
                    ChoiceChip(
                      label: const Text('Tennis Ball'),
                      selected: _matchStyle == 'tennis',
                      onSelected: (_) => setState(() => _matchStyle = 'tennis'),
                    ),
                    ChoiceChip(
                      label: const Text('Regular Cricket'),
                      selected: _matchStyle == 'normal',
                      onSelected: (_) => setState(() => _matchStyle = 'normal'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('How will teams play?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('League (Everyone plays everyone)'),
                      selected: _format == TournamentFormat.league,
                      onSelected: (_) => setState(() {
                        _format = TournamentFormat.league;
                        _fixtures.clear();
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('Knockout (Lose & Out)'),
                      selected: _format == TournamentFormat.knockout,
                      onSelected: (_) => setState(() {
                        _format = TournamentFormat.knockout;
                        _fixtures.clear();
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('Groups + Final'),
                      selected: _format == TournamentFormat.groupKnockout,
                      onSelected: (_) => setState(() {
                        _format = TournamentFormat.groupKnockout;
                        _fixtures.clear();
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: CricColors.saffron),
            onPressed: _goToStep2Fixtures,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text(
              'Next: Make Match Fixtures',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Step 2: Left side = Your Teams | Right side = Match Fixtures
  Widget _buildStep2TeamsAndFixtures(bool isWide) {
    final teamsPanel = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Teams (${_customTeams.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ..._customTeams.map((t) {
              final color = AppTheme.parseHex(t.primaryColor);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: color,
                      child: Text(
                        t.shortName,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${t.players.length} players',
                              style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );

    final fixturesPanel = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Match List / Fixtures (${_fixtures.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _showAddFixtureDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Match'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_fixtures.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No matches yet. Tap "Add Match" to pair two teams.'),
              )
            else
              ...List.generate(_fixtures.length, (i) {
                final m = _fixtures[i];
                final a = _findTeam(m.teamAId);
                final b = _findTeam(m.teamBId);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: CricColors.royalBlue.withValues(alpha: 0.14),
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: CricColors.royalBlue,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a?.name ?? 'Team A'}  vs  ${b?.name ?? 'Team B'}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            Text('${m.stage} · $_overs Overs',
                                style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: CricColors.wicketRed),
                        onPressed: () => setState(() {
                          _fixtures.removeAt(i);
                          if (_firstMatchId == m.id) {
                            _firstMatchId = _fixtures.isNotEmpty ? _fixtures.first.id : null;
                          }
                        }),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 4, child: teamsPanel),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: fixturesPanel),
            ],
          )
        else ...[
          teamsPanel,
          const SizedBox(height: 14),
          fixturesPanel,
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _step = 0),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: CricColors.saffron),
                  onPressed: _fixtures.isEmpty
                      ? null
                      : () => setState(() {
                            _firstMatchId ??= _fixtures.first.id;
                            _step = 2;
                          }),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text(
                    'Next: Pick First Match',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Step 3: Pick which match plays FIRST + Toss + Start!
  Widget _buildStep3PickFirstMatch() {
    final selected = _fixtures.where((m) => m.id == _firstMatchId).firstOrNull ??
        (_fixtures.isNotEmpty ? _fixtures.first : null);
    final teamA = selected != null ? _findTeam(selected.teamAId) : null;
    final teamB = selected != null ? _findTeam(selected.teamBId) : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Which team is playing the FIRST match?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                ...List.generate(_fixtures.length, (i) {
                  final m = _fixtures[i];
                  final a = _findTeam(m.teamAId);
                  final b = _findTeam(m.teamBId);
                  final isPicked = m.id == selected?.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isPicked
                        ? CricColors.royalBlue.withValues(alpha: 0.1)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isPicked
                            ? CricColors.royalBlue
                            : Theme.of(context).colorScheme.outline,
                        width: isPicked ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      onTap: () => setState(() {
                        _firstMatchId = m.id;
                        _openingStrikerId = null;
                        _openingNonStrikerId = null;
                        _openingBowlerId = null;
                      }),
                      leading: Icon(
                        isPicked
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: isPicked ? CricColors.royalBlue : null,
                      ),
                      title: Text(
                        'Match ${i + 1}: ${a?.name ?? 'Team A'} vs ${b?.name ?? 'Team B'}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text('${m.stage} · $_overs Overs'),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        if (teamA != null && teamB != null) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Toss Result',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  const Text('Who won the toss?', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: Text(teamA.name),
                        selected: _tossWinnerIsA,
                        onSelected: (_) => setState(() {
                          _tossWinnerIsA = true;
                          _openingStrikerId = null;
                          _openingNonStrikerId = null;
                          _openingBowlerId = null;
                        }),
                      ),
                      ChoiceChip(
                        label: Text(teamB.name),
                        selected: !_tossWinnerIsA,
                        onSelected: (_) => setState(() {
                          _tossWinnerIsA = false;
                          _openingStrikerId = null;
                          _openingNonStrikerId = null;
                          _openingBowlerId = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('What did they choose?', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('Batting First'),
                        selected: _tossDecision == TossDecision.bat,
                        onSelected: (_) => setState(() {
                          _tossDecision = TossDecision.bat;
                          _openingStrikerId = null;
                          _openingNonStrikerId = null;
                          _openingBowlerId = null;
                        }),
                      ),
                      ChoiceChip(
                        label: const Text('Bowling First'),
                        selected: _tossDecision == TossDecision.bowl,
                        onSelected: (_) => setState(() {
                          _tossDecision = TossDecision.bowl;
                          _openingStrikerId = null;
                          _openingNonStrikerId = null;
                          _openingBowlerId = null;
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              final batTeam = (_tossWinnerIsA && _tossDecision == TossDecision.bat) ||
                      (!_tossWinnerIsA && _tossDecision == TossDecision.bowl)
                  ? teamA
                  : teamB;
              final bowlTeam = batTeam.id == teamA.id ? teamB : teamA;
              final strikerId = batTeam.players.any((p) => p.id == _openingStrikerId)
                  ? _openingStrikerId!
                  : (batTeam.players.isNotEmpty ? batTeam.players.first.id : null);
              final nonStrikerId = batTeam.players
                      .any((p) => p.id == _openingNonStrikerId && p.id != strikerId)
                  ? _openingNonStrikerId!
                  : (batTeam.players.length > 1
                      ? batTeam.players.firstWhere((p) => p.id != strikerId).id
                      : strikerId);
              final bowlerId = bowlTeam.players.any((p) => p.id == _openingBowlerId)
                  ? _openingBowlerId!
                  : (bowlTeam.players.isNotEmpty ? bowlTeam.players.first.id : null);

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Opening Players',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${batTeam.name} batting first · ${bowlTeam.name} bowling first',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (batTeam.players.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          key: ValueKey('s-${batTeam.id}-$strikerId'),
                          initialValue: strikerId,
                          decoration: InputDecoration(
                            labelText: '${batTeam.name} — Opening Batsman 1 (On Strike *)',
                          ),
                          items: batTeam.players
                              .map((p) => DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _openingStrikerId = v;
                            if (_openingNonStrikerId == v && batTeam.players.length > 1) {
                              _openingNonStrikerId =
                                  batTeam.players.firstWhere((p) => p.id != v).id;
                            }
                          }),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('ns-${batTeam.id}-$nonStrikerId'),
                          initialValue: nonStrikerId,
                          decoration: InputDecoration(
                            labelText: '${batTeam.name} — Opening Batsman 2 (Runner)',
                          ),
                          items: batTeam.players
                              .where((p) => batTeam.players.length == 1 || p.id != strikerId)
                              .map((p) => DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                              .toList(),
                          onChanged: (v) => setState(() => _openingNonStrikerId = v),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (bowlTeam.players.isNotEmpty)
                        DropdownButtonFormField<String>(
                          key: ValueKey('bw-${bowlTeam.id}-$bowlerId'),
                          initialValue: bowlerId,
                          decoration: InputDecoration(
                            labelText: '${bowlTeam.name} — Opening Bowler',
                          ),
                          items: bowlTeam.players
                              .map((p) => DropdownMenuItem(value: p.id, child: Text(p.fullName)))
                              .toList(),
                          onChanged: (v) => setState(() => _openingBowlerId = v),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saving ? null : () => setState(() => _step = 1),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 54,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: CricColors.pitchGreen),
                  onPressed: _saving ? null : _startTournamentAndFirstMatch,
                  icon: const Icon(Icons.sports_cricket_rounded),
                  label: Text(
                    _saving ? 'Starting...' : 'Start First Match!',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.index,
    required this.label,
    required this.active,
    required this.done,
  });

  final int index;
  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final bg = done
        ? CricColors.pitchGreen
        : active
            ? CricColors.royalBlue
            : Theme.of(context).colorScheme.surfaceContainerHighest;
    final fg = (done || active)
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: bg,
          child: done
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text('$index', style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active || done ? FontWeight.w900 : FontWeight.w600,
            color: active ? CricColors.royalBlue : null,
          ),
        ),
      ],
    );
  }
}
