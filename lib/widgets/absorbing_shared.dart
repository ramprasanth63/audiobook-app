import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import '../services/download_service.dart';
import '../services/playback_history_service.dart';
import '../services/player_settings.dart';
import '../utils/cover_accent.dart';
import 'overlay_toast.dart';

String dateLabel(DateTime dt, [AppLocalizations? l]) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(dt.year, dt.month, dt.day);
  if (date == today) return l?.absorbingSharedToday ?? 'Today';
  if (date == today.subtract(const Duration(days: 1))) return l?.absorbingSharedYesterday ?? 'Yesterday';
  if (now.difference(dt).inDays < 7) {
    if (l != null) {
      switch (dt.weekday) {
        case 1: return l.absorbingSharedMonday;
        case 2: return l.absorbingSharedTuesday;
        case 3: return l.absorbingSharedWednesday;
        case 4: return l.absorbingSharedThursday;
        case 5: return l.absorbingSharedFriday;
        case 6: return l.absorbingSharedSaturday;
        case 7: return l.absorbingSharedSunday;
      }
    }
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[dt.weekday - 1];
  }
  return '${dt.month}/${dt.day}/${dt.year}';
}

String timeOfDay(DateTime dt, [AppLocalizations? l]) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final isAm = dt.hour < 12;
  final ampm = l != null
      ? (isAm ? l.absorbingSharedAm : l.absorbingSharedPm)
      : (isAm ? 'AM' : 'PM');
  return '$h:$m $ampm';
}

String fmtTime(double s) {
  if (s < 0) s = 0;
  final h = (s / 3600).floor(); final m = ((s % 3600) / 60).floor(); final sec = (s % 60).floor();
  if (h > 0) return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
}

String fmtDur(double s) {
  final h = (s / 3600).floor(); final m = ((s % 3600) / 60).floor(); final sec = (s % 60).floor();
  if (h > 0) return '${h}h ${m}m';
  return '${m}m ${sec}s';
}

IconData historyIcon(PlaybackEventType type) {
  switch (type) {
    case PlaybackEventType.play: return Icons.play_arrow_rounded;
    case PlaybackEventType.pause: return Icons.pause_rounded;
    case PlaybackEventType.seek: return Icons.swap_horiz_rounded;
    case PlaybackEventType.syncLocal: return Icons.save_rounded;
    case PlaybackEventType.syncServer: return Icons.cloud_done_rounded;
    case PlaybackEventType.autoRewind: return Icons.replay_rounded;
    case PlaybackEventType.skipForward: return Icons.forward_30_rounded;
    case PlaybackEventType.skipBackward: return Icons.replay_10_rounded;
    case PlaybackEventType.speedChange: return Icons.speed_rounded;
    case PlaybackEventType.bookFinished: return Icons.flag_rounded;
    case PlaybackEventType.sessionStart: return Icons.fiber_manual_record_rounded;
    case PlaybackEventType.sessionEnd: return Icons.stop_circle_outlined;
    case PlaybackEventType.clickDebounce: return Icons.touch_app_rounded;
  }
}

/// Lifts the shadows of cover art in e-ink mode. Dark covers (Project Hail
/// Mary) render as a featureless black blob on an e-ink panel, so the tones
/// get compressed into the panel's legible range: pure black comes up to a
/// dark grey that still dithers with detail, white stays white. Off e-ink
/// this is a pass-through.
class EinkCoverTone extends StatelessWidget {
  final Widget child;
  const EinkCoverTone({super.key, required this.child});

  static const _lift = ColorFilter.matrix(<double>[
    0.8, 0, 0, 0, 51,
    0, 0.8, 0, 0, 51,
    0, 0, 0.8, 0, 51,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    if (!PlayerSettings.einkMode) return child;
    return ColorFiltered(colorFilter: _lift, child: child);
  }
}

/// Premium hardcover book jacket cover for books without external image files.
class CoverPlaceholder extends StatelessWidget {
  final String? title;
  final String? author;
  const CoverPlaceholder({super.key, this.title, this.author});

