import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingSyncCountProvider);
    final offline = ref.watch(appDataProvider.select((s) => s.offlineMode));
    final pendingCount = pendingAsync.value ?? 0;

    final Color color;
    final IconData icon;
    final String label;

    if (offline) {
      color = CricColors.amberBoundary;
      icon = Icons.cloud_off_rounded;
      label = pendingCount > 0 ? 'Offline · $pendingCount' : 'Offline Mode';
    } else if (pendingCount > 0) {
      color = CricColors.electricSky;
      icon = Icons.sync_rounded;
      label = '$pendingCount pending';
    } else {
      color = CricColors.pitchGreen;
      icon = Icons.cloud_done_rounded;
      label = AppConfig.isSupabaseActive ? 'Supabase Live' : 'Local Synced';
    }

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        final res = await ref.read(appDataProvider.notifier).syncNow();
        if (res.error != null) {
          messenger.showSnackBar(SnackBar(content: Text(res.error!)));
        } else {
          messenger.showSnackBar(SnackBar(
            content: Text(res.syncedCount > 0
                ? 'Synced ${res.syncedCount} queued ball events.'
                : 'All events are up to date.'),
          ));
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            if (!compact) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
