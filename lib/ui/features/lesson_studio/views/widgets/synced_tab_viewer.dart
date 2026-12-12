/// Continuous 60 FPS time-proportional scrolling 6-string guitar tablature
/// canvas with a fixed golden vertical playhead, horizontal sustain tails,
/// measure barlines, chord markers (`| Em`, `| G`, `| Am`, `| C`), and
/// click/drag time scrubbing.
library;

import 'dart:math' as math;

import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

class SyncedTabViewer extends StatelessWidget {
  const SyncedTabViewer({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  static const double _pxPerSec = 148.0;
  static const double _leftGutterW = 36.0;
  static const List<String> _ebStrings = ['Eb', 'Bb', 'Gb', 'Db', 'Ab', 'Eb'];
  static const List<String> _stdStrings = ['e', 'B', 'G', 'D', 'A', 'E'];

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final events = viewModel.events;
    final strings = state.useConcertPitchLabels ? _ebStrings : _stdStrings;

    return Container(
      height: 158,
      color: StudioColors.tabSurface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final playheadX = _leftGutterW + (width - _leftGutterW) * 0.19;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final dx = details.localPosition.dx - playheadX;
              final targetSec = state.positionSec + dx / _pxPerSec;
              viewModel.seekTo(targetSec, audition: !state.isPlaying);
            },
            onHorizontalDragUpdate: (details) {
              final deltaSec = -details.delta.dx / _pxPerSec;
              viewModel.seekTo(state.positionSec + deltaSec, audition: false);
            },
            child: CustomPaint(
              size: Size(width, 158),
              painter: _TimelineTabPainter(
                events: events,
                positionSec: state.positionSec,
                activeEventIndex: state.activeEventIndex,
                loopEnabled: state.loopEnabled,
                loopStartSec: state.loopStartSec,
                loopEndSec: state.loopEndSec,
                pxPerSec: _pxPerSec,
                leftGutterW: _leftGutterW,
                playheadX: playheadX,
                stringLabels: strings,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimelineTabPainter extends CustomPainter {
  _TimelineTabPainter({
    required this.events,
    required this.positionSec,
    required this.activeEventIndex,
    required this.loopEnabled,
    required this.loopStartSec,
    required this.loopEndSec,
    required this.pxPerSec,
    required this.leftGutterW,
    required this.playheadX,
    required this.stringLabels,
  });

  final List<TabEvent> events;
  final double positionSec;
  final int activeEventIndex;
  final bool loopEnabled;
  final double? loopStartSec;
  final double? loopEndSec;
  final double pxPerSec;
  final double leftGutterW;
  final double playheadX;
  final List<String> stringLabels;

  @override
  void paint(Canvas canvas, Size size) {
    const topHeaderH = 26.0;
    const bottomPad = 14.0;
    final staffTop = topHeaderH + 8.0;
    final staffBottom = size.height - bottomPad;
    final stringSpacing = (staffBottom - staffTop) / 5;

    double timeToX(double sec) => playheadX + (sec - positionSec) * pxPerSec;

    // 1. Optional A-B Loop Highlight Region
    if (loopEnabled && loopStartSec != null && loopEndSec != null) {
      final lx1 = timeToX(loopStartSec!).clamp(leftGutterW, size.width);
      final lx2 = timeToX(loopEndSec!).clamp(leftGutterW, size.width);
      if (lx2 > lx1) {
        canvas.drawRect(
          Rect.fromLTRB(lx1, topHeaderH, lx2, size.height),
          Paint()..color = StudioColors.amberGold.withValues(alpha: 0.06),
        );
      }
    }

    // 2. Six Horizontal Tab Stave Lines
    final linePaint = Paint()
      ..color = const Color(0xFF262A32)
      ..strokeWidth = 1.0;
    for (var s = 0; s < 6; s++) {
      final y = staffTop + s * stringSpacing;
      canvas.drawLine(Offset(leftGutterW, y), Offset(size.width, y), linePaint);
    }

    // 3. Determine Visible Time Range for Fast O(visible) Rendering
    final minVisibleSec =
        positionSec - (playheadX - leftGutterW) / pxPerSec - 1.5;
    final maxVisibleSec =
        positionSec + (size.width - playheadX) / pxPerSec + 1.0;

    final startIdx = _lowerBound(minVisibleSec);

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(leftGutterW, 0, size.width - leftGutterW, size.height),
    );

    // Pass A: Measure Barlines, Chord Headers & Horizontal Sustain Duration Tails
    final barPaint = Paint()
      ..color = const Color(0xFF313640)
      ..strokeWidth = 1.0;

    for (var i = startIdx; i < events.length; i++) {
      final ev = events[i];
      if (ev.startSec > maxVisibleSec) break;

      final x = timeToX(ev.startSec);
      final prevEv = i > 0 ? events[i - 1] : null;
      final isNewMeasure = prevEv == null || prevEv.measure != ev.measure;
      final isChordChange =
          prevEv == null || prevEv.chordSymbol != ev.chordSymbol;

      if (isNewMeasure || isChordChange) {
        canvas.drawLine(
          Offset(x - 10, staffTop - 4),
          Offset(x - 10, staffBottom + 4),
          barPaint,
        );
        // Header vertical tick + chord label (`| Am`, `| C`, `| G`)
        canvas.drawLine(
          Offset(x - 10, 6),
          Offset(x - 10, 20),
          Paint()
            ..color = StudioColors.amberGold.withValues(alpha: 0.65)
            ..strokeWidth = 1.2,
        );
        _drawText(
          canvas,
          _compactChord(ev.chordSymbol),
          Offset(x - 4, 13),
          color: StudioColors.amberGold.withValues(alpha: 0.90),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          alignLeft: true,
        );
      }

      final isActive =
          i == activeEventIndex ||
          (ev.startSec <= positionSec && positionSec < ev.endSec);
      final tailEndX = timeToX(ev.endSec) - 6;

      for (final note in ev.notes) {
        final y = staffTop + (note.stringNumber - 1) * stringSpacing;
        if (tailEndX > x + 10) {
          canvas.drawLine(
            Offset(x + 9, y),
            Offset(tailEndX, y),
            Paint()
              ..color = isActive
                  ? StudioColors.amberGold.withValues(alpha: 0.85)
                  : const Color(0xFF4C5361).withValues(alpha: 0.55)
              ..strokeWidth = isActive ? 1.8 : 1.1,
          );
        }
      }
    }

    // Pass B: Note Fret Badges (drawn cleanly on top of lines & tails)
    for (var i = startIdx; i < events.length; i++) {
      final ev = events[i];
      if (ev.startSec > maxVisibleSec) break;
      final x = timeToX(ev.startSec);
      final isActive =
          i == activeEventIndex ||
          (ev.startSec <= positionSec && positionSec < ev.endSec);
      final isPast = ev.endSec <= positionSec && !isActive;

      for (final note in ev.notes) {
        final y = staffTop + (note.stringNumber - 1) * stringSpacing;
        final token = note.tabToken;
        final pillW = math.max(17.0, token.length * 7.2 + 7.0);
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: pillW, height: 16.5),
          const Radius.circular(3.5),
        );

        if (isActive) {
          // Crisp warm-amber active badge matching the editorial reference
          canvas.drawRRect(rect, Paint()..color = StudioColors.amberGold);
          _drawText(
            canvas,
            token,
            Offset(x, y),
            color: const Color(0xFF14161A),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            mono: true,
          );
        } else {
          // Clean dark mask so the stave line breaks neatly around the fret number
          canvas.drawRRect(rect, Paint()..color = StudioColors.tabSurface);
          _drawText(
            canvas,
            token,
            Offset(x, y),
            color: isPast ? const Color(0xFF676D7A) : const Color(0xFFDDE1E8),
            fontSize: 10.5,
            fontWeight: isPast ? FontWeight.w500 : FontWeight.w600,
            mono: true,
          );
        }
      }
    }

    // 4. Fixed Golden Vertical Playhead Line + Top Triangle Marker
    canvas.drawLine(
      Offset(playheadX, 10),
      Offset(playheadX, size.height),
      Paint()
        ..color = StudioColors.amberGold.withValues(alpha: 0.90)
        ..strokeWidth = 1.5,
    );
    final tri = Path()
      ..moveTo(playheadX - 4.5, 5)
      ..lineTo(playheadX + 4.5, 5)
      ..lineTo(playheadX, 11.5)
      ..close();
    canvas.drawPath(tri, Paint()..color = StudioColors.amberGold);

    canvas.restore();

    // 5. Fixed Left `TAB` & String Tuning Gutter
    canvas.drawRect(
      Rect.fromLTWH(0, 0, leftGutterW, size.height),
      Paint()..color = StudioColors.tabSurface,
    );
    _drawText(
      canvas,
      'TAB',
      Offset(leftGutterW / 2, 13),
      color: StudioColors.mutedSlate,
      fontSize: 9,
      fontWeight: FontWeight.w700,
      mono: true,
    );
    for (var s = 0; s < 6; s++) {
      final y = staffTop + s * stringSpacing;
      _drawText(
        canvas,
        stringLabels[s],
        Offset(leftGutterW / 2, y),
        color: StudioColors.parchment,
        fontSize: 9.5,
        fontWeight: FontWeight.w500,
        mono: true,
      );
    }
  }

  int _lowerBound(double minSec) {
    var lo = 0;
    var hi = events.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (events[mid].endSec < minSec) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return math.max(0, lo - 2);
  }

  static String _compactChord(String raw) {
    final first = raw.split('→').first.split('(').first.trim();
    if (first == 'Am7' || first == 'Am11') return 'Am';
    if (first == 'Em7') return 'Em';
    if (first == 'G6') return 'G';
    return first;
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos, {
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    bool mono = false,
    bool alignLeft = false,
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
    final dx = alignLeft ? pos.dx : pos.dx - tp.width / 2;
    tp.paint(canvas, Offset(dx, pos.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _TimelineTabPainter oldDelegate) {
    return (oldDelegate.positionSec - positionSec).abs() > 0.002 ||
        oldDelegate.activeEventIndex != activeEventIndex ||
        oldDelegate.loopEnabled != loopEnabled ||
        oldDelegate.loopStartSec != loopStartSec ||
        oldDelegate.loopEndSec != loopEndSec;
  }
}
