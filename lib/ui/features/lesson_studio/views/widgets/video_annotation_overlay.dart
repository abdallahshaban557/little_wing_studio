/// Broadcast-quality transparent editorial annotations overlaid directly on the
/// live Hendrix performance video frame, synced note-by-note with the fretboard
/// and tablature.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/pitch_intonation_ribbon.dart';

class VideoAnnotationOverlay extends StatelessWidget {
  const VideoAnnotationOverlay({
    super.key,
    required this.event,
    required this.eventProgress,
    required this.useConcertPitchLabels,
  });

  final TabEvent event;
  final double eventProgress;
  final bool useConcertPitchLabels;

  @override
  Widget build(BuildContext context) {
    final accent = StudioColors.categoryColor(event.callout.category);

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final isCompact = w < 540;

          final anchorLeft = (event.callout.anchorX * w).clamp(
            24.0,
            (w - 190).clamp(24.0, w),
          );
          final anchorTop = (event.callout.anchorY * h).clamp(
            56.0,
            (h - 135).clamp(56.0, h),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              // Subtle top & bottom vignettes so annotations always stay crisp
              // over bright concert footage without obscuring Hendrix.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.22, 0.68, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.62),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.80),
                    ],
                  ),
                ),
              ),

              // TOP-LEFT: Live Chord, Harmonic Function & Bar/Beat HUD
              Positioned(
                top: 12,
                left: 14,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    key: ValueKey('${event.chordSymbol}_${event.measure}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: StudioColors.obsidian.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accent.withValues(alpha: 0.55)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              event.chordSymbol,
                              style: TextStyle(
                                color: accent,
                                fontSize: isCompact ? 18 : 22,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              event.harmonicFunction,
                              style: const TextStyle(
                                color: StudioColors.ivory,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 1,
                          height: 28,
                          color: StudioColors.consoleBorder,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'BAR ${event.measure.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontFamily: StudioTheme.monoFamily,
                                color: StudioColors.amberGlow,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'BEAT ${event.beat.toStringAsFixed(1)}',
                              style: const TextStyle(
                                fontFamily: StudioTheme.monoFamily,
                                color: StudioColors.parchment,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // TOP-RIGHT: Pickup, Volume & Dynamic Telemetry Pills
              if (!isCompact)
                Positioned(
                  top: 12,
                  right: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TelemetryPill(
                        icon: Icons.bolt_rounded,
                        text: event.telemetry.pickupPosition,
                        color: StudioColors.harmonicViolet,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _TelemetryPill(
                            icon: Icons.pan_tool_alt_rounded,
                            text: event.telemetry.leftHandGrip,
                            color: StudioColors.amberGold,
                          ),
                          const SizedBox(width: 6),
                          _TelemetryPill(
                            icon: Icons.speed_rounded,
                            text: event.telemetry.dynamicMarking,
                            color: StudioColors.overdriveCrimson,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              // FLOATING FOCAL RETICLE + POINTER BADGE ON STAGE
              if (!isCompact && event.callout.pointerLabel != null)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  left: anchorLeft,
                  top: anchorTop,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Concentric target ring
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.22),
                          border: Border.all(color: accent, width: 1.6),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.45),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 18,
                        height: 1.4,
                        color: accent.withValues(alpha: 0.8),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: StudioColors.obsidian.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Text(
                          event.callout.pointerLabel!,
                          style: TextStyle(
                            color: accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // LOWER-THIRD: Elegant Masterclass Editorial Annotation Card
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    key: ValueKey(event.id),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    decoration: BoxDecoration(
                      color: StudioColors.obsidian.withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                event.callout.categoryLabel,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                event.callout.headline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: StudioColors.ivory,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (event.lyricCue != null && !isCompact) ...[
                              const SizedBox(width: 10),
                              Text(
                                event.lyricCue!,
                                style: const TextStyle(
                                  color: StudioColors.amberGlow,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                event.callout.detail,
                                maxLines: isCompact ? 2 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: StudioColors.parchment,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            if (!isCompact) ...[
                              const SizedBox(width: 12),
                              PitchIntonationRibbon(
                                note: event.primaryExpressiveNote,
                                eventProgress: eventProgress,
                                compact: true,
                              ),
                              const SizedBox(width: 8),
                              // Active note pitch chips
                              Wrap(
                                spacing: 4,
                                children: event.notes.take(4).map((n) {
                                  final noteLabel = useConcertPitchLabels
                                      ? n.concertNoteName
                                      : n.relativeNoteName;
                                  final chipColor = StudioColors.techniqueColor(
                                    n.technique,
                                    isAccent: n.isAccent,
                                  );
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: chipColor.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: chipColor.withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Text(
                                      '${n.fingerBadge}:$noteLabel',
                                      style: TextStyle(
                                        fontFamily: StudioTheme.monoFamily,
                                        color: chipColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 7),
                        // Smooth micro beat progress bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: eventProgress,
                            minHeight: 2.5,
                            backgroundColor: StudioColors.consoleBorder,
                            valueColor: AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TelemetryPill extends StatelessWidget {
  const _TelemetryPill({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: StudioColors.obsidian.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: StudioColors.ivory,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
