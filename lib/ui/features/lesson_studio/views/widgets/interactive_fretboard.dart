/// Minimalist matte-graphite 18-fret Stratocaster fretboard driven directly by
/// browser-vsync [LessonStudioViewModel.playheadSec] for butter-smooth 60/120Hz
/// polyphonic rendering with zero widget rebuild overhead:
/// - Independent overlapping per-string notes (`PolyNote`) stay lit for their
///   true measured acoustic sustain duration
/// - Mint-teal `T` circles for thumb-over bass notes
/// - Warm amber-gold `1`–`4` circles for active lead fingers with crisp attack glow
/// - Smoothly fading hollow outline circles (`○`) previewing upcoming notes 350ms ahead
/// - Subtle per-string slur/slide arcs and damped struck-string vibration
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/playback_state.dart';
import 'package:little_wing_studio/domain/models/poly_note.dart';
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
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PolyFretboardPainter(
                    polyNotes: viewModel.polyNotes,
                    playheadSec: viewModel.playheadSec,
                    isPlaying: state.isPlaying,
                    showUpcomingGhost: state.showUpcomingGhost,
                    highlightedNote: viewModel.highlightedNote,
                    labelMode: state.fretLabelMode,
                    useConcertPitchLabels: state.useConcertPitchLabels,
                    stringLabels: state.useConcertPitchLabels
                        ? _ebTuningLabels
                        : _stdTuningLabels,
                  ),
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

class _PolyFretboardPainter extends CustomPainter {
  _PolyFretboardPainter({
    required this.polyNotes,
    required this.playheadSec,
    required this.isPlaying,
    required this.showUpcomingGhost,
    required this.highlightedNote,
    required this.labelMode,
    required this.useConcertPitchLabels,
    required this.stringLabels,
  }) : super(repaint: playheadSec);

  final List<PolyNote> polyNotes;
  final ValueListenable<double> playheadSec;
  final bool isPlaying;
  final bool showUpcomingGhost;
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
    const leftPad = labelColW + openZoneW;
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
    final t = playheadSec.value;

    // Collect currently sounding notes & upcoming preview notes in O(log N)
    final activeByString = <int, PolyNote>{};
    final prevEndedByString = <int, PolyNote>{};
    final upcomingNotes = <PolyNote>[];

    final scanStart = _lowerBound(t - 1.2);
    for (var i = scanStart; i < polyNotes.length; i++) {
      final n = polyNotes[i];
      if (n.startSec > t + 0.32) break;
      final isThumb = n.finger == FretFinger.thumb;
      final displayEnd =
          n.startSec + math.min(n.durationSec, isThumb ? 0.65 : 0.36);
      if (n.startSec - 0.02 <= t && t < displayEnd) {
        activeByString[n.stringNumber] = n;
      } else if (displayEnd <= t && t - displayEnd <= 0.25) {
        prevEndedByString[n.stringNumber] = n;
      } else if (showUpcomingGhost &&
          n.startSec > t &&
          n.startSec <= t + 0.30) {
        upcomingNotes.add(n);
      }
    }

    // 1. Subtle horizontal neck edges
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

    // 2. Bone Nut + Open Fret 0 label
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

