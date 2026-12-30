import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/avatar_helper.dart';
import '../../core/utils/cricket_formatters.dart';

/// Umbra-styled circular player profile avatar.
/// Displays uploaded photo (offline data URI or network URL) with automatic
/// initials fallback, optional glowing award ring, and optional camera badge.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.radius = 22,
    this.highlight = false,
    this.ringColor,
    this.showEditBadge = false,
    this.onTap,
  });

  final String name;
  final String? avatarUrl;
  final double radius;
  final bool highlight;
  final Color? ringColor;
  final bool showEditBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveRing = ringColor ??
        (highlight ? CricColors.scarlet : CricColors.border);
    final dataBytes = AvatarHelper.decodeDataUrl(avatarUrl);
    final isNet = AvatarHelper.isNetworkUrl(avatarUrl);

    Widget innerContent() {
      final fallback = Container(
        color: highlight
            ? CricColors.scarletDeep.withValues(alpha: 0.55)
            : CricColors.elevated,
        alignment: Alignment.center,
        child: Text(
          CricketFormatters.initials(name),
          style: TextStyle(
            color: CricColors.ivory,
            fontSize: (radius * 0.72).clamp(9.0, 44.0),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
      );

      if (dataBytes != null) {
        return Image.memory(
          dataBytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallback,
        );
      }
      if (isNet) {
        return Image.network(
          avatarUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      }
      return fallback;
    }

    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: effectiveRing,
          width: highlight ? 2.4 : 1.4,
        ),
        boxShadow: highlight
            ? [
                BoxShadow(
                  color: effectiveRing.withValues(alpha: 0.38),
                  blurRadius: radius * 0.65,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ClipOval(child: innerContent()),
    );

    final withBadge = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              avatar,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: EdgeInsets.all((radius * 0.16).clamp(4.0, 8.0)),
                  decoration: BoxDecoration(
                    color: CricColors.scarlet,
                    shape: BoxShape.circle,
                    border: Border.all(color: CricColors.canvas, width: 1.8),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: (radius * 0.38).clamp(11.0, 18.0),
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          )
        : avatar;

    if (onTap == null) return withBadge;
    return GestureDetector(onTap: onTap, child: withBadge);
  }
}
