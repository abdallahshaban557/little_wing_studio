/// Musical primitives representing individual notes and Hendrix-specific
/// articulations on a 6-string electric guitar tuned a half-step down (Eb).
library;

enum GuitarTechnique {
  normal,
  hammerOn,
  pullOff,
  slideUp,
  slideDown,
  bendHalf,
  bendFull,
  bendOneHalf,
  preBendRelease,
  vibrato,
  harmonic,
  deadMute,
  rake,
  thumbBass,
}

enum FretFinger { open, thumb, indexFinger, middle, ring, pinky }

class GuitarNote {
  const GuitarNote({
    required this.stringNumber,
    required this.fret,
    this.finger = FretFinger.indexFinger,
    this.technique = GuitarTechnique.normal,
    this.targetFret,
    this.intervalLabel,
    this.isAccent = false,
  }) : assert(stringNumber >= 1 && stringNumber <= 6),
       assert(fret >= 0 && fret <= 22);

  /// 1 = high e (Eb4), 6 = low E (Eb2).
  final int stringNumber;

  /// Fret number (0 = open string, up to 22 for vintage Stratocaster).
  final int fret;

  /// Left-hand finger used by Hendrix (T = thumb-over neck).
  final FretFinger finger;

  /// Expressive articulation applied to this note.
  final GuitarTechnique technique;

  /// Destination fret for slides, hammer-ons, pull-offs, or target pitch of bends.
  final int? targetFret;

  /// Scale or chord degree relative to current harmony (e.g. 'R', 'b3', '9').
  final String? intervalLabel;

  /// Whether this note carries melodic/rhythmic emphasis.
  final bool isAccent;

  /// Open-string MIDI pitches in Eb standard tuning (Eb4 down to Eb2).
  /// Indexed by `stringNumber - 1`.
  static const List<int> ebOpenMidi = [63, 58, 54, 49, 44, 39];

  /// Open-string MIDI pitches in standard tuning (E4 down to E2).
  static const List<int> standardOpenMidi = [64, 59, 55, 50, 45, 40];

  static const List<String> _flatNames = [
    'C',
    'Db',
    'D',
    'Eb',
    'E',
    'F',
    'Gb',
    'G',
    'Ab',
    'A',
    'Bb',
    'B',
  ];

  static const List<String> _sharpNames = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  /// Sounding MIDI note in Hendrix's Eb-standard tuning.
  int get midiPitchEb => ebOpenMidi[stringNumber - 1] + fret;

  /// Relative MIDI note as fingered in standard E tuning.
  int get midiPitchRelative => standardOpenMidi[stringNumber - 1] + fret;

  /// Target MIDI pitch (for bends/slides/slurs) in Eb tuning.
  int? get targetMidiPitchEb {
    if (targetFret != null) {
      return ebOpenMidi[stringNumber - 1] + targetFret!;
    }
    return switch (technique) {
      GuitarTechnique.bendHalf => midiPitchEb + 1,
      GuitarTechnique.bendFull => midiPitchEb + 2,
      GuitarTechnique.bendOneHalf => midiPitchEb + 3,
      _ => null,
    };
  }

  /// Concert pitch name in Eb tuning (e.g. 'Eb', 'Gb').
  String get concertNoteName => _flatNames[midiPitchEb % 12];

  /// Relative note name (treating guitar shapes as E standard, e.g. 'E', 'G').
  String get relativeNoteName => _sharpNames[midiPitchRelative % 12];

  /// Short label for the finger badge on the fretboard.
  String get fingerBadge => switch (finger) {
    FretFinger.open => '0',
    FretFinger.thumb => 'T',
    FretFinger.indexFinger => '1',
    FretFinger.middle => '2',
    FretFinger.ring => '3',
    FretFinger.pinky => '4',
  };

  /// Standard guitar tablature token for this note.
  String get tabToken {
    return switch (technique) {
      GuitarTechnique.deadMute => 'x',
      GuitarTechnique.rake => 'x',
      GuitarTechnique.harmonic => '<$fret>',
      GuitarTechnique.hammerOn =>
        targetFret != null ? '${fret}h$targetFret' : '${fret}h',
      GuitarTechnique.pullOff =>
        targetFret != null ? '${fret}p$targetFret' : '${fret}p',
      GuitarTechnique.slideUp =>
        targetFret != null ? '$fret/$targetFret' : '$fret/',
      GuitarTechnique.slideDown =>
        targetFret != null ? '$fret\\$targetFret' : '$fret\\',
      GuitarTechnique.bendHalf => '${fret}b½',
      GuitarTechnique.bendFull =>
        targetFret != null ? '${fret}b$targetFret' : '${fret}b',
      GuitarTechnique.bendOneHalf => '${fret}b1½',
      GuitarTechnique.preBendRelease => '(${fret + 2})r$fret',
      GuitarTechnique.vibrato => '$fret~',
      GuitarTechnique.thumbBass => '$fret',
      GuitarTechnique.normal => '$fret',
    };
  }

  /// Human-readable technique label for inspector pills.
  String get techniqueLabel => switch (technique) {
    GuitarTechnique.normal => 'Picked',
    GuitarTechnique.hammerOn => 'Hammer-On',
    GuitarTechnique.pullOff => 'Pull-Off',
    GuitarTechnique.slideUp => 'Slide Up',
    GuitarTechnique.slideDown => 'Slide Down',
    GuitarTechnique.bendHalf => '1/2-Step Bend',
    GuitarTechnique.bendFull => 'Full-Step Bend',
    GuitarTechnique.bendOneHalf => '1.5-Step Bend',
    GuitarTechnique.preBendRelease => 'Pre-Bend & Release',
    GuitarTechnique.vibrato => 'Strat Vibrato',
    GuitarTechnique.harmonic => 'Natural Harmonic',
    GuitarTechnique.deadMute => 'Percussive Mute',
    GuitarTechnique.rake => 'Muted Rake',
    GuitarTechnique.thumbBass => 'Thumb-Over Bass',
  };
}
