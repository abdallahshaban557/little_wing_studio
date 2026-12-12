/// MVVM ViewModel coordinating the live video/stage clock, A-B loop engine,
/// synced fretboard/tablature selection, and note-by-note Web Audio auditioning.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/little_wing_repository.dart';
import '../../../../data/services/guitar_synth_service.dart';
import '../../../../data/services/video_bridge_service.dart';
import '../../../../domain/models/guitar_note.dart';
import '../../../../domain/models/performance_source.dart';
import '../../../../domain/models/playback_state.dart';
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

    // Default to Royal Albert Hall YouTube on Web, or Interactive Stage on
    // platforms without an embedded browser video bridge.
    final initialSource = _videoBridge.supportsEmbeddedVideo
        ? _sources.first
        : _sources.last;

    _state = StudioPlaybackState(
      activeSource: initialSource,
      positionSec: 0.0,
      totalDurationSec: LittleWingRepository.totalDurationSec,
      syncOffsetSec: initialSource.defaultSyncOffsetSec,
      // Auto-mute synth when watching live YouTube audio so they don't clash;
      // enable synth automatically in Interactive Stage mode.
      synthAudioEnabled: initialSource.mode == PerformanceMode.interactiveStage,
      activeEventIndex: 0,
      selectedSectionId: _sections.first.id,
    );
  }

  final LittleWingRepository _repository;
  final VideoBridgeService _videoBridge;
  final GuitarSynthService _synthService;

  late final List<PerformanceSource> _sources;
  late final List<SongSection> _sections;
  late final List<TabEvent> _events;
  late StudioPlaybackState _state;

  Timer? _clockTimer;
  DateTime? _lastTickAt;
  String? _lastAuditionedEventId;

  VideoBridgeService get videoBridge => _videoBridge;
  StudioPlaybackState get state => _state;
  List<PerformanceSource> get sources => _sources;
  List<SongSection> get sections => _sections;
  List<TabEvent> get events => _events;

  TabEvent get activeEvent =>
      _events[_state.activeEventIndex.clamp(0, _events.length - 1)];

  TabEvent? get upcomingEvent => _state.activeEventIndex + 1 < _events.length
      ? _events[_state.activeEventIndex + 1]
      : null;

  SongSection get activeSection {
    return _sections.firstWhere(
      (s) => s.id == _state.selectedSectionId,
      orElse: () => _sections.first,
    );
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

    if (_usesExternalVideo) {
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
    _clockTimer?.cancel();
    _clockTimer = null;
    _lastTickAt = null;
    _state = _state.copyWith(isPlaying: false);

    if (_usesExternalVideo) {
      _videoBridge.pause();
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

    if (_usesExternalVideo) {
      _videoBridge.seekTo(_mediaTimeForSongTime(clamped));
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
    seekTo(target.startSec + 0.01, audition: audition);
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

  void jumpToSection(SongSection section) {
    seekTo(section.startSec + 0.01, audition: !_state.isPlaying);
  }

  void loopSection(SongSection section) {
    _state = _state.copyWith(
      loopEnabled: true,
      loopStartSec: section.startSec,
      loopEndSec: section.endSec,
    );
    seekTo(section.startSec + 0.01, audition: false);
  }

  void setPlaybackRate(double rate) {
    final clamped = rate.clamp(0.25, 1.5);
    _state = _state.copyWith(playbackRate: clamped);
    if (_usesExternalVideo) {
      _videoBridge.setPlaybackRate(clamped);
    }
    notifyListeners();
  }

  void setSyncOffset(double offsetSec) {
    final clamped = offsetSec.clamp(-5.0, 5.0);
    _state = _state.copyWith(syncOffsetSec: clamped);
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
    _state = _state.copyWith(
      activeSource: source,
      syncOffsetSec: source.defaultSyncOffsetSec,
      synthAudioEnabled: source.mode == PerformanceMode.interactiveStage,
    );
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
      description: 'User-loaded YouTube performance. Use the Sync Offset slider to align annotations frame-for-frame.',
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
        description: 'Local video file synced to Hendrix\'s Little Wing annotations, fretboard, and tablature.',
      );
      selectSource(localSource);
    });
  }

  void auditionNote(GuitarNote note) {
    _synthService.playNotes([note], durationSec: 1.4);
  }

  void auditionCurrentEvent() {
    _synthService.playNotes(
      activeEvent.notes,
      durationSec: activeEvent.durationSec.clamp(0.8, 2.5),
    );
  }

  bool get _usesExternalVideo =>
      _videoBridge.supportsEmbeddedVideo &&
      _state.activeSource.mode != PerformanceMode.interactiveStage;

  double _mediaTimeForSongTime(double songSec) =>
      (songSec - _state.syncOffsetSec).clamp(0.0, _state.totalDurationSec + 30);

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(
      const Duration(milliseconds: 33),
      (_) => _onClockTick(),
    );
  }

  void _onClockTick() {
    if (!_state.isPlaying) return;

    final now = DateTime.now();
    final dt = _lastTickAt == null
        ? 0.033
        : (now.difference(_lastTickAt!).inMicroseconds / 1e6).clamp(0.0, 0.25);
    _lastTickAt = now;

    double nextPos;
    if (_usesExternalVideo && _videoBridge.isMediaPlaying) {
      final mediaTime = _videoBridge.getCurrentTime();
      if (mediaTime != null && mediaTime >= 0) {
        nextPos = (mediaTime + _state.syncOffsetSec).clamp(
          0.0,
          _state.totalDurationSec,
        );
      } else {
        nextPos = _state.positionSec + dt * _state.playbackRate;
      }
    } else {
      nextPos = _state.positionSec + dt * _state.playbackRate;
    }

    // Handle A-B loop wraparound
    if (_state.loopEnabled &&
        _state.loopStartSec != null &&
        _state.loopEndSec != null &&
        nextPos >= _state.loopEndSec!) {
      nextPos = _state.loopStartSec!;
      _lastAuditionedEventId = null;
      if (_usesExternalVideo) {
        _videoBridge.seekTo(_mediaTimeForSongTime(nextPos));
      }
    }

    // Handle end of masterclass
    if (nextPos >= _state.totalDurationSec) {
      _state = _state.copyWith(
        positionSec: _state.totalDurationSec,
        isPlaying: false,
      );
      _clockTimer?.cancel();
      _clockTimer = null;
      if (_usesExternalVideo) {
        _videoBridge.pause();
      }
      notifyListeners();
      return;
    }

    final nextIndex = _findEventIndexForTime(nextPos);
    final nextEvent = _events[nextIndex];
    _state = _state.copyWith(
      positionSec: nextPos,
      activeEventIndex: nextIndex,
      selectedSectionId: nextEvent.sectionId,
    );

    if (_state.synthAudioEnabled) {
      _auditionEventIfNew(nextEvent);
    }

    notifyListeners();
  }

  void _auditionEventIfNew(TabEvent event) {
    if (_lastAuditionedEventId == event.id) return;
    _lastAuditionedEventId = event.id;
    _synthService.playNotes(
      event.notes,
      durationSec: (event.durationSec / _state.playbackRate).clamp(0.5, 3.0),
    );
  }

  int _findEventIndexForTime(double seconds) {
    for (var i = 0; i < _events.length; i++) {
      if (_events[i].containsTime(seconds)) {
        return i;
      }
    }
    if (seconds < _events.first.startSec) return 0;
    return _events.length - 1;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }
}
