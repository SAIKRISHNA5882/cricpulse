import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/app_providers.dart';
import '../widgets/cricket_animations.dart';
import 'sync_status_badge.dart';

/// Responsive shell adapting smoothly between desktop/tablet web & mobile.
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
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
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
            : null,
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
                    letterSpacing: 0.5,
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
          const SizedBox(width: 6),
          SyncStatusBadge(compact: !isWide),
          IconButton(
            tooltip: themeMode == ThemeMode.dark
                ? 'Switch to Ascend Mint Palette'
                : 'Switch to Umbra Scarlet Palette',
            icon: Icon(
              Icons.palette_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () => context.push('/auth'),
                icon: const Icon(Icons.person_outline_rounded, size: 16),
                label: Text(auth.displayName),
              ),
            ),
          ...actions,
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
