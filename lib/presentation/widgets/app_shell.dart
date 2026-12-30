import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/cricket_animations.dart';
import 'player_avatar.dart';
import 'sync_status_badge.dart';

/// Responsive shell with a Three-Lines Drawer Menu (`☰`), top-right Profile Picture,
/// and smooth adaptation between desktop/tablet web & mobile.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.floatingActionButton,
    this.showBack = false,
    this.maxWidth = 1220,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final bool showBack;
  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 860;
    final auth = ref.watch(authProvider);
    final profile = ref.watch(userProfileProvider);

    final displayName =
        profile.displayName.isNotEmpty && profile.displayName != 'Official Scorer'
            ? profile.displayName
            : auth.displayName;

    return Scaffold(
      drawer: Drawer(
        backgroundColor: CricColors.surface,
        child: SafeArea(
          child: Column(
            children: [
              // Drawer Header with User Avatar & CricPulse Brand
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  context.push('/profile');
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border(
                      bottom: BorderSide(color: CricColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      PlayerAvatar(
                        name: displayName,
                        avatarUrl: profile.avatarUrl,
                        radius: 26,
                        highlight: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: CricColors.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${profile.role.label}${profile.city.isNotEmpty ? ' · ${profile.city}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: CricColors.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: CricColors.secondaryInk),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _DrawerItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.person_rounded,
                      label: 'My Profile & Stats',
                      subtitle: 'Player / Umpire record & photo',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/profile');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.sports_cricket_rounded,
                      label: 'Quick Match',
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/quick-match');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.emoji_events_rounded,
                      label: 'New Tournament',
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/tournament/new');
                      },
                    ),
                    _DrawerItem(
                      icon: auth.requiresLogin
                          ? Icons.login_rounded
                          : Icons.logout_rounded,
                      label: auth.requiresLogin
                          ? 'Sign In (Required to Score)'
                          : 'Sign Out (${auth.displayName})',
                      subtitle: auth.requiresLogin
                          ? 'Email & Password required for new matches'
                          : auth.email,
                      onTap: () async {
                        Navigator.pop(context);
                        if (auth.requiresLogin) {
                          context.push('/auth');
                        } else {
                          await ref.read(authProvider.notifier).signOut();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Signed out safely.')),
                            );
                          }
                        }
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Divider(),
                    ),
                    _DrawerItem(
                      icon: Icons.gavel_rounded,
                      label: 'No-Ball, Wide & Free Hit Rules',
                      subtitle: 'Simple ICC umpire reference',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/rules');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.info_outline_rounded,
                      label: 'About CricPulse',
                      subtitle: 'Founder credits, Instagram & version',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/about');
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const AnimatedCricketEmblem(size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'CricPulse v1.0 · by ${profile.founderName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: CricColors.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        leading: showBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
              )
            : Builder(
                builder: (ctx) => IconButton(
                  tooltip: 'Menu',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                ),
              ),
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.go('/'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedCricketEmblem(size: 32),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.4,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (isWide) ...[
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              onPressed: () => context.go('/'),
              icon: const Icon(Icons.home_rounded, size: 16),
              label: const Text('Home'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              onPressed: () => context.go('/quick-match'),
              icon: const Icon(Icons.sports_cricket_rounded, size: 16),
              label: const Text('Quick Match'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              onPressed: () => context.go('/tournament/new'),
              icon: const Icon(Icons.emoji_events_rounded, size: 16),
              label: const Text('New Tournament'),
            ),
          ],
          const SizedBox(width: 4),
          SyncStatusBadge(compact: !isWide),
          ...actions,
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 12),
            child: Tooltip(
              message: 'My Profile ($displayName)',
              child: PlayerAvatar(
                name: displayName,
                avatarUrl: profile.avatarUrl,
                radius: 17,
                highlight: true,
                onTap: () => context.push('/profile'),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: body,
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: CricColors.royalBlue, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: CricColors.primaryInk,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 11.5,
                color: CricColors.secondaryInk,
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
