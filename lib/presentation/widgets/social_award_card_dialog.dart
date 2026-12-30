import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/avatar_helper.dart';
import '../../core/utils/card_export.dart';
import '../providers/app_providers.dart';
import 'player_avatar.dart';

enum SocialCardFormat { story, square }

/// Data payload for an Instagram / WhatsApp friendly shareable award poster.
class SocialAwardCardData {
  const SocialAwardCardData({
    required this.playerId,
    required this.playerName,
    required this.teamShortName,
    required this.badgeLabel,
    required this.categoryLabel,
    required this.headlineStat,
    required this.detailLine,
    required this.contextTitle,
    required this.icon,
    this.subtitle = '',
    this.shareUrl = '',
    this.isHero = false,
    this.statChips = const [],
  });

  final String playerId;
  final String playerName;
  final String teamShortName;
  final String badgeLabel;
  final String categoryLabel;
  final String headlineStat;
  final String detailLine;
  final String contextTitle;
  final IconData icon;
  final String subtitle;
  final String shareUrl;
  final bool isHero;
  final List<(String label, String value)> statChips;
}

/// Opens the interactive Instagram Story (9:16) / Square Post (1:1) card studio.
Future<void> showSocialAwardCardDialog(
  BuildContext context, {
  required SocialAwardCardData data,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => SocialAwardCardDialog(data: data),
  );
}

class SocialAwardCardDialog extends ConsumerStatefulWidget {
  const SocialAwardCardDialog({super.key, required this.data});

  final SocialAwardCardData data;

  @override
  ConsumerState<SocialAwardCardDialog> createState() =>
      _SocialAwardCardDialogState();
}

class _SocialAwardCardDialogState extends ConsumerState<SocialAwardCardDialog> {
  final GlobalKey _posterKey = GlobalKey();
  SocialCardFormat _format = SocialCardFormat.story;
  bool _exporting = false;
  bool _pickingPhoto = false;

