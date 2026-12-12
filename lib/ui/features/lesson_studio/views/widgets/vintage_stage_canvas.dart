/// Cinematic 1969 Royal Albert Hall animated stage visualizer used when in
/// Interactive Stage Synth mode (or on platforms without embedded web video).
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';

class VintageStageCanvas extends StatelessWidget {
  const VintageStageCanvas({
    super.key,
    required this.event,
    required this.positionSec,
    required this.isPlaying,
    required this.eventProgress,
  });

  final TabEvent event;
  final double positionSec;
  final bool isPlaying;
  final double eventProgress;

  @override
  Widget build(BuildContext context) {
    final accent = StudioColors.categoryColor(event.callout.category);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.35),
            radius: 1.15,
            colors: [Color(0xFF281D2E), Color(0xFF14101A), Color(0xFF08070B)],
          ),
        ),
        child: CustomPaint(
          painter: _StageBackdropPainter(
            event: event,
            positionSec: positionSec,
            isPlaying: isPlaying,
            eventProgress: eventProgress,
            accentColor: accent,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _StageBackdropPainter extends CustomPainter {
  _StageBackdropPainter({
    required this.event,
    required this.positionSec,
    required this.isPlaying,
    required this.eventProgress,
    required this.accentColor,
  });

  final TabEvent event;
  final double positionSec;
  final bool isPlaying;
  final double eventProgress;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Royal Albert Hall warm theatrical spotlight cones
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.16),
          accentColor.withValues(alpha: 0.02),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final leftBeam = Path()
      ..moveTo(size.width * 0.22, 0)
      ..lineTo(size.width * 0.02, size.height)
      ..lineTo(size.width * 0.44, size.height)
      ..close();
    canvas.drawPath(leftBeam, beamPaint);

    final rightBeam = Path()
      ..moveTo(size.width * 0.78, 0)
      ..lineTo(size.width * 0.54, size.height)
      ..lineTo(size.width * 0.98, size.height)
      ..close();
    canvas.drawPath(rightBeam, beamPaint);

    // 2. Subtle stage perspective grid / acoustic arch rings
    final archPaint = Paint()
      ..color = StudioColors.amberGold.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width * 0.5, size.height * 0.44);
    for (var i = 1; i <= 4; i++) {
      final radius = size.height * (0.16 * i);
      canvas.drawCircle(center, radius, archPaint);
    }

    // 3. Harmonic vibrating Stratocaster string waves driven by active notes
    final activeStrings = {for (final n in event.notes) n.stringNumber: n};
    final phase = positionSec * (isPlaying ? 14.0 : 2.5);

    for (var s = 1; s <= 6; s++) {
      final y = size.height * (0.28 + (s - 1) * 0.055);
      final note = activeStrings[s];
      final isActive = note != null;
      final stringColor = isActive
          ? StudioColors.techniqueColor(note.technique, isAccent: note.isAccent)
          : StudioColors.ivory.withValues(alpha: 0.12);

      final wavePaint = Paint()
        ..color = isActive ? stringColor.withValues(alpha: 0.75) : stringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? (1.2 + s * 0.22) : (0.6 + s * 0.12);

      final path = Path();
      final decay = (1.0 - eventProgress * 0.65).clamp(0.2, 1.0);
      final amp = isActive ? (7.5 + (6 - s) * 0.6) * decay : 0.0;
      const steps = 64;

      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = size.width * (0.08 + t * 0.84);
        final envelope = math.sin(t * math.pi);
        final freq = 4.0 + (7 - s) * 1.4;
        final dy = isActive
            ? math.sin(t * math.pi * freq + phase + s) * amp * envelope
            : 0.0;
        if (i == 0) {
          path.moveTo(x, y + dy);
        } else {
          path.lineTo(x, y + dy);
        }
      }

      if (isActive) {
        final glowPaint = Paint()
          ..color = stringColor.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = wavePaint.strokeWidth + 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawPath(path, glowPaint);
      }

      canvas.drawPath(path, wavePaint);
    }

    // 4. Center watermark badge (subtle vintage stage emblem)
    final span = TextSpan(
      text: 'ROYAL ALBERT HALL • FEB 24, 1969',
      style: TextStyle(
        color: StudioColors.ivory.withValues(alpha: 0.18),
        fontSize: 10.5,
        letterSpacing: 3.0,
        fontWeight: FontWeight.w600,
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset((size.width - tp.width) / 2, size.height * 0.14));
  }

  @override
  bool shouldRepaint(covariant _StageBackdropPainter oldDelegate) {
    return oldDelegate.positionSec != positionSec ||
        oldDelegate.event.id != event.id ||
        oldDelegate.isPlaying != isPlaying;
  }
}
