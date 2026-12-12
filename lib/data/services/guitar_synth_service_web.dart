import 'dart:js_interop';

import '../../domain/models/guitar_note.dart';
import 'guitar_synth_service.dart';

@JS('LittleWingBridge.playGuitarNotes')
external void _jsPlayGuitarNotes(
  JSString midiCsv,
  JSString targetCsv,
  JSString techCsv,
  JSNumber durationSec,
);

class _WebGuitarSynthService implements GuitarSynthService {
  @override
  void playNotes(List<GuitarNote> notes, {double durationSec = 1.2}) {
    if (notes.isEmpty) return;
    final midiCsv = notes.map((n) => n.midiPitchEb).join(',');
    final targetCsv = notes
        .map((n) => n.targetMidiPitchEb ?? n.midiPitchEb)
        .join(',');
    final techCsv = notes.map((n) => n.technique.name).join(',');
    try {
      _jsPlayGuitarNotes(
        midiCsv.toJS,
        targetCsv.toJS,
        techCsv.toJS,
        durationSec.toJS,
      );
    } catch (_) {
      // Ignore if audio context is blocked before first user gesture.
    }
  }
}

GuitarSynthService createPlatformGuitarSynth() => _WebGuitarSynthService();
