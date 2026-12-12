/// Independent per-string polyphonic guitar note event with exact audio-locked
/// onset timestamp and real measured acoustic sustain duration.
///
/// Unlike monophonic step events, [PolyNote] entries on different strings freely
/// overlap in time so thumb-over bass notes, ringing chord tones, and fast
/// upper-string arpeggios/hammer-ons appear and sustain exactly as played.
library;

import 'guitar_note.dart';

class PolyNote {
  const PolyNote({
    required this.stringNumber,
    required this.fret,
    required this.finger,
    required this.startSec,
    required this.durationSec,
    this.technique = GuitarTechnique.normal,
    this.linkedFromPrevOnString = false,
    this.centsOffset = 0,
    this.isAccent = false,
  }) : assert(stringNumber >= 1 && stringNumber <= 6),
       assert(fret >= 0 && fret <= 22);

  /// Guitar string 1 (high eb) through 6 (low Eb).
  final int stringNumber;

  /// Fret number 0..22.
  final int fret;

  /// Recommended left-hand finger (`T`, `1`-`4`, or `0` open).
  final FretFinger finger;

  /// Exact audio-locked attack timestamp in seconds.
  final double startSec;

  /// Real acoustic sustain duration in seconds (clipped by next attack on same string).
  final double durationSec;

  /// Expressive guitar technique (hammer-on, pull-off, slide, bend, harmonic, etc.).
  final GuitarTechnique technique;

  /// True when slurred/slid directly from the previous note on this same string.
  final bool linkedFromPrevOnString;

  /// Measured micro-intonation offset / bend excursion in cents.
  final int centsOffset;

  /// Strong melodic or rhythmic attack emphasis.
  final bool isAccent;

  double get endSec => startSec + durationSec;

  /// Converts to a [GuitarNote] for Web Audio auditioning & pitch formatting.
  GuitarNote toGuitarNote() => GuitarNote(
    stringNumber: stringNumber,
    fret: fret,
    finger: finger,
    technique: technique,
    centsOffset: centsOffset,
    isAccent: isAccent,
  );

  /// Concise tablature token matching editorial pro notation (`7`, `h10`, `p7`, `/6`, `\5`, `<12>`, `15b`).
  String get tabToken => switch (technique) {
    GuitarTechnique.deadMute || GuitarTechnique.rake => '×',
    GuitarTechnique.ghostNote => '(×)',
    GuitarTechnique.harmonic => '<$fret>',
    GuitarTechnique.hammerOn || GuitarTechnique.graceHammer => 'h$fret',
    GuitarTechnique.pullOff || GuitarTechnique.gracePull => 'p$fret',
    GuitarTechnique.slideUp || GuitarTechnique.graceSlideIn => '/$fret',
    GuitarTechnique.slideDown => '\\$fret',
    GuitarTechnique.bendQuarter => '${fret}b¼',
    GuitarTechnique.bendHalf => '${fret}b½',
    GuitarTechnique.bendFull || GuitarTechnique.bendOneHalf => '${fret}b',
    GuitarTechnique.vibrato => '$fret~',
    _ => '$fret',
  };

  /// Fretboard badge label (`T`, `1`-`4`, `0`, `×`).
  String get fingerBadge {
    if (technique == GuitarTechnique.deadMute ||
        technique == GuitarTechnique.rake ||
        technique == GuitarTechnique.ghostNote) {
      return '×';
    }
    return switch (finger) {
      FretFinger.open => '0',
      FretFinger.thumb => 'T',
      FretFinger.indexFinger => '1',
      FretFinger.middle => '2',
      FretFinger.ring => '3',
      FretFinger.pinky => '4',
    };
  }
}