  @override
  Widget build(BuildContext context) {
    final palette = bookPaletteFor(title, author);
    final hasText = title != null && title!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.gradientColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Hardcover spine crease shadow along left edge
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 22,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.50),
                    Colors.black.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Subtle diagonal specular sheen for leather/cloth hardcover feel
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.03),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.20),
                  ],
                  stops: const [0.0, 0.35, 0.70, 1.0],
                ),
              ),
            ),
          ),
          // Inner decorative metallic foil border
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.accentIconColor.withValues(alpha: 0.30),
                    width: 0.8,
                  ),
                ),
              ),
            ),
          ),
          // Content layout
          if (hasText)
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final short = w < h ? w : h;
                final pad = (short * 0.08).clamp(6.0, 18.0);
                final titleSize = (short * 0.115).clamp(10.0, 20.0);
                final authorSize = (titleSize * 0.75).clamp(8.5, 13.0);
                final isLarge = h > 180;
                final isMedium = h > 115;
                final iconSize = (short * 0.22).clamp(18.0, 42.0);

                return MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.2,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(pad + 4, pad, pad, pad),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isLarge) ...[
                          // Top Genre/Category Ribbon
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: palette.accentIconColor.withValues(alpha: 0.35),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.headphones_rounded, size: 10, color: palette.accentIconColor),
                                const SizedBox(width: 4),
                                Text(
                                  palette.genreBadge,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: palette.accentIconColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                        ],
                        if (isMedium) ...[
                          // Centerpiece Motif Emblem
                          Container(
                            width: iconSize + 16,
                            height: iconSize + 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.30),
                              border: Border.all(
                                color: palette.accentIconColor.withValues(alpha: 0.40),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.accentIconColor.withValues(alpha: 0.25),
                                  blurRadius: 16,
                                  spreadRadius: -2,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                palette.motifIcon,
                                size: iconSize,
                                color: palette.accentIconColor,
                              ),
                            ),
                          ),
                          SizedBox(height: isLarge ? 14 : 6),
                        ],
                        // Title
                        Flexible(
                          child: Text(
                            title!,
                            textAlign: TextAlign.center,
                            maxLines: h < 95 ? 2 : 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: 0.3,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.75),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (author != null && author!.isNotEmpty && h > 75) ...[
                          SizedBox(height: isLarge ? 8 : 4),
                          // Subtle ornamental divider for large covers
                          if (isLarge)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(width: 24, height: 1, color: palette.accentIconColor.withValues(alpha: 0.4)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Icon(Icons.star_rounded, size: 8, color: palette.accentIconColor.withValues(alpha: 0.8)),
                                  ),
                                  Container(width: 24, height: 1, color: palette.accentIconColor.withValues(alpha: 0.4)),
                                ],
                              ),
                            ),
                          Flexible(
                            child: Text(
                              author!,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: authorSize,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                                height: 1.15,
                                color: palette.accentIconColor.withValues(alpha: 0.90),
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (isLarge) ...[
                          const Spacer(),
                          Text(
                            'ABSORB AUDIO',
                            style: TextStyle(
                              fontSize: 7.5,
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.40),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            )
          else
            Center(
              child: Icon(
                palette.motifIcon,
                size: 48,
                color: palette.accentIconColor.withValues(alpha: 0.6),
              ),
            ),
        ],
      ),
    );
  }
}

