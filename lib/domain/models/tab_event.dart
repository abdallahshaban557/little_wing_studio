/// Timestamped atomic note, grace-note ornament, double-stop, or chord event
/// synced across the live performance video, fretboard, and scrolling tab.
library;

import 'guitar_note.dart';
import 'video_annotation.dart';

class TabEvent {
  const TabEvent({
    required this.id,
    required this.sectionId,
    required this.measure,
    required this.beat,
    required this.startSec,
    required this.durationSec,
    required this.chordSymbol,
    required this.harmonicFunction,
    required this.notes,
    required this.callout,
    required this.telemetry,
    required this.proTip,
    this.sustainedNotes = const [],
    this.linkedFromPrevious = false,
    this.isSubBeatOrnament = false,
    this.intonationSummary,
    this.lyricCue,
    this.scaleName = 'E Minor Pentatonic',
    this.scalePitchClasses = const [4, 7, 9, 11, 2],
  });

  final String id;
  final String sectionId;
  final int measure;
  final double beat;
  final double startSec;
  final double durationSec;
  final String chordSymbol;
  final String harmonicFunction;

  /// Freshly attacked notes on this beat/sub-beat (at most one per string).
  final List<GuitarNote> notes;

  /// Notes still ringing/held from the previous beat (e.g., Hendrix's thumb
  /// bass or open low Eb pedal sustaining under an upper-string hammer-on).
  final List<GuitarNote> sustainedNotes;

  /// True when this event is slurred/slid/bent directly out of the previous
  /// event on a shared string, triggering cross-column tie connectors.
  final bool linkedFromPrevious;

  /// True for rapid 16th/32nd-note passing ornaments, grace hammers, and ghost
  /// chucks so the tab renders tighter rhythmic spacing and micro-badges.
  final bool isSubBeatOrnament;

  /// Concise summary of Hendrix's micro-intonation on this beat (e.g.,
  /// "+35¢ blue-3rd smear", "55ms grace hammer", "±32¢ wrist vibrato").
  final String? intonationSummary;

  final VideoCallout callout;
  final HandTelemetry telemetry;
  final String proTip;
  final String? lyricCue;

  /// Active scale name for optional fretboard ghost-map overlay.
  final String scaleName;

  /// Relative pitch classes (0=C..11=B, E=4) for fretboard scale overlay.
  final List<int> scalePitchClasses;

  double get endSec => startSec + durationSec;

  bool containsTime(double seconds) => seconds >= startSec && seconds < endSec;

  /// Primary expressive note driving the live Micro-Intonation Pitch Ribbon.
  GuitarNote get primaryExpressiveNote {
    for (final n in notes) {
      if (n.pitchContour != PitchContourType.flat &&
          n.pitchContour != PitchContourType.percussive) {
        return n;
      }
    }
    for (final n in notes) {
      if (n.isAccent) return n;
    }
    return notes.first;
  }

  /// Highest and lowest fretted positions (excluding open strings) to highlight
  /// Hendrix's current neck zone on the fretboard.
  (int, int) get neckPositionSpan {
    final fretted = <int>[
      for (final n in [...notes, ...sustainedNotes])
        if (n.fret > 0 &&
            n.technique != GuitarTechnique.deadMute &&
            n.technique != GuitarTechnique.ghostNote)
          n.fret,
      for (final n in notes)
        if (n.targetFret != null && n.targetFret! > 0) n.targetFret!,
    ];
    if (fretted.isEmpty) {
      return (0, 4);
    }
    fretted.sort();
    return (fretted.first, fretted.last);
  }
}
