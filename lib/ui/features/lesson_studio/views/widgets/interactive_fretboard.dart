/// Custom-painted 22-fret vintage Stratocaster fretboard synchronized to the
/// live Hendrix performance video and scrolling tablature.
///
/// Renders:
/// - Authentic 6-string gauge, rosewood grain, pearl inlays, and bone nut
/// - Active neck-position spotlight and optional scale ghost overlay
/// - Upcoming "read-ahead" ghost note rings
/// - Color-coded active notes (Thumb-over bass, bends, slides, H/P, harmonics)
/// - Expressive vector overlays for bends, slides, and slurs
/// - Tap-to-audition on any fret/string position
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/playback_state.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

class InteractiveFretboard extends StatelessWidget {
  const InteractiveFretboard({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  static const int totalFrets = 22;
  static const List<String> _ebTuningLabels = [
    'eb',
    'Bb',
    'Gb',
    'Db',
    'Ab',
    'Eb',
  ];
  static const List<String> _stdTuningLabels = ['e', 'B', 'G', 'D', 'A', 'E'];

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final event = viewModel.activeEvent;
    final upcoming = viewModel.upcomingEvent;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: StudioColors.console,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioColors.consoleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Fretboard Header & Mode Controls
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.piano_rounded,
                    size: 15,
                    color: StudioColors.amberGold,
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'SYNCED STRATOCASTER FRETBOARD',
                    style: TextStyle(
                      color: StudioColors.ivory,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: StudioColors.amberGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${event.chordSymbol} • ${event.scaleName}',
                      style: const TextStyle(
                        color: StudioColors.amberGlow,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              // Label mode + Ghost toggles
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FretModePill(
                    label: 'Fingers',
                    selected: state.fretLabelMode == FretLabelMode.finger,
                    onTap: () =>
                        viewModel.setFretLabelMode(FretLabelMode.finger),
                  ),
                  _FretModePill(
                    label: 'Intervals',
                    selected: state.fretLabelMode == FretLabelMode.interval,
                    onTap: () =>
                        viewModel.setFretLabelMode(FretLabelMode.interval),
                  ),
                  _FretModePill(
                    label: state.useConcertPitchLabels
                        ? 'Eb Notes'
                        : 'Rel Notes',
                    selected:
                        state.fretLabelMode == FretLabelMode.concertNote ||
                        state.fretLabelMode == FretLabelMode.relativeNote,
                    onTap: () => viewModel.setFretLabelMode(
                      state.useConcertPitchLabels
                          ? FretLabelMode.concertNote
                          : FretLabelMode.relativeNote,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _FretTogglePill(
                    label: 'Scale Map',
                    active: state.showScaleGhost,
                    accent: StudioColors.harmonicViolet,
                    onTap: viewModel.toggleScaleGhost,
                  ),
                  _FretTogglePill(
                    label: 'Next Ghost',
                    active: state.showUpcomingGhost,
                    accent: StudioColors.valveCyan,
                    onTap: viewModel.toggleUpcomingGhost,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Interactive Fretboard Canvas (horizontally scrollable on narrow screens)
          LayoutBuilder(
            builder: (context, constraints) {
              final boardWidth = math.max(constraints.maxWidth, 880.0);
              final board = GestureDetector(
                onTapUp: (details) => _handleFretboardTap(
                  details.localPosition,
                  Size(boardWidth, 162),
                ),
                child: SizedBox(
                  width: boardWidth,
                  height: 162,
                  child: CustomPaint(
                    painter: _StratFretboardPainter(
                      event: event,
                      upcomingEvent: state.showUpcomingGhost ? upcoming : null,
                      showScaleGhost: state.showScaleGhost,
                      labelMode: state.fretLabelMode,
                      useConcertPitchLabels: state.useConcertPitchLabels,
                      stringLabels: state.useConcertPitchLabels
                          ? _ebTuningLabels
                          : _stdTuningLabels,
                    ),
                  ),
                ),
              );

              if (constraints.maxWidth < 880) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: board,
                );
              }
              return board;
            },
          ),

          const SizedBox(height: 6),

          // Compact Legend Strip
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: const [
              _LegendDot(
                color: StudioColors.overdriveCrimson,
                label: 'Thumb Bass (T) / Bends',
              ),
              _LegendDot(
                color: StudioColors.valveCyan,
                label: 'Hammer-On / Pull-Off',
              ),
              _LegendDot(
                color: StudioColors.amberGlow,
                label: 'Slides & Triad Notes',
              ),
              _LegendDot(
                color: StudioColors.harmonicViolet,
                label: '12th-Fret Harmonics',
              ),
              _LegendDot(
                color: StudioColors.emeraldPocket,
                label: 'Strat Vibrato',
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleFretboardTap(Offset pos, Size size) {
    const leftPad = 42.0;
    const rightPad = 14.0;
    const topPad = 18.0;
    const bottomPad = 24.0;

    final neckW = size.width - leftPad - rightPad;
    final neckH = size.height - topPad - bottomPad;

    if (pos.dy < topPad - 10 || pos.dy > size.height - bottomPad + 10) return;

    final stringSpacing = neckH / 5;
    final stringIdx = ((pos.dy - topPad) / stringSpacing).round().clamp(0, 5);
    final stringNumber = stringIdx + 1;

    final fretWidth = neckW / totalFrets;
    final fret = pos.dx < leftPad
        ? 0
        : (((pos.dx - leftPad) / fretWidth).floor() + 1).clamp(1, totalFrets);

    viewModel.auditionNote(GuitarNote(stringNumber: stringNumber, fret: fret));
  }
}

class _StratFretboardPainter extends CustomPainter {
  _StratFretboardPainter({
    required this.event,
    required this.upcomingEvent,
    required this.showScaleGhost,
    required this.labelMode,
    required this.useConcertPitchLabels,
    required this.stringLabels,
  });

  final TabEvent event;
  final TabEvent? upcomingEvent;
  final bool showScaleGhost;
  final FretLabelMode labelMode;
  final bool useConcertPitchLabels;
  final List<String> stringLabels;

  static const int totalFrets = InteractiveFretboard.totalFrets;
  static const List<int> _singleInlays = [3, 5, 7, 9, 15, 17, 19, 21];
  static const List<int> _stdOpenPitchClass = [4, 11, 7, 2, 9, 4];

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 42.0;
    const rightPad = 14.0;
    const topPad = 18.0;
    const bottomPad = 24.0;

    final neckRect = Rect.fromLTWH(
      leftPad,
      topPad,
      size.width - leftPad - rightPad,
      size.height - topPad - bottomPad,
    );
    final fretW = neckRect.width / totalFrets;
    final stringSpacing = neckRect.height / 5;

    // 1. Vintage dark rosewood fretboard body
    final woodPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          StudioColors.rosewoodDark,
          StudioColors.rosewoodMid,
          StudioColors.rosewoodDark,
        ],
      ).createShader(neckRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(neckRect, const Radius.circular(6)),
      woodPaint,
    );

    // 2. Active neck-position spotlight glow
    final (minFret, maxFret) = event.neckPositionSpan;
    if (maxFret > 0) {
      final spanLeft = neckRect.left + math.max(0, minFret - 1) * fretW;
      final spanRight =
          neckRect.left + math.min(totalFrets, maxFret + 1) * fretW;
      final spotlightRect = Rect.fromLTRB(
        spanLeft,
        neckRect.top,
        spanRight,
        neckRect.bottom,
      );
      final spotPaint = Paint()
        ..color = StudioColors.amberGold.withValues(alpha: 0.09);
      canvas.drawRect(spotlightRect, spotPaint);
    }

    // 3. Bone Nut
    final nutPaint = Paint()
      ..color = StudioColors.nutBone
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(
      Offset(neckRect.left, neckRect.top),
      Offset(neckRect.left, neckRect.bottom),
      nutPaint,
    );

    // 4. Fret Wires + Fret Numbers + Mother-of-Pearl Inlays
    final wirePaint = Paint()
      ..color = StudioColors.fretWire.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    final inlayPaint = Paint()..color = StudioColors.inlayPearl;

    for (var f = 1; f <= totalFrets; f++) {
      final x = neckRect.left + f * fretW;
      canvas.drawLine(
        Offset(x, neckRect.top),
        Offset(x, neckRect.bottom),
        wirePaint,
      );

      final centerX = x - fretW / 2;
      if (_singleInlays.contains(f)) {
        canvas.drawCircle(Offset(centerX, neckRect.center.dy), 5.0, inlayPaint);
      } else if (f == 12) {
        canvas.drawCircle(
          Offset(centerX, neckRect.top + stringSpacing * 1.5),
          5.0,
          inlayPaint,
        );
        canvas.drawCircle(
          Offset(centerX, neckRect.top + stringSpacing * 3.5),
          5.0,
          inlayPaint,
        );
      }

      // Fret numbers along bottom rail
      final isLandmark = _singleInlays.contains(f) || f == 12 || f == 1;
      _drawText(
        canvas,
        '$f',
        Offset(centerX, neckRect.bottom + 12),
        color: isLandmark ? StudioColors.parchment : StudioColors.mutedSlate,
        fontSize: isLandmark ? 10 : 9,
        fontWeight: isLandmark ? FontWeight.w700 : FontWeight.w400,
      );
    }

    // 5. Six Gauged Strings + Left-Side Tuning Labels
    final activeStringSet = event.notes.map((n) => n.stringNumber).toSet();
    for (var s = 0; s < 6; s++) {
      final y = neckRect.top + s * stringSpacing;
      final stringNum = s + 1;
      final isStruck = activeStringSet.contains(stringNum);
      final gauge = 0.8 + s * 0.34;

      final stringPaint = Paint()
        ..color = isStruck
            ? StudioColors.amberGlow.withValues(alpha: 0.85)
            : StudioColors.ivory.withValues(alpha: 0.32)
        ..strokeWidth = isStruck ? gauge + 0.6 : gauge;

      canvas.drawLine(
        Offset(neckRect.left - 4, y),
        Offset(neckRect.right, y),
        stringPaint,
      );

      // Tuning label on far left
      _drawText(
        canvas,
        stringLabels[s],
        Offset(16, y),
        color: isStruck ? StudioColors.amberGlow : StudioColors.parchment,
        fontSize: 11,
        fontWeight: isStruck ? FontWeight.w800 : FontWeight.w600,
        mono: true,
      );
    }

    // 6. Optional Active Scale Ghost Map
    if (showScaleGhost) {
      final scaleSet = event.scalePitchClasses.toSet();
      final ghostPaint = Paint()
        ..color = StudioColors.harmonicViolet.withValues(alpha: 0.24);
      final rootGhostPaint = Paint()
        ..color = StudioColors.amberGold.withValues(alpha: 0.26);

      for (var s = 0; s < 6; s++) {
        final y = neckRect.top + s * stringSpacing;
        for (var f = 1; f <= totalFrets; f++) {
          final pc = (_stdOpenPitchClass[s] + f) % 12;
          if (!scaleSet.contains(pc)) continue;
          final x = _fretCenterX(neckRect, fretW, f);
          final isE = pc == 4;
          canvas.drawCircle(
            Offset(x, y),
            isE ? 4.4 : 3.2,
            isE ? rootGhostPaint : ghostPaint,
          );
        }
      }
    }

    // 7. Upcoming "Read-Ahead" Ghost Notes
    if (upcomingEvent != null) {
      final upcomingPaint = Paint()
        ..color = StudioColors.valveCyan.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      for (final n in upcomingEvent!.notes) {
        if (n.technique == GuitarTechnique.deadMute) continue;
        final cx = _fretCenterX(neckRect, fretW, n.fret);
        final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
        canvas.drawCircle(Offset(cx, cy), 9.5, upcomingPaint);
      }
    }

    // 8. Articulation Vector Trails (Slides, Hammer-Ons, Pull-Offs, Bends)
    for (final n in event.notes) {
      final startX = _fretCenterX(neckRect, fretW, n.fret);
      final startY = neckRect.top + (n.stringNumber - 1) * stringSpacing;
      final color = StudioColors.techniqueColor(
        n.technique,
        isAccent: n.isAccent,
      );

      if (n.targetFret != null &&
          (n.technique == GuitarTechnique.hammerOn ||
              n.technique == GuitarTechnique.pullOff ||
              n.technique == GuitarTechnique.slideUp ||
              n.technique == GuitarTechnique.slideDown)) {
        final destX = _fretCenterX(neckRect, fretW, n.targetFret!);
        final arcPaint = Paint()
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

        if (n.technique == GuitarTechnique.hammerOn ||
            n.technique == GuitarTechnique.pullOff) {
          final path = Path()
            ..moveTo(startX, startY - 9)
            ..quadraticBezierTo(
              (startX + destX) / 2,
              startY - 22,
              destX,
              startY - 9,
            );
          canvas.drawPath(path, arcPaint);
          _drawText(
            canvas,
            n.technique == GuitarTechnique.hammerOn ? 'H' : 'P',
            Offset((startX + destX) / 2, startY - 22),
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          );
        } else {
          canvas.drawLine(
            Offset(startX, startY),
            Offset(destX, startY),
            arcPaint,
          );
        }

        // Destination target ring
        canvas.drawCircle(
          Offset(destX, startY),
          7.5,
          Paint()
            ..color = color.withValues(alpha: 0.28)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          Offset(destX, startY),
          7.5,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      if (n.technique == GuitarTechnique.bendHalf ||
          n.technique == GuitarTechnique.bendFull ||
          n.technique == GuitarTechnique.bendOneHalf ||
          n.technique == GuitarTechnique.preBendRelease) {
        final bendPaint = Paint()
          ..color = StudioColors.overdriveCrimson
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        final bendTopY = math.max(6.0, startY - 22.0);
        final path = Path()
          ..moveTo(startX + 6, startY - 6)
          ..quadraticBezierTo(startX + 14, startY - 12, startX + 12, bendTopY);
        canvas.drawPath(path, bendPaint);

        // Arrowhead
        canvas.drawLine(
          Offset(startX + 12, bendTopY),
          Offset(startX + 8, bendTopY + 5),
          bendPaint,
        );
        canvas.drawLine(
          Offset(startX + 12, bendTopY),
          Offset(startX + 16, bendTopY + 5),
          bendPaint,
        );

        final bendBadge = switch (n.technique) {
          GuitarTechnique.bendHalf => '½',
          GuitarTechnique.bendFull => 'FULL',
          GuitarTechnique.bendOneHalf => '1½',
          GuitarTechnique.preBendRelease => 'REL',
          _ => '',
        };
        _drawText(
          canvas,
          bendBadge,
          Offset(startX + 25, bendTopY + 3),
          color: StudioColors.overdriveCrimson,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
        );
      }
    }

    // 9. Active Note Nodes (Rendered on top for razor-sharp clarity)
    for (final n in event.notes) {
      final cx = _fretCenterX(neckRect, fretW, n.fret);
      final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
      final color = StudioColors.techniqueColor(
        n.technique,
        isAccent: n.isAccent,
      );

      // Soft ambient glow
      canvas.drawCircle(
        Offset(cx, cy),
        14.0,
        Paint()
          ..color = color.withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      if (n.technique == GuitarTechnique.harmonic) {
        // Diamond node for 12th-fret natural harmonics
        final diamond = Path()
          ..moveTo(cx, cy - 11)
          ..lineTo(cx + 11, cy)
          ..lineTo(cx, cy + 11)
          ..lineTo(cx - 11, cy)
          ..close();
        canvas.drawPath(diamond, Paint()..color = color);
        canvas.drawPath(
          diamond,
          Paint()
            ..color = StudioColors.ivory
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      } else {
        canvas.drawCircle(Offset(cx, cy), 10.5, Paint()..color = color);
        canvas.drawCircle(
          Offset(cx, cy),
          10.5,
          Paint()
            ..color = StudioColors.obsidian
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      // Note interior label (Finger / Interval / Note Name)
      final innerText = _nodeLabelFor(n);
      _drawText(
        canvas,
        innerText,
        Offset(cx, cy),
        color: StudioColors.obsidian,
        fontSize: innerText.length > 2 ? 8.5 : 10,
        fontWeight: FontWeight.w900,
        mono: true,
      );

      // Special "THUMB OVER" badge along bottom rail for Hendrix's 6th-string T grip
      if (n.finger == FretFinger.thumb && n.stringNumber == 6) {
        _drawText(
          canvas,
          'THUMB',
          Offset(cx, neckRect.bottom + 21),
          color: StudioColors.overdriveCrimson,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        );
      }
    }

    // Fretboard border frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(neckRect, const Radius.circular(6)),
      Paint()
        ..color = StudioColors.consoleBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  String _nodeLabelFor(GuitarNote n) {
    if (n.technique == GuitarTechnique.deadMute ||
        n.technique == GuitarTechnique.rake) {
      return 'X';
    }
    return switch (labelMode) {
      FretLabelMode.finger => n.fingerBadge,
      FretLabelMode.interval => n.intervalLabel ?? n.fingerBadge,
      FretLabelMode.concertNote => n.concertNoteName,
      FretLabelMode.relativeNote =>
        useConcertPitchLabels ? n.concertNoteName : n.relativeNoteName,
    };
  }

  double _fretCenterX(Rect neckRect, double fretW, int fret) {
    if (fret <= 0) return neckRect.left - 8;
    return neckRect.left + (fret - 0.5) * fretW;
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    bool mono = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: mono ? StudioTheme.monoFamily : null,
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _StratFretboardPainter oldDelegate) {
    return oldDelegate.event.id != event.id ||
        oldDelegate.upcomingEvent?.id != upcomingEvent?.id ||
        oldDelegate.showScaleGhost != showScaleGhost ||
        oldDelegate.labelMode != labelMode ||
        oldDelegate.useConcertPitchLabels != useConcertPitchLabels;
  }
}

class _FretModePill extends StatelessWidget {
  const _FretModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? StudioColors.amberGold.withValues(alpha: 0.2)
              : StudioColors.consoleRaised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? StudioColors.amberGold
                : StudioColors.consoleBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? StudioColors.amberGlow : StudioColors.parchment,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _FretTogglePill extends StatelessWidget {
  const _FretTogglePill({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(alpha: 0.16)
              : StudioColors.consoleRaised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? accent.withValues(alpha: 0.7)
                : StudioColors.consoleBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? accent : StudioColors.mutedSlate,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: StudioColors.parchment, fontSize: 10.5),
        ),
      ],
    );
  }
}
