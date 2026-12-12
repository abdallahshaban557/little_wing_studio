/// MVVM ViewModel coordinating live video/stage playback, piecewise
/// [AudioWarpMap] sync calibration, 60fps YouTube time interpolation, A-B
/// looping, and micro-intonation Web Audio auditioning.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/little_wing_repository.dart';
import '../../../../data/services/guitar_synth_service.dart';
import '../../../../data/services/video_bridge_service.dart';
import '../../../../domain/models/guitar_note.dart';
import '../../../../domain/models/performance_source.dart';
import '../../../../domain/models/playback_state.dart';
import '../../../../domain/models/poly_note.dart';
import '../../../../domain/models/song_section.dart';
import '../../../../domain/models/tab_event.dart';

class LessonStudioViewModel extends ChangeNotifier {
  LessonStudioViewModel({
    required this._repository,
    required this._videoBridge,
    required this._synthService,
  }) {
    _sources = _repository.getPerformanceSources();
    _sections = _repository.getSections();
    _events = _repository.getTabEvents();
    _polyNotes = _repository.getPolyNotes();

    final initialSource = _videoBridge.supportsEmbeddedVideo
        ? _sources.first
        : _sources.last;

    _state = StudioPlaybackState(
      activeSource: initialSource,
      warpMap: initialSource.warpMap,
      positionSec: 0.0,
      totalDurationSec: LittleWingRepository.totalDurationSec,
      syncOffsetSec: initialSource.defaultSyncOffsetSec,
      synthAudioEnabled: initialSource.mode == PerformanceMode.interactiveStage,
      activeEventIndex: 0,
      selectedSectionId: _sections.first.id,
    );

    if (_videoBridge.supportsEmbeddedVideo) {
      if (initialSource.mode == PerformanceMode.directAudioStage &&
          initialSource.directAudioUrl != null) {
        _videoBridge.mountDirectAudio(initialSource.directAudioUrl!);
      }
      _startClock();
    }
  }

  final LittleWingRepository _repository;
  final VideoBridgeService _videoBridge;
  final GuitarSynthService _synthService;

  late final List<PerformanceSource> _sources;
  late final List<SongSection> _sections;
  late final List<TabEvent> _events;
  late final List<PolyNote> _polyNotes;
  late StudioPlaybackState _state;

  /// Vsync-driven high-frequency playhead notifier consumed directly by
  /// [CustomPainter] repaint listeners so the 60/120Hz scrolling tab and
  /// fretboard never rebuild the surrounding widget tree or YouTube iframe.
  final ValueNotifier<double> playheadSec = ValueNotifier<double>(0.0);
  bool _vsyncAttached = false;
  int _lastNotifiedWholeSec = 0;

  Timer? _clockTimer;
  DateTime? _lastTickAt;
  String? _lastAuditionedEventId;

  // 60fps Edge-Triggered Monotonic Phase-Locked Loop (PLL) state for jitter-free
  // YouTube & HTML5 audio sync: advances cleanly at wall-clock dt between
  // YouTube's ~250ms postMessage updates so stale samples never drag the
  // playhead backwards!
  double? _pllMediaTime;
  double? _lastRawMediaTime;
  DateTime? _pllLastTickAt;
  DateTime? _suppressExternalOverrideUntil;

  // Momentarily highlighted note from inspector/fretboard clicks.
  GuitarNote? _highlightedNote;
  Timer? _highlightClearTimer;

  VideoBridgeService get videoBridge => _videoBridge;
  StudioPlaybackState get state => _state;
  List<PerformanceSource> get sources => _sources;
  List<SongSection> get sections => _sections;
  List<TabEvent> get events => _events;
  List<PolyNote> get polyNotes => _polyNotes;
  GuitarNote? get highlightedNote => _highlightedNote;

