import 'dart:js_interop';

import '../../domain/models/guitar_note.dart';
import 'guitar_synth_service.dart';

@JS('LittleWingBridge.playGuitarNotesDetailed')
external void _jsPlayGuitarNotesDetailed(
  JSString midiCsv,
  JSString targetMidiCsv,
  JSString techCsv,
  JSString vibHzCsv,
  JSString vibCentsCsv,
  JSNumber durationSec,
);

class _WebGuitarSynthService implements GuitarSynthService {
  @override
  void playNotes(List<GuitarNote> notes, {double durationSec = 1.0}) {
    if (notes.isEmpty) return;
    final midiCsv = notes.map((n) => n.midiPitchEb.toString()).join(',');
    final targetMidiCsv = notes
        .map((n) => n.targetMidiPitchEb.toStringAsFixed(2))
        .join(',');
    final techCsv = notes.map((n) => n.technique.name).join(',');
    final vibHzCsv = notes.map((n) => n.vibratoHz.toStringAsFixed(2)).join(',');
    final vibCentsCsv = notes.map((n) => n.vibratoCents.toString()).join(',');
    try {
      _jsPlayGuitarNotesDetailed(
        midiCsv.toJS,
        targetMidiCsv.toJS,
        techCsv.toJS,
        vibHzCsv.toJS,
        vibCentsCsv.toJS,
        durationSec.toJS,
      );
    } catch (_) {
      // Ignore if audio context is blocked before first user gesture.
    }
  }
}

GuitarSynthService createPlatformGuitarSynth() => _WebGuitarSynthService();
