import '../../domain/models/guitar_note.dart';
import 'guitar_synth_service.dart';

class _StubGuitarSynthService implements GuitarSynthService {
  @override
  void playNotes(List<GuitarNote> notes, {double durationSec = 1.2}) {
    // Non-web platforms run silently unless paired with external audio.
  }
}

GuitarSynthService createPlatformGuitarSynth() => _StubGuitarSynthService();
