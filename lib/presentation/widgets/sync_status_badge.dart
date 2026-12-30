import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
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
      color = const Color(0xFFEA580C);
      icon = Icons.cloud_off_rounded;
      label = pendingCount > 0 ? 'Offline · $pendingCount' : 'Offline';
    } else if (pendingCount > 0) {
      color = const Color(0xFF2563EB);
      icon = Icons.sync_rounded;
      label = 'Saving $pendingCount';
    } else {
      color = const Color(0xFF16A34A);
      icon = Icons.check_circle_rounded;
      label = AppConfig.isSupabaseActive ? 'Live Synced' : 'Saved';
    }

    final scheme = Theme.of(context).colorScheme;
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
                ? 'Synced ${res.syncedCount} balls online.'
                : 'All scores are saved!'),
          ));
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 5),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            if (!compact) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
