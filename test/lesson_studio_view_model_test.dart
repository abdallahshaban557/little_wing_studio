import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/data/repositories/little_wing_repository.dart';
import 'package:little_wing_studio/data/services/guitar_synth_service.dart';
import 'package:little_wing_studio/data/services/video_bridge_service.dart';
import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/playback_state.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

class _FakeVideoBridge implements VideoBridgeService {
  _FakeVideoBridge({this.embedded = false});

  final bool embedded;
  ExternalMediaState fakeState = ExternalMediaState.paused;
  double? fakeTime = 0.0;
  double seekedTo = 0;
  double rate = 1.0;
  String? mountedAudioUrl;

  @override
  bool get supportsEmbeddedVideo => embedded;

  @override
  void mountDirectAudio(String audioUrl) {
    mountedAudioUrl = audioUrl;
  }

  @override
  Widget buildYoutubeView({required String videoId}) => const SizedBox.shrink();

  @override
  Widget buildLocalVideoView({required String blobUrl}) =>
      const SizedBox.shrink();

  @override
  void pickLocalVideoFile(
    void Function(String blobUrl, String fileName) onPicked,
  ) {}

  @override
  void play() => fakeState = ExternalMediaState.playing;

  @override
  void pause() => fakeState = ExternalMediaState.paused;

  @override
  void seekTo(double seconds) {
    seekedTo = seconds;
    fakeTime = seconds;
  }

  @override
  void setPlaybackRate(double r) => rate = r;

  @override
  double? getCurrentTime() => fakeTime;

  @override
  double? getDuration() => LittleWingRepository.totalDurationSec;

  @override
  ExternalMediaState get mediaState => fakeState;

  @override
  bool get isMediaPlaying => fakeState == ExternalMediaState.playing;
}

class _FakeSynthService implements GuitarSynthService {
  final List<List<GuitarNote>> playedBatches = [];

  @override
  void playNotes(List<GuitarNote> notes, {double durationSec = 1.2}) {
    playedBatches.add(notes);
  }
}

void main() {
  group('LessonStudioViewModel', () {
    late _FakeSynthService synth;
    late LessonStudioViewModel vm;

    setUp(() {
      synth = _FakeSynthService();
      vm = LessonStudioViewModel(
        repository: const LittleWingRepository(),
        videoBridge: _FakeVideoBridge(),
        synthService: synth,
      );
    });

    tearDown(() {
      vm.dispose();
    });

    test('steps note-by-note forward and backward with synth auditioning', () {
      expect(vm.state.activeEventIndex, 0);
      vm.stepNextEvent();
      expect(vm.state.activeEventIndex, 1);
      expect(synth.playedBatches.length, 1);

      vm.stepNextEvent();
      expect(vm.state.activeEventIndex, 2);

      vm.stepPreviousEvent();
      expect(vm.state.activeEventIndex, 1);
    });

    test('jumps and loops sections cleanly', () {
      final solo = vm.sections.last;
      vm.loopSection(solo);

      expect(vm.state.loopEnabled, isTrue);
      expect(vm.state.loopStartSec, solo.startSec);
      expect(vm.state.loopEndSec, solo.endSec);
      expect(vm.state.selectedSectionId, solo.id);

      vm.clearLoop();
      expect(vm.state.loopEnabled, isFalse);
      expect(vm.state.loopStartSec, isNull);
    });

    test('toggles display preferences and playback rate', () {
      vm.setPlaybackRate(0.5);
      expect(vm.state.playbackRate, 0.5);

      vm.setFretLabelMode(FretLabelMode.interval);
      expect(vm.state.fretLabelMode, FretLabelMode.interval);

      vm.toggleVideoAnnotations();
      expect(vm.state.showVideoAnnotations, isFalse);

      vm.toggleScaleGhost();
      expect(vm.state.showScaleGhost, isFalse);

      vm.setSyncOffset(0.15);
      expect(vm.state.syncOffsetSec, 0.15);
    });

    test('pins piecewise rubato warp anchors directly to external video head and resets cleanly', () {
      final bridge = _FakeVideoBridge(embedded: true)..fakeTime = 47.2;
      final extVm = LessonStudioViewModel(
        repository: const LittleWingRepository(),
        videoBridge: bridge,
        synthService: synth,
      );
      addTearDown(extVm.dispose);

      // Switch to RAH '69 direct master audio source and verify HTML5 mount.
      extVm.selectSource(extVm.sources[1]);
      expect(
        bridge.mountedAudioUrl,
        LittleWingRepository.rah1969MasterAudioUrl,
      );

      // Verify editorial concert-pitch chord transposition (Em -> E♭m) & next chord.
      expect(extVm.currentShapeSymbol, 'Em');
      expect(extVm.currentConcertChordSymbol, 'E♭m');
      expect(extVm.nextChordSymbol, 'G');

      // Jump to Verse 1 while video is at 36.2s, then pin anchor.
      extVm.jumpToSection(extVm.sections[2]);
      bridge.fakeTime = 36.2;
      extVm.pinWarpAnchorAtVideoHead();

      expect(extVm.state.userAnchorCount, 1);
      expect(
        extVm.state.warpMap.mediaToScore(36.2),
        closeTo(extVm.activeEvent.startSec, 0.05),
      );

      extVm.resetWarpAnchors();
      expect(extVm.state.userAnchorCount, 0);
    });
  });
}
