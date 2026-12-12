/// Real-time Micro-Intonation Pitch Contour Ribbon visualizing Hendrix's
/// quarter-tone blues curls (+35c–+50c), full/1.5-step bends, bend-releases,
/// ghost pre-bends, 55ms grace hammers, and wrist vibrato (±14c–±36c).
library;

import 'dart:math' as math;

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:material_ui/material_ui.dart';

class PitchIntonationRibbon extends StatelessWidget {
  const PitchIntonationRibbon({
    super.key,
    required this.note,
    required this.eventProgress,
    this.compact = false,
  });

  final GuitarNote note;
  final double eventProgress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = StudioColors.techniqueColor(
      note.technique,
      isAccent: note.isAccent,
    );
    final badge = _badgeLabel();

    return Container(
      height: compact ? 28 : 42,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: StudioColors.obsidian.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          SizedBox(
            width: compact ? 74 : 110,
            height: double.infinity,
            child: CustomPaint(
              painter: _IntonationCurvePainter(
                note: note,
                progress: eventProgress.clamp(0.0, 1.0),
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            badge,
            style: TextStyle(
              fontFamily: StudioTheme.monoFamily,
              color: color,
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String _badgeLabel() {
    return switch (note.technique) {
      GuitarTechnique.bendQuarter => '+${note.effectiveTargetCents}¢ CURL',
      GuitarTechnique.bendHalf => '+100¢ ½-BEND',
      GuitarTechnique.bendFull =>
        note.vibratoCents > 0 ? '+200¢ ±${note.vibratoCents}¢' : '+200¢ FULL',
      GuitarTechnique.bendOneHalf => '+300¢ SKY',
      GuitarTechnique.bendAndRelease => 'BEND→REL',
      GuitarTechnique.preBendRelease => 'PRE→REL',
      GuitarTechnique.graceHammer => '55ms ^H',
      GuitarTechnique.gracePull => '55ms ^P',
      GuitarTechnique.graceSlideIn => '65ms /SL',
      GuitarTechnique.hammerOn => 'HAMMER',
      GuitarTechnique.pullOff => 'PULL-OFF',
      GuitarTechnique.slideUp => 'SLIDE ↑',
      GuitarTechnique.slideDown => 'SLIDE ↓',
      GuitarTechnique.vibrato =>
        '±${note.vibratoCents > 0 ? note.vibratoCents : 20}¢ VIB',
      GuitarTechnique.harmonic => '12th HARM',
      GuitarTechnique.ghostNote => '16th GHOST',
      GuitarTechnique.rake => 'RAKE',
      GuitarTechnique.deadMute => 'MUTE',
      GuitarTechnique.thumbBass => 'THUMB BASS',
      GuitarTechnique.normal =>
        note.centsOffset != 0
            ? '+${note.centsOffset}¢ LEAN'
            : note.vibratoCents > 0
            ? '±${note.vibratoCents}¢ SHIMMER'
            : 'PURE 0¢',
    };
  }
}

class _IntonationCurvePainter extends CustomPainter {
  _IntonationCurvePainter({
    required this.note,
    required this.progress,
    required this.color,
  });

  final GuitarNote note;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final baseY = size.height * 0.72;
    final topY = size.height * 0.16;
    final spanY = baseY - topY;

    // Reference 0-cent baseline
    canvas.drawLine(
      Offset(0, baseY),
      Offset(size.width, baseY),
      Paint()
        ..color = StudioColors.consoleBorder
        ..strokeWidth = 1.0,
    );

    final path = Path();
    const steps = 40;
    double evalY(double t) {
      return switch (note.pitchContour) {
        PitchContourType.flat => baseY,
        PitchContourType.curlQuarter =>
          baseY - spanY * 0.38 * math.sin(math.min(1.0, t * 1.4) * math.pi / 2),
        PitchContourType.bendUp => () {
          final rise = (t / 0.38).clamp(0.0, 1.0);
          final vib = t > 0.38
              ? math.sin((t - 0.38) * math.pi * 6.5) * 0.11
              : 0.0;
          final height = note.technique == GuitarTechnique.bendOneHalf
              ? 1.0
              : note.technique == GuitarTechnique.bendFull
              ? 0.85
              : 0.55;
          return baseY - spanY * ((height * rise) + vib);
        }(),
        PitchContourType.bendRelease =>
          baseY - spanY * 0.85 * math.sin(t * math.pi),
        PitchContourType.preBendDrop =>
          baseY - spanY * 0.85 * (1.0 - (t / 0.65).clamp(0.0, 1.0)),
        PitchContourType.slideUp =>
          baseY - spanY * 0.65 * (t / 0.55).clamp(0.0, 1.0),
        PitchContourType.slideDown =>
          topY + spanY * 0.85 * (t / 0.65).clamp(0.0, 1.0),
        PitchContourType.graceFlick => t < 0.22 ? baseY : baseY - spanY * 0.52,
        PitchContourType.vibratoBloom =>
          baseY - spanY * 0.28 - spanY * 0.22 * math.sin(t * math.pi * 6.0) * t,
        PitchContourType.percussive =>
          t < 0.25 ? baseY - spanY * 0.7 * (1.0 - t * 4) : baseY,
      };
    }

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = t * size.width;
      final y = evalY(t).clamp(2.0, size.height - 2.0);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Live playhead dot tracing the exact micro-intonation curve!
    final dotX = progress * size.width;
    final dotY = evalY(progress).clamp(2.0, size.height - 2.0);
    canvas.drawCircle(
      Offset(dotX, dotY),
      4.5,
      Paint()..color = color.withValues(alpha: 0.32),
    );
    canvas.drawCircle(
      Offset(dotX, dotY),
      2.6,
      Paint()..color = StudioColors.ivory,
    );
  }

  @override
  bool shouldRepaint(covariant _IntonationCurvePainter oldDelegate) {
    return oldDelegate.note != note ||
        (oldDelegate.progress - progress).abs() > 0.015;
  }
}
