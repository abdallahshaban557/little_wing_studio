/// Custom-painted 22-fret vintage Stratocaster fretboard synchronized to the
/// live Hendrix performance video and scrolling tablature.
///
/// Renders:
/// - Authentic 6-string gauge, rosewood grain, pearl inlays, and bone nut
/// - Active neck-position spotlight and optional scale ghost overlay
/// - Sustained bass/pedal ring indicators ("HOLD") for thumb-over voicings
/// - Upcoming "read-ahead" ghost note rings
/// - Live animated articulation pulses for hammer-ons, pull-offs, slides, and bends
/// - Cross-widget highlight halo when auditioning individual notes
library;

import 'dart:math' as math;

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/playback_state.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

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

          // Interactive Fretboard Canvas
          LayoutBuilder(
            builder: (context, constraints) {
              final boardWidth = math.max(constraints.maxWidth, 880.0);
              final board = GestureDetector(
                onTapUp: (details) => _handleFretboardTap(
                  details.localPosition,
                  Size(boardWidth, 166),
                ),
                child: SizedBox(
                  width: boardWidth,
                  height: 166,
                  child: CustomPaint(
                    painter: _StratFretboardPainter(
                      event: event,
                      previousEvent: viewModel.previousEvent,
                      upcomingEvent: state.showUpcomingGhost ? upcoming : null,
                      recentTrail: viewModel.recentTrailEvents,
                      eventProgress: viewModel.activeEventProgress,
                      isPlaying: state.isPlaying,
                      highlightedNote: viewModel.highlightedNote,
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
          const Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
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
                label: 'Slides, Triad & Ringing Hold',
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
    const topPad = 20.0;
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
    required this.previousEvent,
    required this.upcomingEvent,
    required this.recentTrail,
    required this.eventProgress,
    required this.isPlaying,
    required this.highlightedNote,
    required this.showScaleGhost,
    required this.labelMode,
    required this.useConcertPitchLabels,
    required this.stringLabels,
  });

  final TabEvent event;
  final TabEvent? previousEvent;
  final TabEvent? upcomingEvent;
  final List<TabEvent> recentTrail;
  final double eventProgress;
  final bool isPlaying;
  final GuitarNote? highlightedNote;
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
    const topPad = 20.0;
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
      canvas.drawRect(
        spotlightRect,
        Paint()..color = StudioColors.amberGold.withValues(alpha: 0.09),
      );
    }

    // 3. Bone Nut
    canvas.drawLine(
      Offset(neckRect.left, neckRect.top),
      Offset(neckRect.left, neckRect.bottom),
      Paint()
        ..color = StudioColors.nutBone
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.butt,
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
    final sustainedStringSet = event.sustainedNotes
        .map((n) => n.stringNumber)
        .toSet();
    for (var s = 0; s < 6; s++) {
      final y = neckRect.top + s * stringSpacing;
      final stringNum = s + 1;
      final isStruck = activeStringSet.contains(stringNum);
      final isSustained = sustainedStringSet.contains(stringNum);
      final gauge = 0.8 + s * 0.34;

      final stringPaint = Paint()
        ..color = isStruck
            ? StudioColors.amberGlow.withValues(alpha: 0.9)
            : isSustained
            ? StudioColors.amberGold.withValues(alpha: 0.55)
            : StudioColors.ivory.withValues(alpha: 0.32)
        ..strokeWidth = isStruck ? gauge + 0.7 : gauge;

      if (isStruck && isPlaying && eventProgress < 0.72) {
        // Live damped string vibration on the exact plucked string(s)
        final vibAmp = (1.0 - eventProgress / 0.72) * 2.4;
        final vibPath = Path()..moveTo(neckRect.left - 4, y);
        const segs = 28;
        final spanW = neckRect.right - (neckRect.left - 4);
        for (var k = 1; k <= segs; k++) {
          final frac = k / segs;
          final x = (neckRect.left - 4) + spanW * frac;
          final env = math.sin(frac * math.pi);
          final wave = math.sin(frac * math.pi * 6 + eventProgress * 28.0);
          vibPath.lineTo(x, y + env * wave * vibAmp);
        }
        canvas.drawPath(vibPath, stringPaint..style = PaintingStyle.stroke);
      } else {
        canvas.drawLine(
          Offset(neckRect.left - 4, y),
          Offset(neckRect.right, y),
          stringPaint,
        );
      }

      _drawText(
        canvas,
        stringLabels[s],
        Offset(16, y),
        color: isStruck
            ? StudioColors.amberGlow
            : isSustained
            ? StudioColors.amberGold
            : StudioColors.parchment,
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
        ..color = StudioColors.amberGold.withValues(alpha: 0.28);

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
        ..color = StudioColors.valveCyan.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;

      for (final n in upcomingEvent!.notes) {
        if (n.technique == GuitarTechnique.deadMute ||
            n.technique == GuitarTechnique.rake) {
          continue;
        }
        final cx = _fretCenterX(neckRect, fretW, n.fret);
        final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
        canvas.drawCircle(Offset(cx, cy), 9.5, upcomingPaint);
      }
    }

    // 7b. Decaying Comet Trail of Recent Single Notes (shows rapid melodic motion)
    for (var i = 0; i < recentTrail.length; i++) {
      final trailAlpha = i == 0 ? 0.30 : 0.14;
      final trailRadius = i == 0 ? 8.5 : 7.0;
      for (final n in recentTrail[i].notes) {
        final cx = _fretCenterX(neckRect, fretW, n.fret);
        final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
        final color = StudioColors.techniqueColor(
          n.technique,
          isAccent: n.isAccent,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          trailRadius,
          Paint()..color = color.withValues(alpha: trailAlpha * 0.65),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          trailRadius,
          Paint()
            ..color = color.withValues(alpha: trailAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }

    // 8. Sustained Ringing Bass / Held Left-Hand Chord Fingers ("HOLD")
    for (final sNote in event.sustainedNotes) {
      if (activeStringSet.contains(sNote.stringNumber)) continue;
      final cx = _fretCenterX(neckRect, fretW, sNote.fret);
      final cy = neckRect.top + (sNote.stringNumber - 1) * stringSpacing;
      final isBassHold = sNote.stringNumber >= 5;
      final holdColor = sNote.finger == FretFinger.thumb
          ? StudioColors.overdriveCrimson
          : StudioColors.amberGold;

      canvas.drawCircle(
        Offset(cx, cy),
        isBassHold ? 10.0 : 8.2,
        Paint()..color = holdColor.withValues(alpha: isBassHold ? 0.22 : 0.11),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        isBassHold ? 10.0 : 8.2,
        Paint()
          ..color = holdColor.withValues(alpha: isBassHold ? 0.80 : 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isBassHold ? 1.5 : 1.1,
      );
      _drawText(
        canvas,
        _nodeLabelFor(sNote),
        Offset(cx, cy),
        color: holdColor.withValues(alpha: isBassHold ? 0.92 : 0.65),
        fontSize: isBassHold ? 9.5 : 8.0,
        fontWeight: FontWeight.w700,
        mono: true,
      );
      if (sNote.stringNumber == 6) {
        _drawText(
          canvas,
          'HOLD',
          Offset(cx, neckRect.bottom + 21),
          color: holdColor.withValues(alpha: 0.85),
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        );
      }
    }

    // 9a. Cross-Event Connected Slur / Slide Motion (from previousEvent -> activeEvent)
    // When consecutive single-note events represent a hammer-on, pull-off, or
    // slide on the same string, draw the live arc directly from the origin fret
    // to the freshly attacked fret so the guitarist sees the exact finger travel.
    if (event.linkedFromPrevious && previousEvent != null) {
      final prevByString = {
        for (final pn in previousEvent!.notes) pn.stringNumber: pn,
      };
      final linkPhase = isPlaying
          ? (eventProgress / 0.50).clamp(0.0, 1.0)
          : 1.0;

      for (final n in event.notes) {
        final prevN = prevByString[n.stringNumber];
        if (prevN == null || prevN.fret == n.fret) continue;

        final fromX = _fretCenterX(neckRect, fretW, prevN.fret);
        final toX = _fretCenterX(neckRect, fretW, n.fret);
        final y = neckRect.top + (n.stringNumber - 1) * stringSpacing;
        final color = StudioColors.techniqueColor(
          n.technique,
          isAccent: n.isAccent,
        );
        final isSlide =
            n.technique == GuitarTechnique.slideUp ||
            n.technique == GuitarTechnique.slideDown ||
            n.technique == GuitarTechnique.graceSlideIn;

        // Subtle origin-fret anchor ring
        canvas.drawCircle(
          Offset(fromX, y),
          7.5,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );

        final arcPaint = Paint()
          ..color = color.withValues(alpha: 0.90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;

        Offset beadPos;
        if (isSlide) {
          canvas.drawLine(Offset(fromX, y), Offset(toX, y), arcPaint);
          beadPos = Offset(fromX + (toX - fromX) * linkPhase, y);
        } else {
          final ctrlX = (fromX + toX) / 2;
          final ctrlY = y - 22;
          final path = Path()
            ..moveTo(fromX, y - 8)
            ..quadraticBezierTo(ctrlX, ctrlY, toX, y - 8);
          canvas.drawPath(path, arcPaint);
          final slurBadge = n.fret > prevN.fret ? 'H' : 'P';
          _drawText(
            canvas,
            slurBadge,
            Offset(ctrlX, ctrlY - 3),
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          );
          final inv = 1.0 - linkPhase;
          beadPos = Offset(
            inv * inv * fromX +
                2 * inv * linkPhase * ctrlX +
                linkPhase * linkPhase * toX,
            inv * inv * (y - 8) +
                2 * inv * linkPhase * ctrlY +
                linkPhase * linkPhase * (y - 8),
          );
        }

        if (isPlaying && linkPhase < 0.95) {
          canvas.drawCircle(beadPos, 4.2, Paint()..color = StudioColors.ivory);
        }
      }
    }

    // 9. Animated Articulation Vectors (Slides, Hammer-Ons, Pull-Offs, Bends)
    // Slur/slide transition factor ramps from 0 -> 1 across middle of the event
    // so the guitarist literally watches start fret -> destination fret land!
    final slurPhase = isPlaying
        ? ((eventProgress - 0.15) / 0.55).clamp(0.0, 1.0)
        : 0.65;

    for (final n in event.notes) {
      final startX = _fretCenterX(neckRect, fretW, n.fret);
      final startY = neckRect.top + (n.stringNumber - 1) * stringSpacing;
      final color = StudioColors.techniqueColor(
        n.technique,
        isAccent: n.isAccent,
      );

      final isSlurOrSlide =
          n.targetFret != null &&
          n.targetFret != n.fret &&
          (n.technique == GuitarTechnique.hammerOn ||
              n.technique == GuitarTechnique.pullOff ||
              n.technique == GuitarTechnique.graceHammer ||
              n.technique == GuitarTechnique.gracePull ||
              n.technique == GuitarTechnique.slideUp ||
              n.technique == GuitarTechnique.slideDown);

      if (n.technique == GuitarTechnique.graceSlideIn && n.fret > 1) {
        final fromX = _fretCenterX(neckRect, fretW, math.max(1, n.fret - 2));
        canvas.drawLine(
          Offset(fromX, startY),
          Offset(startX, startY),
          Paint()
            ..color = color.withValues(alpha: 0.85)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
      }

      if (isSlurOrSlide) {
        final destX = _fretCenterX(neckRect, fretW, n.targetFret!);
        final arcPaint = Paint()
          ..color = color.withValues(alpha: 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1;

        Offset travelerPos;
        final isHammerOrPull =
            n.technique == GuitarTechnique.hammerOn ||
            n.technique == GuitarTechnique.pullOff ||
            n.technique == GuitarTechnique.graceHammer ||
            n.technique == GuitarTechnique.gracePull;
        if (isHammerOrPull) {
          final ctrlX = (startX + destX) / 2;
          final ctrlY = startY - 22;
          final path = Path()
            ..moveTo(startX, startY - 9)
            ..quadraticBezierTo(ctrlX, ctrlY, destX, startY - 9);
          canvas.drawPath(path, arcPaint);
          final arcLabel = switch (n.technique) {
            GuitarTechnique.graceHammer => '^H',
            GuitarTechnique.gracePull => '^P',
            GuitarTechnique.hammerOn => 'H',
            _ => 'P',
          };
          _drawText(
            canvas,
            arcLabel,
            Offset(ctrlX, ctrlY - 2),
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          );
          final t = slurPhase;
          final inv = 1.0 - t;
          travelerPos = Offset(
            inv * inv * startX + 2 * inv * t * ctrlX + t * t * destX,
            inv * inv * (startY - 9) +
                2 * inv * t * ctrlY +
                t * t * (startY - 9),
          );
        } else {
          canvas.drawLine(
            Offset(startX, startY),
            Offset(destX, startY),
            arcPaint,
          );
          travelerPos = Offset(startX + (destX - startX) * slurPhase, startY);
        }

        // Animated glowing traveler bead moving start -> target in sync!
        if (slurPhase > 0.02 && slurPhase < 0.98) {
          canvas.drawCircle(
            travelerPos,
            4.5,
            Paint()..color = StudioColors.ivory,
          );
        }

        // Labeled destination fret node that illuminates when the slur lands!
        final targetLit = slurPhase >= 0.55;
        final destNote = GuitarNote(
          stringNumber: n.stringNumber,
          fret: n.targetFret!,
          finger: n.finger,
          intervalLabel: n.intervalLabel,
        );
        if (targetLit) {
          canvas.drawCircle(
            Offset(destX, startY),
            13.5,
            Paint()
              ..color = color.withValues(alpha: 0.30)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
        }
        canvas.drawCircle(
          Offset(destX, startY),
          targetLit ? 10.0 : 8.5,
          Paint()
            ..color = targetLit ? color : color.withValues(alpha: 0.28)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          Offset(destX, startY),
          targetLit ? 10.0 : 8.5,
          Paint()
            ..color = targetLit ? StudioColors.ivory : color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        _drawText(
          canvas,
          _destLabelFor(destNote),
          Offset(destX, startY),
          color: targetLit ? StudioColors.obsidian : color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          mono: true,
        );
      }

      if (n.technique == GuitarTechnique.bendQuarter ||
          n.technique == GuitarTechnique.bendHalf ||
          n.technique == GuitarTechnique.bendFull ||
          n.technique == GuitarTechnique.bendOneHalf ||
          n.technique == GuitarTechnique.bendAndRelease ||
          n.technique == GuitarTechnique.preBendRelease) {
        final bendReach = isPlaying
            ? switch (n.technique) {
                GuitarTechnique.preBendRelease =>
                  (1.0 - eventProgress * 0.7).clamp(0.3, 1.0),
                GuitarTechnique.bendAndRelease =>
                  (0.3 + math.sin(eventProgress * math.pi) * 0.7).clamp(
                    0.3,
                    1.0,
                  ),
                GuitarTechnique.bendQuarter =>
                  (0.35 + eventProgress * 0.45).clamp(0.35, 0.8),
                _ => (0.35 + eventProgress * 0.65).clamp(0.35, 1.0),
              }
            : (n.technique == GuitarTechnique.bendQuarter ? 0.65 : 1.0);

        final bendColor = n.technique == GuitarTechnique.bendQuarter
            ? const Color(0xFFFF8A65)
            : StudioColors.overdriveCrimson;
        final bendPaint = Paint()
          ..color = bendColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3
          ..strokeCap = StrokeCap.round;

        final maxTopY = math.max(5.0, startY - 23.0);
        final currentTopY = startY - (startY - maxTopY) * bendReach;
        final path = Path()
          ..moveTo(startX + 6, startY - 6)
          ..quadraticBezierTo(
            startX + 14,
            (startY + currentTopY) / 2,
            startX + 12,
            currentTopY,
          );
        canvas.drawPath(path, bendPaint);

        if (n.technique == GuitarTechnique.preBendRelease ||
            (n.technique == GuitarTechnique.bendAndRelease &&
                eventProgress > 0.5)) {
          canvas.drawLine(
            Offset(startX + 12, startY - 4),
            Offset(startX + 8, startY - 9),
            bendPaint,
          );
          canvas.drawLine(
            Offset(startX + 12, startY - 4),
            Offset(startX + 16, startY - 9),
            bendPaint,
          );
        } else {
          canvas.drawLine(
            Offset(startX + 12, currentTopY),
            Offset(startX + 8, currentTopY + 5),
            bendPaint,
          );
          canvas.drawLine(
            Offset(startX + 12, currentTopY),
            Offset(startX + 16, currentTopY + 5),
            bendPaint,
          );
        }

        final bendBadge = switch (n.technique) {
          GuitarTechnique.bendQuarter => '¼',
          GuitarTechnique.bendHalf => '½',
          GuitarTechnique.bendFull => 'FULL',
          GuitarTechnique.bendOneHalf => '1½',
          GuitarTechnique.bendAndRelease => 'B→R',
          GuitarTechnique.preBendRelease => 'REL',
          _ => '',
        };
        _drawText(
          canvas,
          bendBadge,
          Offset(startX + 27, currentTopY + 3),
          color: bendColor,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
        );
      }
    }

    // 10. Active Note Nodes (rendered on top with beat-attack pulse)
    final attackGlow = isPlaying
        ? (1.0 - eventProgress * 0.55).clamp(0.4, 1.0)
        : 0.9;
    for (final n in event.notes) {
      final cx = _fretCenterX(neckRect, fretW, n.fret);
      final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
      final color = StudioColors.techniqueColor(
        n.technique,
        isAccent: n.isAccent,
      );

      // Expanding attack ripple ring right on note onset for instant visual pop
      if (isPlaying && eventProgress < 0.55) {
        final rippleFrac = (eventProgress / 0.55).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(cx, cy),
          10.5 + rippleFrac * 12.0,
          Paint()
            ..color = color.withValues(alpha: (1.0 - rippleFrac) * 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }

      // Soft ambient attack glow
      canvas.drawCircle(
        Offset(cx, cy),
        12.0 + 4.5 * attackGlow,
        Paint()
          ..color = color.withValues(alpha: 0.30 * attackGlow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      if (n.technique == GuitarTechnique.ghostNote) {
        canvas.drawCircle(
          Offset(cx, cy),
          8.0,
          Paint()..color = StudioColors.parchment.withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          8.0,
          Paint()
            ..color = StudioColors.parchment.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      } else if (n.technique == GuitarTechnique.harmonic) {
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
        final radius = n.isGraceNote ? 8.8 : 10.5;
        canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = color);
        canvas.drawCircle(
          Offset(cx, cy),
          radius,
          Paint()
            ..color = StudioColors.obsidian
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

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

    // 11. Cross-widget highlight ring for tapped/auditioned single note
    if (highlightedNote != null) {
      final hx = _fretCenterX(neckRect, fretW, highlightedNote!.fret);
      final hy =
          neckRect.top + (highlightedNote!.stringNumber - 1) * stringSpacing;
      canvas.drawCircle(
        Offset(hx, hy),
        14.5,
        Paint()
          ..color = StudioColors.ivory
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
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
        n.technique == GuitarTechnique.rake ||
        n.technique == GuitarTechnique.ghostNote) {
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

  String _destLabelFor(GuitarNote dest) {
    return switch (labelMode) {
      FretLabelMode.finger => '${dest.fret}',
      FretLabelMode.interval => dest.intervalLabel ?? '${dest.fret}',
      FretLabelMode.concertNote => dest.concertNoteName,
      FretLabelMode.relativeNote =>
        useConcertPitchLabels ? dest.concertNoteName : dest.relativeNoteName,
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
        oldDelegate.previousEvent?.id != previousEvent?.id ||
        (oldDelegate.eventProgress - eventProgress).abs() > 0.015 ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.highlightedNote != highlightedNote ||
        oldDelegate.upcomingEvent?.id != upcomingEvent?.id ||
        oldDelegate.recentTrail.length != recentTrail.length ||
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
