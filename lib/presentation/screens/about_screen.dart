import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/app_shell.dart';
import '../widgets/cricket_animations.dart';
import '../widgets/player_avatar.dart';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  final _founderNameCtrl = TextEditingController();
  final _founderInstaCtrl = TextEditingController();
  final _founderBioCtrl = TextEditingController();
  bool _editingFounder = false;

  @override
  void dispose() {
    _founderNameCtrl.dispose();
    _founderInstaCtrl.dispose();
    _founderBioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final handle = profile.founderInstagram.trim().replaceFirst('@', '');
    final instaUrl = handle.isNotEmpty ? 'https://instagram.com/$handle' : '';

    return AppShell(
      title: 'About CricPulse',
      showBack: true,
      maxWidth: 760,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App Hero Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const AnimatedCricketEmblem(size: 62),
                  const SizedBox(height: 12),
                  const Text(
                    'CricPulse',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: CricColors.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Text(
                      'VERSION 1.0.0 · CLEAN DAYLIGHT EDITION',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: CricColors.royalBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Built for local cricket scorers, umpires, players, and tournaments. Score entire matches offline in bright sunlight, share live scorecards worldwide, celebrate sixes & wickets, and post Instagram-ready MVP & Cap cards.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Founder & Developer Credits Card
          Card(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFEFF6FF),
                    Color(0xFFFFFFFF),
                    Color(0xFFFFF7ED),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded,
                          size: 16, color: CricColors.royalBlue),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'FOUNDER & APP DEVELOPER',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: CricColors.royalBlue,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          if (_editingFounder) {
                            setState(() => _editingFounder = false);
                          } else {
                            _founderNameCtrl.text = profile.founderName;
                            _founderInstaCtrl.text = profile.founderInstagram;
                            _founderBioCtrl.text = profile.founderBio;
                            setState(() => _editingFounder = true);
                          }
                        },
                        icon: Icon(
                          _editingFounder ? Icons.close_rounded : Icons.edit_rounded,
                          size: 15,
                        ),
                        label: Text(_editingFounder ? 'Cancel' : 'Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      PlayerAvatar(
                        name: profile.founderName,
                        avatarUrl: profile.avatarUrl,
                        radius: 34,
                        highlight: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.founderName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: CricColors.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Founder · Product Architect · Developer',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: CricColors.blazeOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.founderBio,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () {
                          final copyText = instaUrl.isNotEmpty
                              ? instaUrl
                              : 'CricPulse by ${profile.founderName}';
                          Clipboard.setData(ClipboardData(text: copyText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(instaUrl.isNotEmpty
                                  ? 'Instagram link copied: @$handle'
                                  : 'Founder credit copied! Tap Edit to add your Instagram handle.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.camera_alt_rounded, size: 16),
                        label: Text(handle.isNotEmpty
                            ? 'Instagram: @$handle'
                            : 'Add Your Instagram Handle'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/rules'),
                        icon: const Icon(Icons.menu_book_rounded, size: 16),
                        label: const Text('Cricket Rules Guide'),
                      ),
                    ],
                  ),
                  if (_editingFounder) ...[
                    const Divider(height: 28),
                    TextField(
                      controller: _founderNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Founder Name',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _founderInstaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instagram Handle',
                        hintText: 'e.g. @saikrishna_official',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _founderBioCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Short Founder Bio',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await ref
                              .read(userProfileProvider.notifier)
                              .updateFounderInfo(
                                name: _founderNameCtrl.text.trim().isEmpty
                                    ? 'Sai Krishna'
                                    : _founderNameCtrl.text.trim(),
                                instagram: _founderInstaCtrl.text.trim(),
                                bio: _founderBioCtrl.text.trim(),
                              );
                          if (mounted) {
                            setState(() => _editingFounder = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Founder details updated!')),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Save Founder Credits'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Key Features Summary
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'WHAT CRICPULSE INCLUDES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                  SizedBox(height: 10),
                  _FeatureLine(
                    icon: Icons.wb_sunny_rounded,
                    text: 'Pro Performance Light UI — crisp & easy to read in sunlight',
                  ),
                  _FeatureLine(
                    icon: Icons.cloud_off_rounded,
                    text: 'Offline-first ball-by-ball scoring with 1-tap Undo & live sync',
                  ),
                  _FeatureLine(
                    icon: Icons.emoji_events_rounded,
                    text: 'Custom tournaments, NRR points table & automatic fixtures',
                  ),
                  _FeatureLine(
                    icon: Icons.gavel_rounded,
                    text: 'Official ICC No-Ball, Free Hit & Wide rules built in',
                  ),
                  _FeatureLine(
                    icon: Icons.auto_awesome_rounded,
                    text: 'MVP, Super Striker, Caps & Instagram Story share cards',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 17, color: CricColors.royalBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: CricColors.primaryInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