/// Atmospheric ambient mesh background with luminous radial glows.
class AmbientMeshBackground extends StatelessWidget {
  final List<Color> colors;
  final bool isDark;
  const AmbientMeshBackground({super.key, required this.colors, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    final c1 = colors.isNotEmpty ? colors.first : const Color(0xFF1A1A2E);
    final c2 = colors.length > 1 ? colors[1] : const Color(0xFF16213E);
    final c3 = colors.length > 2 ? colors[2] : const Color(0xFF0F3460);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: c1),
          // Ambient glowing sphere 1 (top-left)
          Positioned(
            top: -60,
            left: -40,
            width: 320,
            height: 320,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    c3.withValues(alpha: isDark ? 0.65 : 0.45),
                    c3.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // Ambient glowing sphere 2 (bottom-right)
          Positioned(
            bottom: -40,
            right: -60,
            width: 340,
            height: 340,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    c2.withValues(alpha: isDark ? 0.70 : 0.40),
                    c2.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // Ambient center warmth & vignette
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: isDark ? 0.10 : 0.04),
                    Colors.black.withValues(alpha: isDark ? 0.45 : 0.20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [child] with BoxFit.contain; when the image doesn't fill the square,
/// a blurred copy of the cover is drawn behind it to fill the empty sides.
/// Set [enabled] to false to skip the blur and just render [child] directly.
class BlurPaddedCover extends StatelessWidget {
  final Widget child;
  final Widget blurChild;
  final bool enabled;
  const BlurPaddedCover({super.key, required this.child, required this.blurChild, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Blurred background fill
        SizedBox.expand(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24, tileMode: TileMode.clamp),
            child: blurChild,
          ),
        ),
        // Darkening scrim so the foreground cover pops
        Container(color: Colors.black.withValues(alpha: 0.15)),
        // Actual cover, contained (no crop)
        SizedBox.expand(child: child),
      ],
    );
  }
}

// ─── DOWNLOAD BUTTON WITH FILL BAR (wide card style) ────────

class DownloadWideButton extends StatefulWidget {
  final String itemId;
  final String? coverUrl;
  final String title;
  final String? author;
  final Color accent;
  const DownloadWideButton({super.key, required this.itemId, this.coverUrl, required this.title, this.author, required this.accent});
  @override State<DownloadWideButton> createState() => _DownloadWideButtonState();
}

class _DownloadWideButtonState extends State<DownloadWideButton> {
  final _dl = DownloadService();

  @override void initState() { super.initState(); _dl.addListener(_rebuild); }
  @override void dispose() { _dl.removeListener(_rebuild); super.dispose(); }
  void _rebuild() { if (mounted) setState(() {}); }