    // 4. Six Strings + Left Tuning Labels (with damped vibration on fresh plucks)
    for (var s = 0; s < 6; s++) {
      final y = neckRect.top + s * stringSpacing;
      final stringNum = s + 1;
      final activeNote = activeByString[stringNum];
      final age = activeNote != null ? (t - activeNote.startSec) : 99.0;
      final isFresh = age >= 0 && age < 0.22;
      final gauge = 0.75 + s * 0.24;

      final stringPaint = Paint()
        ..color = activeNote != null
            ? StudioColors.amberGold.withValues(alpha: isFresh ? 0.78 : 0.42)
            : const Color(0xFF474C56)
        ..strokeWidth = activeNote != null
            ? gauge + (isFresh ? 0.55 : 0.2)
            : gauge;

      if (isPlaying && isFresh) {
        final vibAmp = (1.0 - age / 0.22) * 1.7;
        final path = Path()..moveTo(labelColW, y);
        const segs = 26;
        final spanW = neckRect.right - labelColW;
        for (var k = 1; k <= segs; k++) {
          final frac = k / segs;
          final x = labelColW + spanW * frac;
          final env = math.sin(frac * math.pi);
          final wave = math.sin(frac * math.pi * 6 + age * 110.0);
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
        color: activeNote != null ? StudioColors.ivory : StudioColors.parchment,
        fontSize: 9.5,
        fontWeight: activeNote != null ? FontWeight.w700 : FontWeight.w500,
        mono: true,
      );
    }

    // 5. Smoothly Fading Hollow Outlines (`○`) for Upcoming Notes (350ms lookahead)
    final activePositions = {
      for (final n in activeByString.values)
        (n.stringNumber, n.fret.clamp(0, totalFrets)),
    };
    final drawnGhost = <(int, int)>{};
    for (final n in upcomingNotes) {
      if (n.technique == GuitarTechnique.deadMute ||
          n.technique == GuitarTechnique.rake ||
          n.technique == GuitarTechnique.ghostNote) {
        continue;
      }
      final clampedFret = n.fret.clamp(0, totalFrets);
      final key = (n.stringNumber, clampedFret);
      if (activePositions.contains(key) || drawnGhost.contains(key)) continue;
      drawnGhost.add(key);

      final leadFrac = (1.0 - (n.startSec - t) / 0.30).clamp(0.0, 1.0);
      final alpha = 0.22 + leadFrac * 0.56;
      final cx = _fretCenterX(neckRect, openZoneW, fretW, clampedFret);
      final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;

      canvas.drawCircle(
        Offset(cx, cy),
        8.2,
        Paint()..color = StudioColors.fretboardGraphite.withValues(alpha: 0.7),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        8.2,
        Paint()
          ..color = const Color(0xFF939AA8).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15,
      );
    }

    // 6. Per-String Slur / Slide Arcs (connects previous note on same string -> active note)
    for (final n in activeByString.values) {
      if (!n.linkedFromPrevOnString) continue;
      final prev = prevEndedByString[n.stringNumber];
      if (prev == null || prev.fret == n.fret) continue;
      final fromX = _fretCenterX(
        neckRect,
        openZoneW,
        fretW,
        prev.fret.clamp(0, totalFrets),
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
          n.technique == GuitarTechnique.slideDown;
      final arcPaint = Paint()
        ..color = StudioColors.amberGold.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;

      if (isSlide) {
        canvas.drawLine(Offset(fromX, y), Offset(toX, y), arcPaint);
      } else {
        final ctrlX = (fromX + toX) / 2;
        final ctrlY = y - 15;
        final path = Path()
          ..moveTo(fromX, y - 8)
          ..quadraticBezierTo(ctrlX, ctrlY, toX, y - 8);
        canvas.drawPath(path, arcPaint);
      }
    }

    // 7. All Active Sounding Polyphonic Notes (Mint `T` + Amber `1-4`)
    for (final n in activeByString.values) {
      final clampedFret = n.fret.clamp(0, totalFrets);
      final cx = _fretCenterX(neckRect, openZoneW, fretW, clampedFret);
      final cy = neckRect.top + (n.stringNumber - 1) * stringSpacing;
      final age = (t - n.startSec).clamp(0.0, 2.0);
      final isFresh = age < 0.18;
      final isThumb =
          n.finger == FretFinger.thumb ||
          n.technique == GuitarTechnique.thumbBass;
      final fillColor = isThumb
          ? StudioColors.thumbMint
          : StudioColors.amberGold;

      if (isPlaying && isFresh) {
        final ripple = (age / 0.18).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(cx, cy),
          9.4 + ripple * 8.5,
          Paint()
            ..color = fillColor.withValues(alpha: (1.0 - ripple) * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      canvas.drawCircle(
        Offset(cx, cy),
        isFresh ? 13.0 : 11.0,
        Paint()
          ..color = fillColor.withValues(alpha: isFresh ? 0.28 : 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      final radius = isFresh ? 9.6 : 8.9;
      canvas.drawCircle(
        Offset(cx, cy),
        radius,
        Paint()
          ..color = isFresh ? fillColor : fillColor.withValues(alpha: 0.88),
      );

      _drawText(
        canvas,
        _labelFor(n),
        Offset(cx, cy),
        color: const Color(0xFF141619),
        fontSize: 10,
        fontWeight: FontWeight.w800,
        mono: true,
      );
    }

    // 8. Tapped/Auditioned Note Halo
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

  int _lowerBound(double targetSec) {
    var lo = 0;
    var hi = polyNotes.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (polyNotes[mid].startSec < targetSec) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return math.max(0, lo - 12);
  }

  String _labelFor(PolyNote n) {
    return switch (labelMode) {
      FretLabelMode.finger => n.fingerBadge,
      FretLabelMode.interval => n.fingerBadge,
      FretLabelMode.concertNote => n.toGuitarNote().concertNoteName,
      FretLabelMode.relativeNote =>
        useConcertPitchLabels
            ? n.toGuitarNote().concertNoteName
            : n.toGuitarNote().relativeNoteName,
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
  bool shouldRepaint(covariant _PolyFretboardPainter oldDelegate) {
    return oldDelegate.isPlaying != isPlaying ||
        oldDelegate.showUpcomingGhost != showUpcomingGhost ||
        oldDelegate.highlightedNote != highlightedNote ||
        oldDelegate.labelMode != labelMode ||
        oldDelegate.useConcertPitchLabels != useConcertPitchLabels;
  }
}