  String get _cleanDomain {
    final raw = widget.data.shareUrl.isNotEmpty
        ? widget.data.shareUrl
        : AppConfig.publicWebBaseUrl;
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.host.isNotEmpty) return uri.host;
    return raw.replaceFirst(RegExp(r'^https?://'), '');
  }

  String _safeFileName() {
    final slug = '${widget.data.badgeLabel}_${widget.data.playerName}'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = _format == SocialCardFormat.story ? 'story' : 'post';
    return 'cricpulse_${slug}_$suffix.png';
  }

  Future<void> _downloadCard() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final boundary =
          _posterKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Poster not ready yet');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('Could not encode PNG');
      final msg = await exportCardPng(
        bytes: byteData.buffer.asUint8List(),
        fileName: _safeFileName(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$msg — ready to post on Instagram / WhatsApp!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_pickingPhoto) return;
    setState(() => _pickingPhoto = true);
    try {
      final dataUrl = await AvatarHelper.pickPhotoAsDataUrl();
      if (dataUrl != null && mounted) {
        await ref.read(appDataProvider.notifier).updatePlayerAvatar(
              playerId: widget.data.playerId,
              avatarUrl: dataUrl,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile photo updated!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  void _copyCaption() {
    final link = widget.data.shareUrl.isNotEmpty
        ? widget.data.shareUrl
        : AppConfig.publicWebBaseUrl;
    final tag = widget.data.badgeLabel
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '');
    final caption = [
      '🏆 ${widget.data.badgeLabel.toUpperCase()}',
      '${widget.data.playerName} (${widget.data.teamShortName})',
      '${widget.data.headlineStat} · ${widget.data.detailLine}',
      if (widget.data.contextTitle.isNotEmpty) widget.data.contextTitle,
      '',
      'Scored live on CricPulse 🔥',
      link,
      '#CricPulse #Cricket #$tag',
    ].join('\n');

    Clipboard.setData(ClipboardData(text: caption));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Instagram / WhatsApp caption & link copied!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appData = ref.watch(appDataProvider);
    final player = appData.playerById(widget.data.playerId);
    final avatarUrl = player?.avatarUrl;
    final isStory = _format == SocialCardFormat.story;

    // Logical preview size (rendered at 3x -> ~1020x1812 for Story, 1020x1020 for Square!)
    final cardWidth = isStory ? 310.0 : 320.0;
    final cardHeight = isStory ? 550.0 : 320.0;

    return Dialog(
      backgroundColor: CricColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: CricColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 18, color: CricColors.coral),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Share Award Card',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: CricColors.ivory,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, color: CricColors.roseSand),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Format Switcher (Story 9:16 vs Post 1:1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Story 9:16'),
                    selected: isStory,
                    onSelected: (_) => setState(() => _format = SocialCardFormat.story),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Square Post 1:1'),
                    selected: !isStory,
                    onSelected: (_) => setState(() => _format = SocialCardFormat.square),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Exportable RepaintBoundary Poster
              Center(
                child: RepaintBoundary(
                  key: _posterKey,
                  child: _UmbraSocialPoster(
                    data: widget.data,
                    avatarUrl: avatarUrl,
                    domain: _cleanDomain,
                    width: cardWidth,
                    height: cardHeight,
                    isStory: isStory,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Action buttons
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: _exporting ? null : _downloadCard,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    _exporting
                        ? 'Creating HD Image...'
                        : 'Download PNG (${isStory ? 'Story' : 'Post'})',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickingPhoto ? null : _pickPhoto,
                      icon: const Icon(Icons.add_a_photo_rounded, size: 16),
                      label: Text(
                        avatarUrl != null && avatarUrl.isNotEmpty
                            ? 'Change Photo'
                            : 'Add Photo',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _copyCaption,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text(
                        'Copy Caption',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Post directly to Instagram Story, WhatsApp Status, or share with your team!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: CricColors.roseSand),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UmbraSocialPoster extends StatelessWidget {
  const _UmbraSocialPoster({
    required this.data,
    required this.avatarUrl,
    required this.domain,
    required this.width,
    required this.height,
    required this.isStory,
  });

  final SocialAwardCardData data;
  final String? avatarUrl;
  final String domain;
  final double width;
  final double height;
  final bool isStory;

  @override
  Widget build(BuildContext context) {
    final accent = data.isHero ? CricColors.scarlet : CricColors.coral;

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF070404),
            Color(0xFF170907),
            Color(0xFF0B0505),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: CricColors.scarlet.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: Stack(
        children: [
          // Ambient scarlet glow behind player photo
          Positioned(
            top: isStory ? 95 : 22,
            left: (width - 240) / 2,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.30),
                      accent.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main poster layout
          Padding(
            padding: EdgeInsets.fromLTRB(
              isStory ? 20 : 16,
              isStory ? 22 : 14,
              isStory ? 20 : 16,
              isStory ? 18 : 12,
            ),
            child: Column(
              children: [
                // Brand bar
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: CricColors.scarlet.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: CricColors.scarlet.withValues(alpha: 0.7),
                        ),
                      ),
                      child: const Icon(
                        Icons.sports_cricket_rounded,
                        size: 13,
                        color: CricColors.ivory,
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Text(
                      'CRICPULSE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                        color: CricColors.ivory,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: CricColors.elevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        data.categoryLabel.toUpperCase(),
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.9,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),

                if (data.contextTitle.isNotEmpty) ...[
                  SizedBox(height: isStory ? 14 : 6),
                  Text(
                    data.contextTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: CricColors.roseSand,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
                if (isStory && data.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: CricColors.roseSand.withValues(alpha: 0.78),
                    ),
                  ),
                ],

                const Spacer(),

                // Award Pill
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isStory ? 14 : 11,
                    vertical: isStory ? 6 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: CricColors.scarlet.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(data.icon, size: isStory ? 15 : 12, color: CricColors.ivory),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          data.badgeLabel.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isStory ? 10.5 : 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            color: CricColors.ivory,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isStory ? 22 : 10),

                // Player Profile Photo with Glowing Ring
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    PlayerAvatar(
                      name: data.playerName,
                      avatarUrl: avatarUrl,
                      radius: isStory ? 60 : 40,
                      highlight: true,
                      ringColor: accent,
                    ),
                    Positioned(
                      bottom: isStory ? -6 : -4,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isStory ? 10 : 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: CricColors.scarlet,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: CricColors.canvas, width: 1.6),
                        ),
                        child: Text(
                          data.teamShortName.isNotEmpty
                              ? data.teamShortName.toUpperCase()
                              : 'PRO',
                          style: TextStyle(
                            fontSize: isStory ? 9.5 : 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isStory ? 20 : 11),

                // Player Name
                Text(
                  data.playerName.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isStory ? 23 : 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    height: 1.1,
                    color: CricColors.ivory,
                  ),
                ),
                SizedBox(height: isStory ? 16 : 6),

                // Huge Hero Stat
                Text(
                  data.headlineStat,
                  textAlign: TextAlign.center,
                  style: AppTheme.tabular.copyWith(
                    fontSize: isStory ? 38 : 26,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    height: 1.0,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  data.detailLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isStory ? 12 : 10,
                    fontWeight: FontWeight.w600,
                    color: CricColors.roseSand,
                  ),
                ),

                if (isStory && data.statChips.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: CricColors.card.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: CricColors.border),
                    ),
                    child: Row(
                      children: data.statChips.take(3).map((chip) {
                        return Expanded(
                          child: Column(
                            children: [
                              Text(
                                chip.$2,
                                style: AppTheme.tabular.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: CricColors.ivory,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                chip.$1.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: CricColors.roseSand,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],

                const Spacer(),

                // Free-marketing viral footer watermark
                Container(
                  width: double.infinity,
                  height: 1,
                  color: CricColors.scarlet.withValues(alpha: 0.35),
                ),
                SizedBox(height: isStory ? 10 : 7),
                Row(
                  children: [
                    const Icon(Icons.bolt_rounded, size: 12, color: CricColors.coral),
                    const SizedBox(width: 4),
                    const Text(
                      'SCORED LIVE ON CRICPULSE',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                        color: CricColors.ivory,
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        domain,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w600,
                          color: CricColors.roseSand.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