  @override Widget build(BuildContext context) {
    final downloading = _dl.isDownloading(widget.itemId);
    final downloaded = _dl.isDownloaded(widget.itemId);
    final progress = _dl.downloadProgress(widget.itemId);
    final l = AppLocalizations.of(context)!;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dlGreen = isDark ? Colors.greenAccent.withValues(alpha: 0.7) : Colors.green.shade700;
    final IconData icon;
    final String label;
    final Color color;
    if (downloaded) {
      icon = Icons.download_done_rounded;
      label = l.saved;
      color = dlGreen;
    } else if (downloading) {
      icon = Icons.downloading_rounded;
      label = '${(progress * 100).toStringAsFixed(0)}%';
      color = widget.accent;
    } else {
      icon = Icons.download_outlined;
      label = l.download;
      color = Theme.of(context).colorScheme.onSurfaceVariant;
    }

    return GestureDetector(
      onTap: () => _handleTap(context),
      child: Container(
        height: 36,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: downloaded ? dlGreen.withValues(alpha: 0.06) : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: downloaded ? dlGreen.withValues(alpha: 0.15) : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08)),
        ),
        child: Stack(children: [
          if (downloading)
            FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          Center(child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          )),
        ]),
      ),
    );
  }

  void _handleTap(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final api = auth.apiService;
    if (api == null) return;
    final l = AppLocalizations.of(context)!;
    if (_dl.isDownloaded(widget.itemId)) {
      final onPhone = await _dl.onPhone(widget.itemId);
      if (!context.mounted) return;
      if (onPhone.audio && onPhone.ebookBytes != null && !onPhone.fromEbook) {
        await _pickWhatToRemove(context, onPhone);
        return;
      }
      showDialog(context: context, builder: (ctx) => AlertDialog(
        title: Text(l.removeDownloadQuestion),
        content: Text(l.removeDownloadContent),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          TextButton(onPressed: () async {
            Navigator.pop(ctx);
            // A narrated EPUB's text and the audio taken out of it go together.
            if (onPhone.fromEbook) await _dl.deleteEbookCopy(widget.itemId);
            await _dl.deleteDownload(widget.itemId, byUser: true);
            if (!context.mounted) return;
            showOverlayToast(context, l.downloadRemoved, icon: Icons.delete_outline_rounded);
          },
            child: Text(l.remove, style: const TextStyle(color: Colors.redAccent))),
        ],
      ));
    } else if (_dl.isDownloading(widget.itemId)) {
      _dl.cancelDownload(widget.itemId);
    } else {
      final error = await _dl.downloadItem(api: api, itemId: widget.itemId, title: widget.title, author: widget.author, coverUrl: widget.coverUrl, libraryId: context.read<LibraryProvider>().selectedLibraryId);
      if (error != null && context.mounted) {
        showOverlayToast(context, error, icon: Icons.error_outline_rounded);
      }
    }
  }

  /// Both the audiobook and its ebook are on the phone: remove either or
  /// both, everything picked to start with.
  Future<void> _pickWhatToRemove(
      BuildContext context, ({bool audio, int? audioBytes, int? ebookBytes, bool fromEbook}) onPhone) async {
    final l = AppLocalizations.of(context)!;
    String size(int? bytes) {
      if (bytes == null) return '';
      if (bytes < 1048576) return '${(bytes / 1024).ceil()} KB';
      if (bytes < 1073741824) return '${(bytes / 1048576).toStringAsFixed(1)} MB';
      return '${(bytes / 1073741824).toStringAsFixed(2)} GB';
    }

    var audio = true, ebook = true;
    final remove = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(l.removeDownloadQuestion),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.removeWhichDownload),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: audio,
              onChanged: (v) => setDialog(() => audio = v ?? false),
              title: Text(l.fileInfoAudio),
              subtitle: onPhone.audioBytes == null ? null : Text(size(onPhone.audioBytes)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: ebook,
              onChanged: (v) => setDialog(() => ebook = v ?? false),
              title: Text(l.fileInfoEbook),
              subtitle: Text(size(onPhone.ebookBytes)),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            TextButton(
              onPressed: audio || ebook ? () => Navigator.pop(ctx, true) : null,
              child: Text(l.remove, style: TextStyle(color: audio || ebook ? Colors.redAccent : null)),
            ),
          ],
        ),
      ),
    );
    if (remove != true || !context.mounted) return;
    if (audio && ebook) {
      await _dl.deleteEbookCopy(widget.itemId);
      await _dl.deleteDownload(widget.itemId, byUser: true);
    } else if (audio) {
      await _dl.deleteAudioKeepEbook(widget.itemId);
    } else {
      await _dl.deleteEbookCopy(widget.itemId);
    }
    if (!context.mounted) return;
    showOverlayToast(context, audio ? l.downloadRemoved : l.ebookRemovedOffline,
        icon: Icons.delete_outline_rounded);
  }
}

// ─── ABSORBING WAVE ANIMATION ────────────────────────────────

class AbsorbingWave extends StatefulWidget {
  final Color color;
  const AbsorbingWave({super.key, required this.color});
  @override State<AbsorbingWave> createState() => _AbsorbingWaveState();
}

class _AbsorbingWaveState extends State<AbsorbingWave> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return CustomPaint(
          size: const Size(24, 24),
          painter: _WavePainter(phase: _ctrl.value, color: widget.color),
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  final double phase;
  final Color color;
  _WavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final midY = size.height / 2;
    final path = Path();
    final waveLength = size.width;
    path.moveTo(0, midY);
    for (double x = 0; x <= size.width; x += 0.5) {
      final y = midY + 6 * math.sin((x / waveLength * 2 * math.pi) + (phase * 2 * math.pi));
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.phase != phase;
}
