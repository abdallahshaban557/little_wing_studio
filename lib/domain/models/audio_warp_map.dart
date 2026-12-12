/// Piecewise multi-anchor audio warp map aligning non-metronomic live concert
/// recordings (like Hendrix's rubato Royal Albert Hall 1969 performance) to
/// exact musical score timestamps.
library;

class WarpAnchor {
  const WarpAnchor({
    required this.scoreSec,
    required this.mediaSec,
    this.label = '',
  });

  /// Canonical timestamp in the Little Wing transcription timeline.
  final double scoreSec;

  /// Actual playback timestamp in the target YouTube / local concert audio.
  final double mediaSec;

  /// Optional human label (e.g. 'Intro I', 'Verse 1 Vocal', 'Solo Start').
  final String label;
}

class AudioWarpMap {
  const AudioWarpMap({required this.anchors});

  /// Identity 1:1 mapping for offline Stage Synth mode.
  static const AudioWarpMap identity = AudioWarpMap(
    anchors: [
      WarpAnchor(scoreSec: 0.0, mediaSec: 0.0, label: 'Start'),
      WarpAnchor(scoreSec: 196.0, mediaSec: 196.0, label: 'End'),
    ],
  );

  /// Ordered anchor points sorted by [scoreSec] (and monotonically increasing
  /// in [mediaSec]).
  final List<WarpAnchor> anchors;

  /// Maps a raw external video/audio timestamp into canonical score time.
  double mediaToScore(double mediaSec, {double fineOffsetSec = 0.0}) {
    final adjusted = mediaSec + fineOffsetSec;
    if (anchors.length < 2) return adjusted.clamp(0.0, 999.0);

    if (adjusted <= anchors.first.mediaSec) {
      final delta = adjusted - anchors.first.mediaSec;
      return (anchors.first.scoreSec + delta).clamp(0.0, 999.0);
    }

    for (var i = 0; i < anchors.length - 1; i++) {
      final a = anchors[i];
      final b = anchors[i + 1];
      if (adjusted <= b.mediaSec) {
        final span = b.mediaSec - a.mediaSec;
        if (span <= 0.0001) return a.scoreSec;
        final t = (adjusted - a.mediaSec) / span;
        return a.scoreSec + t * (b.scoreSec - a.scoreSec);
      }
    }

    final last = anchors.last;
    return (last.scoreSec + (adjusted - last.mediaSec)).clamp(0.0, 999.0);
  }

  /// Maps a canonical score timestamp into the target media playback position.
  double scoreToMedia(double scoreSec, {double fineOffsetSec = 0.0}) {
    if (anchors.length < 2) {
      return (scoreSec - fineOffsetSec).clamp(0.0, 999.0);
    }

    double rawMedia;
    if (scoreSec <= anchors.first.scoreSec) {
      rawMedia = anchors.first.mediaSec + (scoreSec - anchors.first.scoreSec);
    } else if (scoreSec >= anchors.last.scoreSec) {
      rawMedia = anchors.last.mediaSec + (scoreSec - anchors.last.scoreSec);
    } else {
      rawMedia = scoreSec;
      for (var i = 0; i < anchors.length - 1; i++) {
        final a = anchors[i];
        final b = anchors[i + 1];
        if (scoreSec <= b.scoreSec) {
          final span = b.scoreSec - a.scoreSec;
          final t = span <= 0.0001 ? 0.0 : (scoreSec - a.scoreSec) / span;
          rawMedia = a.mediaSec + t * (b.mediaSec - a.mediaSec);
          break;
        }
      }
    }

    return (rawMedia - fineOffsetSec).clamp(0.0, 999.0);
  }

  /// Returns a new [AudioWarpMap] with an anchor inserted or updated at
  /// [scoreSec] -> [mediaSec], preserving strict monotonicity.
  AudioWarpMap withPinnedAnchor({
    required double scoreSec,
    required double mediaSec,
    String label = 'User Anchor',
  }) {
    final updated = <WarpAnchor>[];
    var inserted = false;

    for (final existing in anchors) {
      // Replace any existing anchor within 2.5 seconds of this score position.
      if ((existing.scoreSec - scoreSec).abs() < 2.5) {
        if (!inserted) {
          updated.add(
            WarpAnchor(scoreSec: scoreSec, mediaSec: mediaSec, label: label),
          );
          inserted = true;
        }
        continue;
      }
      updated.add(existing);
    }

    if (!inserted) {
      updated.add(
        WarpAnchor(scoreSec: scoreSec, mediaSec: mediaSec, label: label),
      );
    }

    updated.sort((a, b) => a.scoreSec.compareTo(b.scoreSec));

    // Enforce monotonic mediaSec so backward jumps can never occur between anchors.
    final sanitized = <WarpAnchor>[];
    for (final anchor in updated) {
      if (sanitized.isEmpty ||
          anchor.mediaSec > sanitized.last.mediaSec + 0.1) {
        sanitized.add(anchor);
      }
    }

    return AudioWarpMap(anchors: List.unmodifiable(sanitized));
  }
}