  /// Called by [LessonStudioScreen] when its browser-vsync [Ticker] attaches
  /// so the fallback Dart [Timer] pauses and rendering stays 100% vsync-locked.
  void setVsyncAttached(bool attached) {
    _vsyncAttached = attached;
    if (attached) {
      _clockTimer?.cancel();
      _clockTimer = null;
    } else if (_state.isPlaying || isUsingExternalVideo) {
      _startClock();
    }
  }

  /// Invoked every browser `requestAnimationFrame` vsync tick (60–120Hz).
  void onVsyncFrame() => _onClockTick();

  TabEvent get activeEvent =>
      _events[_state.activeEventIndex.clamp(0, _events.length - 1)];

  TabEvent? get previousEvent =>
      _state.activeEventIndex > 0 ? _events[_state.activeEventIndex - 1] : null;

  TabEvent? get upcomingEvent => _state.activeEventIndex + 1 < _events.length
      ? _events[_state.activeEventIndex + 1]
      : null;

  /// Up to 2 recently attacked events within the last 0.75s for fretboard
  /// comet-trail decay during rapid single-note cascades.
  List<TabEvent> get recentTrailEvents {
    final idx = _state.activeEventIndex;
    final pos = _state.positionSec;
    final trail = <TabEvent>[];
    for (var offset = 1; offset <= 2; offset++) {
      final prevIdx = idx - offset;
      if (prevIdx < 0) break;
      final prev = _events[prevIdx];
      if (pos - prev.startSec <= 0.75) {
        trail.add(prev);
      }
    }
    return trail;
  }

  SongSection get activeSection {
    return _sections.firstWhere(
      (s) => s.id == _state.selectedSectionId,
      orElse: () => _sections.first,
    );
  }

  /// Concise top-left video chapter badge (e.g., `01 / INTRO`).
  String get activeSectionBadge {
    final idx = _sections.indexWhere((s) => s.id == _state.selectedSectionId);
    final numStr = ((idx >= 0 ? idx : 0) + 1).toString().padLeft(2, '0');
    final label = switch (_state.selectedSectionId) {
      'intro_1' => 'INTRO',
      'intro_2' => 'INTRO II',
      'verse_1' => 'VERSE 1',
      'verse_2' => 'VERSE 2',
      'solo_1' => 'SOLO I',
      'solo_2' => 'SOLO II',
      'coda' => 'CODA',
      _ => 'LIVE',
    };
    return '$numStr / $label';
  }

  /// Compact relative chord shape label (e.g., `Em`, `G`, `Am`, `Bm7`).
  String get currentShapeSymbol => _compactChord(activeEvent.chordSymbol);

  /// Concert-pitch chord sounding a half-step lower in Eb standard tuning.
  String get currentConcertChordSymbol =>
      _transposeDownHalfStep(currentShapeSymbol);

  /// Next upcoming distinct chord shape for the editorial card's `NEXT` slot.
  String get nextChordSymbol {
    final curr = currentShapeSymbol;
    for (var i = _state.activeEventIndex + 1; i < _events.length; i++) {
      final candidate = _compactChord(_events[i].chordSymbol);
      if (candidate != curr) return candidate;
    }
    return 'Em9';
  }

