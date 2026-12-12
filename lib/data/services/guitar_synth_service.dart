/// Platform-agnostic interface for auditioning Hendrix guitar notes.
library;

import '../../domain/models/guitar_note.dart';
import 'guitar_synth_service_stub.dart'
    if (dart.library.js_interop) 'guitar_synth_service_web.dart';

abstract class GuitarSynthService {
  void playNotes(List<GuitarNote> notes, {double durationSec = 1.2});
}

GuitarSynthService createGuitarSynthService() => createPlatformGuitarSynth();
