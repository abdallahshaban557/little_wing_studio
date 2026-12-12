/// Minimalist matte-graphite 18-fret Stratocaster fretboard inspired by modern
/// editorial sheet-music visualizers:
/// - Full-width 18-fret span (frets 0 through 18) with bright bone nut
/// - Mint-teal `T` circles for Hendrix's thumb-over bass notes
/// - Warm amber-gold `1`–`4` circles for active fretted/hammered notes
/// - Crisp thin hollow outlines for held chord-shape fingers & upcoming targets
/// - Subtle live cross-event slur/slide arcs and damped struck-string shimmer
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

  static const int totalFrets = 18;
  static const List<String> _ebTuningLabels = [
    'Eb',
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
      decoration: const BoxDecoration(
        color: StudioColors.fretboardGraphite,
        border: Border.symmetric(
          horizontal: BorderSide(color: StudioColors.consoleBorder),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boardWidth = math.max(constraints.maxWidth, 720.0);
          final board = GestureDetector(
            onTapUp: (details) => _handleFretboardTap(
              details.localPosition,
              Size(boardWidth, 146),
            ),
            child: SizedBox(
              width: boardWidth,
              height: 146,
              child: CustomPaint(
                painter: _EditorialFretboardPainter(
                  event: event,
                  previousEvent: viewModel.previousEvent,
                  upcomingEvent: state.showUpcomingGhost ? upcoming : null,
                  recentTrail: viewModel.recentTrailEvents,
                  eventProgress: viewModel.activeEventProgress,
                  isPlaying: state.isPlaying,
                  highlightedNote: viewModel.highlightedNote,
                  labelMode: state.fretLabelMode,
                  useConcertPitchLabels: state.useConcertPitchLabels,
                  stringLabels: state.useConcertPitchLabels
                      ? _ebTuningLabels
                      : _stdTuningLabels,
                ),
              ),
            ),
          );

          if (constraints.maxWidth < 720) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: board,
            );
          }
          return board;
        },
      ),
    );
  }

  void _handleFretboardTap(Offset pos, Size size) {
    const leftPad = 62.0;
    const rightPad = 18.0;
    const topPad = 14.0;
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

class _EditorialFretboardPainter extends CustomPainter {
  _EditorialFretboardPainter({
    required this.event,
    required this.previousEvent,
    required this.upcomingEvent,
    required this.recentTrail,
    required this.eventProgress,
    required this.isPlaying,
    required this.highlightedNote,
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
  final FretLabelMode labelMode;
  final bool useConcertPitchLabels;
  final List<String> stringLabels;

  static const int totalFrets = InteractiveFretboard.totalFrets;
  static const List<int> _singleInlays = [3, 5, 7, 9, 15, 17];
  static const Set<int> _boldFretNumbers = {3, 5, 7, 9, 12, 15, 17};

  @override
  void paint(Canvas canvas, Size size) {
    const labelColW = 30.0;
    const openZoneW = 32.0;
    const leftPad = labelColW + openZoneW; // Nut X position
    const rightPad = 18.0;
    const topPad = 14.0;
    const bottomPad = 24.0;

    final neckRect = Rect.fromLTWH(
      leftPad,
      topPad,
      size.width - leftPad - rightPad,
      size.height - topPad - bottomPad,
    );
    final fretW = neckRect.width / totalFrets;
    final stringSpacing = neckRect.height / 5;

    // 1. Subtle horizontal fretboard boundaries (top & bottom edge of neck)
    final edgePaint = Paint()
      ..color = StudioColors.fretWire.withValues(alpha: 0.55)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(labelColW, neckRect.top - 5),
      Offset(neckRect.right, neckRect.top - 5),
      edgePaint,
    );
    canvas.drawLine(
      Offset(labelColW, neckRect.bottom + 5),
      Offset(neckRect.right, neckRect.bottom + 5),
      edgePaint,
    );

    // 2. Crisp Bone Nut + Open Fret 0 Label
    canvas.drawLine(
      Offset(neckRect.left, neckRect.top - 5),
      Offset(neckRect.left, neckRect.bottom + 5),
      Paint()
        ..color = StudioColors.nutBone
        ..strokeWidth = 2.6,
    );
    _drawText(
      canvas,
      '0',
      Offset(labelColW + openZoneW / 2, neckRect.bottom + 15),
      color: StudioColors.mutedSlate,
      fontSize: 9.5,
      fontWeight: FontWeight.w500,
      mono: true,
    );

    // 3. Fret Wires, Muted Dot Inlays & Fret Numbers (1..18)
    final wirePaint = Paint()
      ..color = StudioColors.fretWire
      ..strokeWidth = 1.0;
    final inlayPaint = Paint()..color = StudioColors.inlayPearl;

    for (var f = 1; f <= totalFrets; f++) {
      final x = neckRect.left + f * fretW;
      canvas.drawLine(
        Offset(x, neckRect.top - 5),
        Offset(x, neckRect.bottom + 5),
        wirePaint,
      );

      final centerX = x - fretW / 2;
      if (_singleInlays.contains(f)) {
        canvas.drawCircle(Offset(centerX, neckRect.center.dy), 4.0, inlayPaint);
      } else if (f == 12) {
        canvas.drawCircle(
          Offset(centerX, neckRect.top + stringSpacing * 1.5),
          4.0,
          inlayPaint,
        );
        canvas.drawCircle(
          Offset(centerX, neckRect.top + stringSpacing * 3.5),
          4.0,
          inlayPaint,
        );
      }

      final isLandmark = _boldFretNumbers.contains(f);
      _drawText(
        canvas,
        '$f',
        Offset(centerX, neckRect.bottom + 15),
        color: isLandmark ? StudioColors.ivory : StudioColors.mutedSlate,
        fontSize: 9.5,
        fontWeight: isLandmark ? FontWeight.w700 : FontWeight.w400,
        mono: true,
      );
    }

    // 4. Six Clean Strings + Left Tuning Labels
    final activeStringSet = event.notes.map((n) => n.stringNumber).toSet();
    for (var s = 0; s < 6; s++) {
      final y = neckRect.top + s * stringSpacing;
      final stringNum = s + 1;
      final isStruck = activeStringSet.contains(stringNum);
      final gauge = 0.75 + s * 0.24;

      final stringPaint = Paint()
        ..color = isStruck
            ? StudioColors.amberGold.withValues(alpha: 0.72)
            : const Color(0xFF474C56)
        ..strokeWidth = isStruck ? gauge + 0.55 : gauge;

      if (isStruck && isPlaying && eventProgress < 0.65) {
        final vibAmp = (1.0 - eventProgress / 0.65) * 1.8;
        final path = Path()..moveTo(labelColW, y);
        const segs = 26;
        final spanW = neckRect.right - labelColW;
        for (var k = 1; k <= segs; k++) {
          final frac = k / segs;
          final x = labelColW + spanW * frac;
          final env = math.sin(frac * math.pi);
          final wave = math.sin(frac * math.pi * 6 + eventProgress * 26.0);
          path.lineTo(x, y + env * wave * vibAmp);
        }
        canvas.drawPath(path, stringPaint..style = PaintingStyle.stroke);
      } else {
        canvas.drawLine(
          Offset(labelColW, y),
          Offset(neckRect.right, y),
          stringPaint,
        );
      }

      _drawText(
        canvas,
        stringLabels[s],
        Offset(15, y),
        color: isStruck ? StudioColors.ivory : StudioColors.parchment,
        fontSize: 9.5,
        fontWeight: isStruck ? FontWeight.w700 : FontWeight.w500,
        mono: true,
      );
    }

    // 5. Crisp Hollow Outlines for Held Left-Hand Chord Fingers & Upcoming Notes
    final drawnHollow = <(int, int)>{};
    final activePositions = {
      for (final n in event.notes)
        (n.stringNumber, n.fret.clamp(0, totalFrets)),
    };

    void drawHollowCircle(int str, int fret, {double alpha = 0.68}) {
      final clampedFret = fret.clamp(0, totalFrets);
      final key = (str, clampedFret);
      if (activePositions.contains(key) || drawnHollow.contains(key)) return;
      drawnHollow.add(key);
      final cx = _fretCenterX(neckRect, openZoneW, fretW, clampedFret);
      final cy = neckRect.top + (str - 1) * stringSpacing;
      canvas.drawCircle(
        Offset(cx, cy),
        8.2,
        Paint()..color = StudioColors.fretboardGraphite.withValues(alpha: 0.72),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        8.2,
        Paint()
          ..color = const Color(0xFF8C93A0).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15,
      );
    }

    // Sustained thumb bass stays filled mint `T` if ringing; other held fingers draw as clean hollow outlines
    final ringingThumbNotes = <GuitarNote>[];
    for (final sNote in event.sustainedNotes) {
      if (activeStringSet.contains(sNote.stringNumber)) continue;
      if (sNote.finger == FretFinger.thumb) {
        ringingThumbNotes.add(sNote);
      } else {
        drawHollowCircle(sNote.stringNumber, sNote.fret, alpha: 0.72);
      }
    }

    if (upcomingEvent != null) {
      for (final n in upcomingEvent!.notes) {
        if (n.technique == GuitarTechnique.deadMute ||
            n.technique == GuitarTechnique.rake ||
            n.technique == GuitarTechnique.ghostNote) {
          continue;
        }
        drawHollowCircle(n.stringNumber, n.fret, alpha: 0.45);
      }
    }

    // Subtle decaying trail for previous 1-2 notes
    for (var i = 0; i < recentTrail.length; i++) {
      final trailAlpha = i == 0 ? 0.36 : 0.18;
      for (final n in recentTrail[i].notes) {
        if (n.technique == GuitarTechnique.deadMute ||
            n.technique == GuitarTechnique.rake ||
            n.technique == GuitarTechnique.ghostNote) {
          continue;
        }
        drawHollowCircle(n.stringNumber, n.fret, alpha: trailAlpha);
      }
    }

    // 6. Sleek Cross-Event Slur / Slide Arcs (from previousEvent -> activeEvent)
    if (event.linkedFromPrevious && previousEvent != null) {
      final prevByString = {
        for (final pn in previousEvent!.notes) pn.stringNumber: pn,
      };
      for (final n in event.notes) {
        final prevN = prevByString[n.stringNumber];
        if (prevN == null || prevN.fret == n.fret) continue;
        final fromX = _fretCenterX(
          neckRect,
          openZoneW,
          fretW,
          prevN.fret.clamp(0, totalFrets),
        );
        final toX = _fretCenterX(
          neckRect,
          openZoneW,
          fretW,
          n.fret.clamp(0, totalFrets),
        );
        final y = neckRect.top + (n.stringNumber - 1) * stringSpacing;
        final isSlide =
            n.technique == GuitarTechnique.slideUp ||
            n.technique == GuitarTechnique.slideDown ||
            n.technique == GuitarTechnique.graceSlideIn;
        final arcPaint = Paint()
          ..color = StudioColors.amberGold.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;

        if (isSlide) {
          canvas.drawLine(Offset(fromX, y), Offset(toX, y), arcPaint);
        } else {
          final ctrlX = (fromX + toX) / 2;
          final ctrlY = y - 16;
          final path = Path()
            ..moveTo(fromX, y - 8)
            ..quadraticBezierTo(ctrlX, ctrlY, toX, y - 8);
          canvas.drawPath(path, arcPaint);
        }
      }
    }

    // 7. Ringing Thumb Anchor (`T` in mint)
    for (final tNote in ringingThumbNotes) {
      _drawFilledNoteNode(
        canvas,
        neckRect: neckRect,
        openZoneW: openZoneW,
        fretW: fretW,
        stringSpacing: stringSpacing,
        note: tNote,
        isFreshAttack: false,
      );
    }

    // 8. Active Sounding Notes (Mint `T` for thumb, Warm Amber `1-4` for fingers)
    for (final n in event.notes) {
      _drawFilledNoteNode(
        canvas,
        neckRect: neckRect,
        openZoneW: openZoneW,
        fretW: fretW,
        stringSpacing: stringSpacing,
        note: n,
        isFreshAttack: true,
      );
    }

    // 9. Tapped/Auditioned Note Halo
    if (highlightedNote != null) {
      final hx = _fretCenterX(
        neckRect,
        openZoneW,
        fretW,
        highlightedNote!.fret.clamp(0, totalFrets),
      );
      final hy =
          neckRect.top + (highlightedNote!.stringNumber - 1) * stringSpacing;
      canvas.drawCircle(
        Offset(hx, hy),
        13.5,
        Paint()
          ..color = StudioColors.ivory
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawFilledNoteNode(
    Canvas canvas, {
    required Rect neckRect,
    required double openZoneW,
    required double fretW,
    required double stringSpacing,
    required GuitarNote note,
    required bool isFreshAttack,
  }) {
    final clampedFret = note.fret.clamp(0, totalFrets);
    final cx = _fretCenterX(neckRect, openZoneW, fretW, clampedFret);
    final cy = neckRect.top + (note.stringNumber - 1) * stringSpacing;

    final isThumb =
        note.finger == FretFinger.thumb ||
        note.technique == GuitarTechnique.thumbBass;
    final fillColor = isThumb ? StudioColors.thumbMint : StudioColors.amberGold;

    if (isFreshAttack && isPlaying && eventProgress < 0.5) {
      final ripple = (eventProgress / 0.5).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(cx, cy),
        9.5 + ripple * 9.0,
        Paint()
          ..color = fillColor.withValues(alpha: (1.0 - ripple) * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    if (isFreshAttack) {
      canvas.drawCircle(
        Offset(cx, cy),
        12.5,
        Paint()
          ..color = fillColor.withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    final radius = isFreshAttack ? 9.5 : 8.6;
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = isFreshAttack ? fillColor : fillColor.withValues(alpha: 0.85),
    );

    _drawText(
      canvas,
      _nodeLabelFor(note),
      Offset(cx, cy),
      color: const Color(0xFF141619),
      fontSize: 10,
      fontWeight: FontWeight.w800,
      mono: true,
    );
  }

  String _nodeLabelFor(GuitarNote n) {
    if (n.technique == GuitarTechnique.deadMute ||
        n.technique == GuitarTechnique.rake ||
        n.technique == GuitarTechnique.ghostNote) {
      return '×';
    }
    return switch (labelMode) {
      FretLabelMode.finger => n.fingerBadge,
      FretLabelMode.interval => n.intervalLabel ?? n.fingerBadge,
      FretLabelMode.concertNote => n.concertNoteName,
      FretLabelMode.relativeNote =>
        useConcertPitchLabels ? n.concertNoteName : n.relativeNoteName,
    };
  }

  double _fretCenterX(Rect neckRect, double openZoneW, double fretW, int fret) {
    if (fret <= 0) return neckRect.left - openZoneW / 2;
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
  bool shouldRepaint(covariant _EditorialFretboardPainter oldDelegate) {
    return oldDelegate.event.id != event.id ||
        oldDelegate.previousEvent?.id != previousEvent?.id ||
        (oldDelegate.eventProgress - eventProgress).abs() > 0.015 ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.highlightedNote != highlightedNote ||
        oldDelegate.upcomingEvent?.id != upcomingEvent?.id ||
        oldDelegate.recentTrail.length != recentTrail.length ||
        oldDelegate.labelMode != labelMode ||
        oldDelegate.useConcertPitchLabels != useConcertPitchLabels;
  }
}
