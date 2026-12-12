/// Annotation models overlaid on top of the live video frame and shown in the
/// pro guitarist masterclass inspector.
library;

enum AnnotationCategory { voicing, articulation, phrasing, tone, liveVariation }

class VideoCallout {
  const VideoCallout({
    required this.headline,
    required this.detail,
    required this.category,
    this.anchorX = 0.5,
    this.anchorY = 0.28,
    this.pointerLabel,
  });

  final String headline;
  final String detail;
  final AnnotationCategory category;

  /// Normalized focal point on the 16:9 stage (0.0 to 1.0) for the floating
  /// reticle / editorial callout indicator.
  final double anchorX;
  final double anchorY;

  /// Short badge next to the focal marker (e.g. 'Fretboard Hand', 'Thumb Wrap').
  final String? pointerLabel;

  String get categoryLabel => switch (category) {
    AnnotationCategory.voicing => 'CHORD VOICING',
    AnnotationCategory.articulation => 'ARTICULATION',
    AnnotationCategory.phrasing => 'PHRASING',
    AnnotationCategory.tone => 'TONE & DYNAMICS',
    AnnotationCategory.liveVariation => 'RAH \'69 LIVE',
  };
}

class HandTelemetry {
  const HandTelemetry({
    required this.pickupPosition,
    required this.leftHandGrip,
    required this.rightHandAttack,
    required this.dynamicMarking,
    this.ampContext = 'Marshall Super Lead • Edge of Breakup',
  });

  final String pickupPosition;
  final String leftHandGrip;
  final String rightHandAttack;
  final String dynamicMarking;
  final String ampContext;
}