  /// Concise, poetic pro-guitarist coaching headline & 2-line instruction
  /// tailored to the current measure/chord for the cream editorial card.
  ({String title, String body}) get editorialInsight {
    final ev = activeEvent;
    final m = ev.measure;
    final chord = currentShapeSymbol;
    if (ev.sectionId == 'intro_1') {
      if (m == 1) {
        return (
          title: 'Launch from the 12th fret',
          body: 'Brush the muted lower strings, chime fret 12, then slide smoothly down the low sixth string into the open E♭.',
        );
      }
      if (m == 2) {
        return (
          title: 'Wrap the thumb, free the pinky',
          body: 'Clamp fret 3 on the sixth string with your thumb so your ring and pinky can hammer the 6th and 9th ornaments above it.',
        );
      }
      if (m == 3) {
        return (
          title: 'Hammer inside the 5th-fret barre',
          body: 'Keep the thumb anchored on fret 5 and roll quick 5h7 and 5h8 trills across the upper strings without lifting the grip.',
        );
      }
      if (m == 4) {
        return (
          title: 'Let the open bass pedal ring',
          body: 'Strike the open sixth string and glide up to 7th position for the singing 8h10p8 voice on the second string.',
        );
      }
      if (chord.startsWith('Bbm')) {
        return (
          title: 'Drop the whole grip one fret',
          body: 'Keep the thumb-over minor-7th shape intact and slide chromatically down from fret 7 through fret 6 into Am.',
        );
      }
      return (
        title: 'Thumb first, then arpeggiate',
        body: 'Strike the 7th-fret thumb bass alone, hold the index barre across D–G–B, and flick the pinky onto 7h10.',
      );
    }
    if (ev.sectionId == 'intro_2') {
      if (chord.startsWith('Am')) {
        return (
          title: 'Turn the chord inside out',
          body: 'Land cleanly on fret 5, then prepare to move the bass to fret 3 on the fifth string while keeping fret 5 ringing above it.',
        );
      }
      if (chord == 'C' && m == 6) {
        return (
          title: 'Gospel lift on the second string',
          body: 'Hold the A-shape barre at fret 5 with root on 5:3 and flick your pinky onto fret 6 for a crisp sus4 release.',
        );
      }
      if (chord == 'G') {
        return (
          title: 'Walk down into warm resonance',
          body: 'Pass through B on the fifth string into the thumb-over G grip, letting the high 9th chime ring out cleanly.',
        );
      }
      if (chord.startsWith('Fmaj')) {
        return (
          title: 'Stretch the pinky for the bell',
          body: 'Wrap your thumb over fret 1, let the open G string bloom, and reach your pinky to fret 5 on the top string.',
        );
      }
      if (chord == 'C') {
        return (
          title: 'Open C launchpad into D',
          body: 'Let the open G ring between the bass root and upper dyad so the whole shape glides effortlessly up two frets.',
        );
      }
      if (chord.startsWith('D')) {
        return (
          title: 'Let the open G drone bloom',
          body: 'Slide the open-C shape up to fret 5 so the unfretted G string drones beneath the 2/4 slide melody.',
        );
      }
      return (
        title: 'Chime the 12th-fret harmonics',
        body: 'Touch lightly directly over the 12th fretwire as Mitch Mitchell rolls in on snare, then play the 4-note pickup into Verse 1.',
      );
    }
    if (ev.sectionId == 'verse_1') {
      return (
        title: 'Answer the vocal with glassy fills',
        body: 'Roll the Strat volume back near 7 and weave single-note double-stops between the lyric phrases without crowding the pocket.',
      );
    }
    if (ev.sectionId == 'verse_2') {
      return (
        title: 'Swell the volume toward overdrive',
        body: 'Open the guitar volume knob from 8 to 10 across this chorus, pushing the Marshall from warm chime into singing sustain.',
      );
    }
    if (ev.sectionId == 'solo_1') {
      return (
        title: 'Sing every bend like a voice',
        body: 'Anchor in the 12th-to-17th fret E minor pentatonic box and lean into full-step vocal bends with wide wrist vibrato.',
      );
    }
    if (ev.sectionId == 'solo_2') {
      return (
        title: 'Soar into the live-only climax',
        body: 'Push past the studio fade-out into upper-register sky bends and oblique double-stops with full Marshall sustain.',
      );
    }
    return (
      title: 'Taper back to the Em9 harp coda',
      body: 'Roll the Strat volume down smoothly as the descending pentatonic cascade resolves into a quiet arpeggiated Em9 shimmer.',
    );
  }

  static String _compactChord(String raw) {
    final first = raw.split('→').first.split('(').first.trim();
    if (first == 'Am7' || first == 'Am11') return 'Am';
    if (first == 'Em7') return 'Em';
    if (first == 'G6') return 'G';
    return first;
  }

