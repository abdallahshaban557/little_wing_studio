/// Continuous 60/120 FPS browser-vsync polyphonic scrolling 6-string guitar
/// tablature canvas:
/// - Repaints directly from [LessonStudioViewModel.playheadSec] with zero
///   widget-tree rebuild overhead
/// - Renders independent overlapping per-string [PolyNote] sustain tails
///   (`5━━━━━━━━━`, `7━━━━`) crossing a fixed golden vertical playhead (`▼`)
/// - Highlights active ringing notes in warm amber badges while dimming past
///   notes and keeping upcoming notes crisp
/// - Supports direct click-to-seek and smooth horizontal drag scrubbing
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:little_wing_studio/domain/models/poly_note.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

class SyncedTabViewer extends StatelessWidget {
  const SyncedTabViewer({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  static const double _pxPerSec = 176.0;
  static const double _leftGutterW = 36.0;
  static const List<String> _ebStrings = ['Eb', 'Bb', 'Gb', 'Db', 'Ab', 'Eb'];
  static const List<String> _stdStrings = ['e', 'B', 'G', 'D', 'A', 'E'];

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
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
              final targetSec = viewModel.playheadSec.value + dx / _pxPerSec;
              viewModel.seekTo(targetSec, audition: !state.isPlaying);
            },
            onHorizontalDragUpdate: (details) {
              final deltaSec = -details.delta.dx / _pxPerSec;
              viewModel.seekTo(
                viewModel.playheadSec.value + deltaSec,
                audition: false,
              );
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(width, 158),
                painter: _PolyTimelineTabPainter(
                  polyNotes: viewModel.polyNotes,
                  chordEvents: viewModel.events,
                  playheadSec: viewModel.playheadSec,
                  loopEnabled: state.loopEnabled,
                  loopStartSec: state.loopStartSec,
                  loopEndSec: state.loopEndSec,
                  pxPerSec: _pxPerSec,
                  leftGutterW: _leftGutterW,
                  playheadX: playheadX,
                  stringLabels: strings,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PolyTimelineTabPainter extends CustomPainter {
  _PolyTimelineTabPainter({
    required this.polyNotes,
    required this.chordEvents,
    required this.playheadSec,
    required this.loopEnabled,
    required this.loopStartSec,
    required this.loopEndSec,
    required this.pxPerSec,
    required this.leftGutterW,
    required this.playheadX,
    required this.stringLabels,
  }) : super(repaint: playheadSec);

  final List<PolyNote> polyNotes;
  final List<TabEvent> chordEvents;
  final ValueListenable<double> playheadSec;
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
    final pos = playheadSec.value;

    double timeToX(double sec) => playheadX + (sec - pos) * pxPerSec;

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

    // 2. Six Horizontal Stave Lines
    final linePaint = Paint()
      ..color = const Color(0xFF262A32)
      ..strokeWidth = 1.0;
    for (var s = 0; s < 6; s++) {
      final y = staffTop + s * stringSpacing;
      canvas.drawLine(Offset(leftGutterW, y), Offset(size.width, y), linePaint);
    }

    final minVisibleSec = pos - (playheadX - leftGutterW) / pxPerSec - 2.0;
    final maxVisibleSec = pos + (size.width - playheadX) / pxPerSec + 1.0;

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(leftGutterW, 0, size.width - leftGutterW, size.height),
    );

    // 3. Measure Barlines & Chord Change Headers (`| Em`, `| G`, `| Am`, `| C`)
    final barPaint = Paint()
      ..color = const Color(0xFF303540)
      ..strokeWidth = 1.0;
    for (var i = 0; i < chordEvents.length; i++) {
      final ev = chordEvents[i];
      if (ev.startSec < minVisibleSec - 1.0) continue;
      if (ev.startSec > maxVisibleSec) break;
      final prevEv = i > 0 ? chordEvents[i - 1] : null;
      final isBoundary =
          prevEv == null ||
          prevEv.measure != ev.measure ||
          prevEv.chordSymbol != ev.chordSymbol;
      if (!isBoundary) continue;

      final x = timeToX(ev.startSec);
      canvas.drawLine(
        Offset(x - 10, staffTop - 4),
        Offset(x - 10, staffBottom + 4),
        barPaint,
      );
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

    // 4. Polyphonic Notes Pass A: Overlapping Horizontal Sustain Duration Tails
    final noteStartIdx = _lowerBound(minVisibleSec);
    for (var i = noteStartIdx; i < polyNotes.length; i++) {
      final n = polyNotes[i];
      if (n.startSec > maxVisibleSec) break;
      if (n.endSec < minVisibleSec) continue;

      final x = timeToX(n.startSec);
      final tailEndX = timeToX(n.endSec) - 4;
      final y = staffTop + (n.stringNumber - 1) * stringSpacing;
      final isRinging = n.startSec <= pos && pos < n.endSec;

      if (tailEndX > x + 9) {
        canvas.drawLine(
          Offset(x + 8, y),
          Offset(tailEndX, y),
          Paint()
            ..color = isRinging
                ? StudioColors.amberGold.withValues(alpha: 0.85)
                : const Color(0xFF4B5260).withValues(alpha: 0.50)
            ..strokeWidth = isRinging ? 1.8 : 1.1,
        );
      }
    }

    // 5. Polyphonic Notes Pass B: Note Fret Badges with anti-collision guard
    final lastRightXByString = List<double>.filled(7, -1e9);
    for (var i = noteStartIdx; i < polyNotes.length; i++) {
      final n = polyNotes[i];
      if (n.startSec > maxVisibleSec) break;
      if (n.endSec < minVisibleSec) continue;

      final rawX = timeToX(n.startSec);
      if (rawX < leftGutterW - 18 || rawX > size.width + 18) continue;

      final y = staffTop + (n.stringNumber - 1) * stringSpacing;
      final isRinging = n.startSec <= pos && pos < n.endSec;
      final isPast = n.endSec <= pos;
      final token = n.tabToken;
      final pillW = math.max(17.0, token.length * 7.0 + 7.0);
      final minX = lastRightXByString[n.stringNumber] + pillW / 2 + 3.0;
      final x = math.max(rawX, minX);
      lastRightXByString[n.stringNumber] = x + pillW / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: pillW, height: 16.0),
        const Radius.circular(3.5),
      );

      if (isRinging) {
        final isThumb = n.finger.index == 1;
        canvas.drawRRect(
          rect,
          Paint()
            ..color = isThumb ? StudioColors.thumbMint : StudioColors.amberGold,
        );
        _drawText(
          canvas,
          token,
          Offset(x, y),
          color: const Color(0xFF14161A),
          fontSize: 10.2,
          fontWeight: FontWeight.w800,
          mono: true,
        );
      } else {
        canvas.drawRRect(rect, Paint()..color = StudioColors.tabSurface);
        _drawText(
          canvas,
          token,
          Offset(x, y),
          color: isPast ? const Color(0xFF666C79) : const Color(0xFFDDE1E8),
          fontSize: 10.2,
          fontWeight: isPast ? FontWeight.w500 : FontWeight.w600,
          mono: true,
        );
      }
    }

    // 6. Fixed Golden Vertical Playhead Line + Top Triangle Marker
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

    // 7. Fixed Left `TAB` & String Tuning Gutter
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
    var hi = polyNotes.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (polyNotes[mid].startSec < minSec) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return math.max(0, lo - 18);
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
  bool shouldRepaint(covariant _PolyTimelineTabPainter oldDelegate) {
    return oldDelegate.loopEnabled != loopEnabled ||
        oldDelegate.loopStartSec != loopStartSec ||
        oldDelegate.loopEndSec != loopEndSec;
  }
}
