import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/remote/live_cricket_feed_service.dart';

/// Displays REAL live International, IPL, and Big Bash League matches
/// via CricketData.org (`api.cricapi.com`). Zero fake scores are ever shown.
class WorldLiveMatchesSection extends ConsumerStatefulWidget {
  const WorldLiveMatchesSection({super.key});

  @override
  ConsumerState<WorldLiveMatchesSection> createState() =>
      _WorldLiveMatchesSectionState();
}

class _WorldLiveMatchesSectionState
    extends ConsumerState<WorldLiveMatchesSection> {
  String _filter = 'All'; // All, Live, League, International

  void _openApiKeyDialog(String currentKey) {
    final ctrl = TextEditingController(text: currentKey);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Connect Free Live World Scores'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Show real live International, IPL & Big Bash League scores on CricPulse using a free CricketData.org API key (100 free refreshes/day):',
                style: TextStyle(fontSize: 12.5, color: CricColors.secondaryInk),
              ),
              const SizedBox(height: 10),
              const Text(
                '1. Open cricketdata.org and sign up free\n'
                '2. Copy your free API Key from the dashboard\n'
                '3. Paste it below and tap Save & Load',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: CricColors.primaryInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'CricketData.org API Key',
                  hintText: 'Paste your free API key here',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (currentKey.isNotEmpty)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await ref
                    .read(worldCricketFeedProvider.notifier)
                    .saveApiKey('');
              },
              child: const Text('Disconnect'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(worldCricketFeedProvider.notifier)
                  .saveApiKey(ctrl.text);
            },
            child: const Text('Save & Load'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(worldCricketFeedProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 820;

    final filtered = feed.matches.where((m) {
      return switch (_filter) {
        'Live' => m.isLive,
        'League' => m.category == 'League',
        'International' => m.category == 'International',
        _ => true,
      };
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.public_rounded,
                color: CricColors.royalBlue, size: 22),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'World Cricket — Live & Leagues',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: CricColors.primaryInk,
                    ),
                  ),
                  Text(
                    'Real International, IPL & Big Bash League scores',
                    style: TextStyle(
                      fontSize: 12,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            if (feed.hasKey)
              IconButton(
                tooltip: 'Refresh Live Scores',
                icon: const Icon(Icons.refresh_rounded,
                    color: CricColors.royalBlue),
                onPressed: feed.isLoading
                    ? null
                    : () => ref
                        .read(worldCricketFeedProvider.notifier)
                        .refresh(),
              ),
            IconButton(
              tooltip: feed.hasKey ? 'Manage API Key' : 'Connect Free Feed',
              icon: Icon(
                feed.hasKey ? Icons.settings_outlined : Icons.add_link_rounded,
                color: CricColors.secondaryInk,
              ),
              onPressed: () => _openApiKeyDialog(feed.apiKey),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!feed.hasKey)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.live_tv_rounded,
                        color: CricColors.royalBlue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Real International, IPL & BBL Feed Ready',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: CricColors.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Paste your free CricketData.org API key to show real live scores here. Zero fake matches shown.',
                          style: TextStyle(
                            fontSize: 12,
                            color: CricColors.secondaryInk,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                          ),
                          onPressed: () => _openApiKeyDialog(feed.apiKey),
                          icon: const Icon(Icons.vpn_key_rounded, size: 15),
                          label: const Text('Connect Free Live Scores',
                              style: TextStyle(fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: ['All', 'Live', 'League', 'International']
                .map((f) => ChoiceChip(
                      label: Text(f == 'League' ? 'IPL / BBL / Leagues' : f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          if (feed.isLoading)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (feed.error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: CricColors.wicketRed),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        feed.error!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: CricColors.primaryInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openApiKeyDialog(feed.apiKey),
                      child: const Text('Edit Key'),
                    ),
                  ],
                ),
              ),
            )
          else if (filtered.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No matches in this filter right now.',
                  style: TextStyle(color: CricColors.secondaryInk),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isWide ? 2 : 1,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 168,
              ),
              itemCount: filtered.length.clamp(0, 12),
              itemBuilder: (ctx, i) => _WorldMatchCard(match: filtered[i]),
            ),
        ],
      ],
    );
  }
}

class _WorldMatchCard extends StatelessWidget {
  const _WorldMatchCard({required this.match});

  final WorldLiveMatch match;

  @override
  Widget build(BuildContext context) {
    final badgeColor = match.isLive
        ? CricColors.wicketRed
        : match.matchEnded
            ? CricColors.secondaryInk
            : CricColors.royalBlue;
    final badgeText = match.isLive
        ? '● LIVE'
        : match.matchEnded
            ? 'RESULT'
            : 'UPCOMING';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: badgeColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (match.matchType.isNotEmpty)
                  Text(
                    match.matchType,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: CricColors.royalBlue,
                    ),
                  ),
                const Spacer(),
                Text(
                  match.category,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: CricColors.secondaryInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              match.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: CricColors.primaryInk,
              ),
            ),
            const SizedBox(height: 6),
            if (match.scores.isNotEmpty)
              ...match.scores.take(2).map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.inning,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: CricColors.secondaryInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${s.runs}/${s.wickets} (${s.overs})',
                            style: AppTheme.tabular.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: CricColors.primaryInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
            else
              Text(
                match.teams.join(' vs '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: CricColors.secondaryInk,
                ),
              ),
            const Spacer(),
            Text(
              match.status.isNotEmpty ? match.status : match.venue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: match.isLive
                    ? CricColors.blazeOrange
                    : CricColors.secondaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
