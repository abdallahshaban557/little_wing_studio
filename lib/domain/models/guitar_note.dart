/// Musical primitives representing individual notes, micro-intonation curves,
/// and Hendrix-specific articulations on a 6-string guitar tuned down 1/2 step (Eb).
library;

enum GuitarTechnique {
  normal,
  hammerOn,
  pullOff,
  graceHammer,
  gracePull,
  slideUp,
  slideDown,
  graceSlideIn,
  bendQuarter,
  bendHalf,
  bendFull,
  bendOneHalf,
  bendAndRelease,
  preBendRelease,
  vibrato,
  harmonic,
  deadMute,
  ghostNote,
  rake,
  thumbBass,
}

enum FretFinger { open, thumb, indexFinger, middle, ring, pinky }

/// Visual pitch contour rendered in the live Micro-Intonation Ribbon.
enum PitchContourType {
  flat,
  curlQuarter,
  bendUp,
  bendRelease,
  preBendDrop,
  slideUp,
  slideDown,
  graceFlick,
  vibratoBloom,
  percussive,
}

class GuitarNote {
  const GuitarNote({
    required this.stringNumber,
    required this.fret,
    this.finger = FretFinger.indexFinger,
    this.technique = GuitarTechnique.normal,
    this.targetFret,
    this.intervalLabel,
    this.isAccent = false,
    this.isGraceNote = false,
    this.centsOffset = 0,
    this.vibratoHz = 0.0,
    this.vibratoCents = 0,
    this.intonationHint,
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

  /// True for rapid 32nd-note ornaments / passing grace notes.
  final bool isGraceNote;

  /// Micro-intonation pitch offset in cents (e.g., +35 for blue-3rd smear,
  /// +50 for quarter-tone curl, +200 for full bend).
  final int centsOffset;

  /// Wrist vibrato oscillation rate in Hz (typical Hendrix: 5.2–6.4 Hz).
  final double vibratoHz;

  /// Peak vibrato pitch excursion in cents (±15¢ subtle to ±38¢ wide cry).
  final int vibratoCents;

  /// Concise pro-guitarist micro-intonation note for this pitch.
  final String? intonationHint;

  /// Open-string MIDI pitches in Eb standard tuning (Eb4 down to Eb2).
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

  /// Effective pitch bend / target excursion in cents for visualizers & synth.
  int get effectiveTargetCents {
    if (centsOffset != 0) return centsOffset;
    if (targetFret != null && targetFret != fret) {
      return (targetFret! - fret) * 100;
    }
    return switch (technique) {
      GuitarTechnique.bendQuarter => 50,
      GuitarTechnique.bendHalf => 100,
      GuitarTechnique.bendFull ||
      GuitarTechnique.bendAndRelease ||
      GuitarTechnique.preBendRelease => 200,
      GuitarTechnique.bendOneHalf => 300,
      _ => 0,
    };
  }

  /// Target MIDI pitch (fractional semitones supported for quarter bends).
  double get targetMidiPitchEb {
    if (targetFret != null &&
        technique != GuitarTechnique.bendQuarter &&
        technique != GuitarTechnique.preBendRelease) {
      return (ebOpenMidi[stringNumber - 1] + targetFret!).toDouble();
    }
    return midiPitchEb + (effectiveTargetCents / 100.0);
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

  /// Pitch contour shape for the live Micro-Intonation Ribbon.
  PitchContourType get pitchContour => switch (technique) {
    GuitarTechnique.bendQuarter => PitchContourType.curlQuarter,
    GuitarTechnique.bendHalf ||
    GuitarTechnique.bendFull ||
    GuitarTechnique.bendOneHalf => PitchContourType.bendUp,
    GuitarTechnique.bendAndRelease => PitchContourType.bendRelease,
    GuitarTechnique.preBendRelease => PitchContourType.preBendDrop,
    GuitarTechnique.slideUp ||
    GuitarTechnique.graceSlideIn => PitchContourType.slideUp,
    GuitarTechnique.slideDown => PitchContourType.slideDown,
    GuitarTechnique.graceHammer ||
    GuitarTechnique.gracePull ||
    GuitarTechnique.hammerOn ||
    GuitarTechnique.pullOff => PitchContourType.graceFlick,
    GuitarTechnique.vibrato => PitchContourType.vibratoBloom,
    GuitarTechnique.deadMute ||
    GuitarTechnique.ghostNote ||
    GuitarTechnique.rake => PitchContourType.percussive,
    GuitarTechnique.normal ||
    GuitarTechnique.harmonic ||
    GuitarTechnique.thumbBass =>
      centsOffset.abs() >= 15
          ? PitchContourType.curlQuarter
          : vibratoCents > 0
          ? PitchContourType.vibratoBloom
          : PitchContourType.flat,
  };

  /// Standard guitar tablature token for this note.
  String get tabToken {
    return switch (technique) {
      GuitarTechnique.deadMute => 'x',
      GuitarTechnique.ghostNote => '(x)',
      GuitarTechnique.rake => 'x',
      GuitarTechnique.harmonic => '<$fret>',
      GuitarTechnique.hammerOn =>
        targetFret != null ? '${fret}h$targetFret' : '${fret}h',
      GuitarTechnique.pullOff =>
        targetFret != null ? '${fret}p$targetFret' : '${fret}p',
      GuitarTechnique.graceHammer =>
        targetFret != null ? '^${fret}h$targetFret' : '^${fret}h',
      GuitarTechnique.gracePull =>
        targetFret != null ? '^${fret}p$targetFret' : '^${fret}p',
      GuitarTechnique.slideUp =>
        targetFret != null ? '$fret/$targetFret' : '$fret/',
      GuitarTechnique.slideDown =>
        targetFret != null ? '$fret\\$targetFret' : '$fret\\',
      GuitarTechnique.graceSlideIn => '/$fret',
      GuitarTechnique.bendQuarter => '${fret}b¼',
      GuitarTechnique.bendHalf => '${fret}b½',
      GuitarTechnique.bendFull =>
        targetFret != null ? '${fret}b$targetFret' : '${fret}b',
      GuitarTechnique.bendOneHalf => '${fret}b1½',
      GuitarTechnique.bendAndRelease =>
        targetFret != null ? '${fret}b${targetFret}r' : '${fret}br',
      GuitarTechnique.preBendRelease => '(${fret + 2})r$fret',
      GuitarTechnique.vibrato => '$fret~',
      GuitarTechnique.thumbBass => '$fret',
      GuitarTechnique.normal => isGraceNote ? '($fret)' : '$fret',
    };
  }

  /// Human-readable technique label for inspector pills.
  String get techniqueLabel => switch (technique) {
    GuitarTechnique.normal => isGraceNote ? 'Grace Note' : 'Picked',
    GuitarTechnique.hammerOn => 'Hammer-On',
    GuitarTechnique.pullOff => 'Pull-Off',
    GuitarTechnique.graceHammer => '32nd Grace Hammer',
    GuitarTechnique.gracePull => '32nd Grace Pull-Off',
    GuitarTechnique.slideUp => 'Slide Up',
    GuitarTechnique.slideDown => 'Slide Down',
    GuitarTechnique.graceSlideIn => 'Grace Slide-In',
    GuitarTechnique.bendQuarter => '1/4-Tone Blues Curl (+50¢)',
    GuitarTechnique.bendHalf => '1/2-Step Bend (+100¢)',
    GuitarTechnique.bendFull => 'Full-Step Bend (+200¢)',
    GuitarTechnique.bendOneHalf => '1.5-Step Sky Bend (+300¢)',
    GuitarTechnique.bendAndRelease => 'Bend & Vocal Release',
    GuitarTechnique.preBendRelease => 'Ghost Pre-Bend & Release',
    GuitarTechnique.vibrato =>
      vibratoCents > 0 ? 'Strat Vibrato (±$vibratoCents¢)' : 'Strat Vibrato',
    GuitarTechnique.harmonic => 'Natural Harmonic',
    GuitarTechnique.deadMute => 'Percussive Mute',
    GuitarTechnique.ghostNote => '16th Ghost Brush',
    GuitarTechnique.rake => 'Muted Rake',
    GuitarTechnique.thumbBass => 'Thumb-Over Bass',
  };
}