  static String _transposeDownHalfStep(String chord) {
    const map = [
      ('Bbm', 'Am'),
      ('Bm', 'B♭m'),
      ('Am', 'A♭m'),
      ('Em', 'E♭m'),
      ('Fmaj', 'Emaj'),
      ('Dadd', 'D♭add'),
      ('G', 'G♭'),
      ('C', 'B'),
      ('D', 'D♭'),
      ('F', 'E'),
      ('A', 'A♭'),
      ('B', 'B♭'),
      ('E', 'E♭'),
    ];
    for (final (prefix, replacement) in map) {
      if (chord.startsWith(prefix)) {
        return '$replacement${chord.substring(prefix.length)}';
      }
    }
    return chord;
  }

  /// Fraction (0.0..1.0) of progress within the active [TabEvent].
  double get activeEventProgress {
    final ev = activeEvent;
    if (ev.durationSec <= 0) return 0.0;
    return ((_state.positionSec - ev.startSec) / ev.durationSec).clamp(
      0.0,
      1.0,
    );
  }

  bool get isUsingExternalVideo =>
      _videoBridge.supportsEmbeddedVideo &&
      _state.activeSource.mode != PerformanceMode.interactiveStage;

  void togglePlayPause() {
    if (_state.isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void play() {
    if (_state.isPlaying) return;
    _lastTickAt = DateTime.now();
    _state = _state.copyWith(isPlaying: true);

    if (isUsingExternalVideo) {
      _suppressExternalOverrideUntil = DateTime.now().add(
        const Duration(milliseconds: 650),
      );
      _videoBridge.setPlaybackRate(_state.playbackRate);
      _videoBridge.seekTo(_mediaTimeForSongTime(_state.positionSec));
      _videoBridge.play();
    } else if (_state.synthAudioEnabled) {
      _auditionEventIfNew(activeEvent);
    }

    _startClock();
    notifyListeners();
  }

  void pause() {
    if (!_state.isPlaying) return;
    _lastTickAt = null;
    _pllMediaTime = null;
    _lastRawMediaTime = null;
    _pllLastTickAt = null;
    _state = _state.copyWith(isPlaying: false);

    if (isUsingExternalVideo) {
      _suppressExternalOverrideUntil = DateTime.now().add(
        const Duration(milliseconds: 450),
      );
      _videoBridge.pause();
    } else {
      _clockTimer?.cancel();
      _clockTimer = null;
    }
    notifyListeners();
  }

  void seekTo(double seconds, {bool audition = false}) {
    final clamped = seconds.clamp(0.0, _state.totalDurationSec);
    final nextIndex = _findEventIndexForTime(clamped);
    final nextSectionId = _events[nextIndex].sectionId;

    _state = _state.copyWith(
      positionSec: clamped,
      activeEventIndex: nextIndex,
      selectedSectionId: nextSectionId,
    );
    playheadSec.value = clamped;
    _lastNotifiedWholeSec = clamped.floor();

    if (isUsingExternalVideo) {
      final mediaTarget = _mediaTimeForSongTime(clamped);
      _pllMediaTime = mediaTarget;
      _lastRawMediaTime = null;
      _pllLastTickAt = DateTime.now();
      _suppressExternalOverrideUntil = DateTime.now().add(
        const Duration(milliseconds: 500),
      );
      _videoBridge.seekTo(mediaTarget);
    }

    if (audition && _state.synthAudioEnabled) {
      _lastAuditionedEventId = _events[nextIndex].id;
      _synthService.playNotes(
        _events[nextIndex].notes,
        durationSec: _events[nextIndex].durationSec / _state.playbackRate,
      );
    }

    notifyListeners();
  }

  void seekToEvent(int index, {bool audition = true}) {
    if (_events.isEmpty) return;
    final safeIndex = index.clamp(0, _events.length - 1);
    final target = _events[safeIndex];
    seekTo(target.startSec + 0.005, audition: audition);
  }

  void stepNextEvent() {
    pause();
    final nextIdx = (_state.activeEventIndex + 1).clamp(0, _events.length - 1);
    seekToEvent(nextIdx, audition: true);
  }

  void stepPreviousEvent() {
    pause();
    final prevIdx = (_state.activeEventIndex - 1).clamp(0, _events.length - 1);
    seekToEvent(prevIdx, audition: true);
  }

  double _firstEventStartForSection(SongSection section) {
    final idx = _events.indexWhere((e) => e.sectionId == section.id);
    return idx >= 0 ? _events[idx].startSec : section.startSec;
  }

  void jumpToSection(SongSection section) {
    seekTo(
      _firstEventStartForSection(section) + 0.005,
      audition: !_state.isPlaying,
    );
  }

  void loopSection(SongSection section) {
    _state = _state.copyWith(
      loopEnabled: true,
      loopStartSec: section.startSec,
      loopEndSec: section.endSec,
    );
    seekTo(_firstEventStartForSection(section) + 0.005, audition: false);
  }

  void setPlaybackRate(double rate) {
    final clamped = rate.clamp(0.25, 1.5);
    _state = _state.copyWith(playbackRate: clamped);
    if (isUsingExternalVideo) {
      _videoBridge.setPlaybackRate(clamped);
    }
    notifyListeners();
  }

  /// Micro fine-offset nudge (supports ±50ms precision transient alignment).
  void setSyncOffset(double offsetSec) {
    final clamped = offsetSec.clamp(-15.0, 15.0);
    _state = _state.copyWith(syncOffsetSec: clamped);
    if (isUsingExternalVideo) {
      final raw = _videoBridge.getCurrentTime();
      if (raw != null && raw >= 0) {
        final nextPos = _songTimeForMediaTime(raw);
        final nextIdx = _findEventIndexForTime(nextPos);
        _state = _state.copyWith(
          positionSec: nextPos,
          activeEventIndex: nextIdx,
          selectedSectionId: _events[nextIdx].sectionId,
        );
      }
    }
    notifyListeners();
  }

  /// Drops a piecewise [WarpAnchor] pinning the currently selected event's
  /// score timestamp directly to the external video's live playback head.
  /// Multiple anchors compensate for real live rubato tempo drift across sections!
  void pinWarpAnchorAtVideoHead() {
    if (!isUsingExternalVideo) return;
    final raw = _videoBridge.getCurrentTime();
    if (raw == null || raw < 0) return;

    final adjustedMedia = raw + _state.syncOffsetSec;
    final updatedMap = _state.warpMap.withPinnedAnchor(
      scoreSec: activeEvent.startSec,
      mediaSec: adjustedMedia,
      label: 'Bar ${activeEvent.measure} (${activeEvent.chordSymbol})',
    );
    _state = _state.copyWith(
      warpMap: updatedMap,
      userAnchorCount: _state.userAnchorCount + 1,
      positionSec: activeEvent.startSec,
    );
    notifyListeners();
  }

  /// Restores the active source's default calibrated [AudioWarpMap].
  void resetWarpAnchors() {
    _state = _state.copyWith(
      warpMap: _state.activeSource.warpMap,
      syncOffsetSec: _state.activeSource.defaultSyncOffsetSec,
      userAnchorCount: 0,
    );
    notifyListeners();
  }

  void toggleLoop() {
    if (_state.loopEnabled) {
      _state = _state.copyWith(loopEnabled: false);
    } else {
      final sec = activeSection;
      _state = _state.copyWith(
        loopEnabled: true,
        loopStartSec: _state.loopStartSec ?? sec.startSec,
        loopEndSec: _state.loopEndSec ?? sec.endSec,
      );
    }
    notifyListeners();
  }

  void setLoopStartAtCurrent() {
    final current = _state.positionSec;
    final currentEnd = _state.loopEndSec;
    _state = _state.copyWith(
      loopEnabled: true,
      loopStartSec: current,
      loopEndSec: (currentEnd == null || currentEnd <= current + 0.5)
          ? (current + 8.0).clamp(0.0, _state.totalDurationSec)
          : currentEnd,
    );
    notifyListeners();
  }

  void setLoopEndAtCurrent() {
    final current = _state.positionSec;
    final currentStart = _state.loopStartSec ?? activeSection.startSec;
    if (current <= currentStart + 0.4) {
      _state = _state.copyWith(
        loopEnabled: true,
        loopStartSec: (current - 4.0).clamp(0.0, _state.totalDurationSec),
        loopEndSec: current,
      );
    } else {
      _state = _state.copyWith(
        loopEnabled: true,
        loopStartSec: currentStart,
        loopEndSec: current,
      );
    }
    notifyListeners();
  }

  void clearLoop() {
    _state = _state.copyWith(loopEnabled: false, clearLoopBounds: true);
    notifyListeners();
  }

  void toggleVideoAnnotations() {
    _state = _state.copyWith(
      showVideoAnnotations: !_state.showVideoAnnotations,
    );
    notifyListeners();
  }

  void toggleScaleGhost() {
    _state = _state.copyWith(showScaleGhost: !_state.showScaleGhost);
    notifyListeners();
  }

  void toggleUpcomingGhost() {
    _state = _state.copyWith(showUpcomingGhost: !_state.showUpcomingGhost);
    notifyListeners();
  }

  void togglePitchDisplay() {
    _state = _state.copyWith(
      useConcertPitchLabels: !_state.useConcertPitchLabels,
    );
    notifyListeners();
  }

  void toggleSynthAudio() {
    _state = _state.copyWith(synthAudioEnabled: !_state.synthAudioEnabled);
    notifyListeners();
  }

  void setFretLabelMode(FretLabelMode mode) {
    _state = _state.copyWith(fretLabelMode: mode);
    notifyListeners();
  }

  void selectSource(PerformanceSource source) {
    pause();
    _pllMediaTime = null;
    _lastRawMediaTime = null;
    _pllLastTickAt = null;
    _state = _state.copyWith(
      activeSource: source,
      warpMap: source.warpMap,
      syncOffsetSec: source.defaultSyncOffsetSec,
      userAnchorCount: 0,
      synthAudioEnabled: source.mode == PerformanceMode.interactiveStage,
    );
    if (isUsingExternalVideo) {
      if (source.mode == PerformanceMode.directAudioStage &&
          source.directAudioUrl != null) {
        _videoBridge.mountDirectAudio(source.directAudioUrl!);
      }
      _startClock();
    }
    notifyListeners();
  }

  void loadCustomYoutube(String rawInput) {
    final id = PerformanceSource.parseYoutubeId(rawInput);
    if (id == null) return;
    final custom = PerformanceSource(
      id: 'custom_yt_$id',
      title: 'Custom Live Performance ($id)',
      venueDate: 'YouTube Embed • Synced Masterclass',
      mode: PerformanceMode.youtubeLive,
      youtubeVideoId: id,
      defaultSyncOffsetSec: 0.0,
      warpMap: _sources.first.warpMap,
      description: 'User-loaded YouTube performance. Use PIN ANCHOR on Bar 1, Verse 1, or Solo to lock rubato tempo drift.',
    );
    selectSource(custom);
  }

  void pickLocalVideo() {
    _videoBridge.pickLocalVideoFile((blobUrl, fileName) {
      final localSource = PerformanceSource(
        id: 'local_${blobUrl.hashCode}',
        title: fileName,
        venueDate: 'Local Concert Video • Frame-Synced',
        mode: PerformanceMode.localVideo,
        localBlobUrl: blobUrl,
        defaultSyncOffsetSec: 0.0,
        warpMap: _sources.first.warpMap,
        description: 'Local video/audio file synced via multi-anchor warp map to Hendrix\'s Little Wing annotations and tab.',
      );
      selectSource(localSource);
    });
  }

  void auditionNote(GuitarNote note) {
    _highlightedNote = note;
    _highlightClearTimer?.cancel();
    _highlightClearTimer = Timer(const Duration(milliseconds: 900), () {
      _highlightedNote = null;
      notifyListeners();
    });
    _synthService.playNotes([note], durationSec: 1.25);
    notifyListeners();
  }

  void auditionCurrentEvent() {
    _synthService.playNotes(
      activeEvent.notes,
      durationSec: activeEvent.durationSec.clamp(0.45, 2.2),
    );
  }

  double _mediaTimeForSongTime(double songSec) =>
      _state.warpMap.scoreToMedia(songSec, fineOffsetSec: _state.syncOffsetSec);

  double _songTimeForMediaTime(double mediaSec) => _state.warpMap
      .mediaToScore(mediaSec, fineOffsetSec: _state.syncOffsetSec)
      .clamp(0.0, _state.totalDurationSec);

  void _startClock() {
    if (_vsyncAttached) return;
    if (_clockTimer != null && _clockTimer!.isActive) return;
    _clockTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _onClockTick(),
    );
  }

  void _onClockTick() {
    final now = DateTime.now();

    if (isUsingExternalVideo) {
      _syncFromExternalVideo(now);
      return;
    }

    if (!_state.isPlaying) return;

    final dt = _lastTickAt == null
        ? 0.016
        : (now.difference(_lastTickAt!).inMicroseconds / 1e6).clamp(0.0, 0.12);
    _lastTickAt = now;

    var nextPos = _state.positionSec + dt * _state.playbackRate;

    if (_state.loopEnabled &&
        _state.loopStartSec != null &&
        _state.loopEndSec != null &&
        nextPos >= _state.loopEndSec!) {
      nextPos = _state.loopStartSec!;
      _lastAuditionedEventId = null;
    }

    if (nextPos >= _state.totalDurationSec) {
      _state = _state.copyWith(
        positionSec: _state.totalDurationSec,
        isPlaying: false,
      );
      playheadSec.value = _state.totalDurationSec;
      _clockTimer?.cancel();
      _clockTimer = null;
      notifyListeners();
      return;
    }

    final nextIndex = _findEventIndexForTime(nextPos);
    final nextEvent = _events[nextIndex];
    final structuralChange =
        nextIndex != _state.activeEventIndex ||
        nextEvent.sectionId != _state.selectedSectionId ||
        nextPos.floor() != _lastNotifiedWholeSec;

    _state = _state.copyWith(
      positionSec: nextPos,
      activeEventIndex: nextIndex,
      selectedSectionId: nextEvent.sectionId,
    );
    playheadSec.value = nextPos;

    if (_state.synthAudioEnabled) {
      _auditionEventIfNew(nextEvent);
    }

    if (structuralChange) {
      _lastNotifiedWholeSec = nextPos.floor();
      notifyListeners();
    }
  }

  void _syncFromExternalVideo(DateTime now) {
    final mediaState = _videoBridge.mediaState;
    final rawTime = _videoBridge.getCurrentTime();
    final wasPlaying = _state.isPlaying;
    final suppressed =
        _suppressExternalOverrideUntil != null &&
        now.isBefore(_suppressExternalOverrideUntil!);

    if (mediaState == ExternalMediaState.buffering) {
      return;
    }

    if (!suppressed) {
      if (mediaState == ExternalMediaState.playing && !_state.isPlaying) {
        _state = _state.copyWith(isPlaying: true);
      } else if ((mediaState == ExternalMediaState.paused ||
              mediaState == ExternalMediaState.ended) &&
          _state.isPlaying) {
        _state = _state.copyWith(isPlaying: false);
        notifyListeners();
        return;
      }
    }

    if (rawTime == null || rawTime < 0) return;

    // Smooth Edge-Triggered Monotonic 60fps Phase-Locked Loop (PLL):
    // YouTube's IFrame API only updates getCurrentTime() roughly every 200-250ms.
    // Free-running at wall-clock dt * playbackRate between fresh samples and
    // correcting phase ONLY when rawTime actually changes eliminates the
    // ~120ms stale-sample lag while keeping zero jitter.
    double smoothMediaTime;
    if (mediaState == ExternalMediaState.playing) {
      final dt = _pllLastTickAt == null
          ? 0.016
          : (now.difference(_pllLastTickAt!).inMicroseconds / 1e6).clamp(
              0.0,
              0.12,
            );
      _pllLastTickAt = now;

      final sampleChanged =
          _lastRawMediaTime == null ||
          (rawTime - _lastRawMediaTime!).abs() > 0.0005;
      if (sampleChanged) {
        _lastRawMediaTime = rawTime;
      }

      if (_pllMediaTime == null) {
        _pllMediaTime = rawTime;
      } else {
        final predicted = _pllMediaTime! + dt * _state.playbackRate;
        if (sampleChanged) {
          final err = rawTime - predicted;
          if (err.abs() > 0.28) {
            // Real user seek inside the YouTube iframe or loop wraparound
            _pllMediaTime = rawTime;
          } else {
            // Crisp phase lock on fresh sample (never moves backwards while playing)
            final corrected = predicted + err * 0.38;
            _pllMediaTime = corrected >= _pllMediaTime!
                ? corrected
                : _pllMediaTime!;
          }
        } else {
          // Stale YouTube sample: free-run cleanly at exact playbackRate
          _pllMediaTime = predicted;
        }
      }
      smoothMediaTime = _pllMediaTime!;
    } else {
      _pllMediaTime = rawTime;
      _lastRawMediaTime = rawTime;
      _pllLastTickAt = now;
      smoothMediaTime = rawTime;
    }

    var nextPos = _songTimeForMediaTime(smoothMediaTime);

    if (_state.isPlaying &&
        _state.loopEnabled &&
        _state.loopStartSec != null &&
        _state.loopEndSec != null &&
        nextPos >= _state.loopEndSec!) {
      nextPos = _state.loopStartSec!;
      _lastAuditionedEventId = null;
      final mediaTarget = _mediaTimeForSongTime(nextPos);
      _pllMediaTime = mediaTarget;
      _pllLastTickAt = now;
      _videoBridge.seekTo(mediaTarget);
    }

    if ((nextPos - _state.positionSec).abs() < 0.003 &&
        mediaState != ExternalMediaState.playing) {
      return;
    }

    final nextIndex = _findEventIndexForTime(nextPos);
    final nextEvent = _events[nextIndex];
    final structuralChange =
        nextIndex != _state.activeEventIndex ||
        nextEvent.sectionId != _state.selectedSectionId ||
        nextPos.floor() != _lastNotifiedWholeSec ||
        wasPlaying != _state.isPlaying;

    _state = _state.copyWith(
      positionSec: nextPos,
      activeEventIndex: nextIndex,
      selectedSectionId: nextEvent.sectionId,
    );
    playheadSec.value = nextPos;

    if (_state.isPlaying && _state.synthAudioEnabled) {
      _auditionEventIfNew(nextEvent);
    }

    if (structuralChange) {
      _lastNotifiedWholeSec = nextPos.floor();
      notifyListeners();
    }
  }

  void _auditionEventIfNew(TabEvent event) {
    if (_lastAuditionedEventId == event.id) return;
    _lastAuditionedEventId = event.id;
    _synthService.playNotes(
      event.notes,
      durationSec: (event.durationSec / _state.playbackRate).clamp(0.28, 2.8),
    );
  }

  int _findEventIndexForTime(double seconds) {
    var lo = 0;
    var hi = _events.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final ev = _events[mid];
      if (seconds < ev.startSec) {
        hi = mid - 1;
      } else if (seconds >= ev.endSec) {
        lo = mid + 1;
      } else {
        return mid;
      }
    }
    if (seconds < _events.first.startSec) return 0;
    return _events.length - 1;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _highlightClearTimer?.cancel();
    playheadSec.dispose();
    super.dispose();
  }
}
