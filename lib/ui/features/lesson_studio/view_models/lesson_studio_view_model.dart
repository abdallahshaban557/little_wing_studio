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
  late StudioPlaybackState _state;

  Timer? _clockTimer;
  DateTime? _lastTickAt;
  String? _lastAuditionedEventId;

  // Sub-tick interpolation anchor for YouTube's ~150-250ms getCurrentTime().
  double? _lastRawMediaTime;
  DateTime? _lastRawMediaAnchorAt;
  DateTime? _suppressExternalOverrideUntil;

  // Momentarily highlighted note from inspector/fretboard clicks.
  GuitarNote? _highlightedNote;
  Timer? _highlightClearTimer;

  VideoBridgeService get videoBridge => _videoBridge;
  StudioPlaybackState get state => _state;
  List<PerformanceSource> get sources => _sources;
  List<SongSection> get sections => _sections;
  List<TabEvent> get events => _events;
  GuitarNote? get highlightedNote => _highlightedNote;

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
    _lastRawMediaTime = null;
    _lastRawMediaAnchorAt = null;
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

    if (isUsingExternalVideo) {
      final mediaTarget = _mediaTimeForSongTime(clamped);
      _lastRawMediaTime = mediaTarget;
      _lastRawMediaAnchorAt = DateTime.now();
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
    _lastRawMediaTime = null;
    _lastRawMediaAnchorAt = null;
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
    if (_clockTimer != null && _clockTimer!.isActive) return;
    _clockTimer = Timer.periodic(
      const Duration(milliseconds: 22),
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
        ? 0.022
        : (now.difference(_lastTickAt!).inMicroseconds / 1e6).clamp(0.0, 0.25);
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
      _clockTimer?.cancel();
      _clockTimer = null;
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

  void _syncFromExternalVideo(DateTime now) {
    final mediaState = _videoBridge.mediaState;
    final rawTime = _videoBridge.getCurrentTime();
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

    double smoothMediaTime = rawTime;
    if (mediaState == ExternalMediaState.playing) {
      if (_lastRawMediaTime == null ||
          (rawTime - _lastRawMediaTime!).abs() > 0.004) {
        _lastRawMediaTime = rawTime;
        _lastRawMediaAnchorAt = now;
        smoothMediaTime = rawTime;
      } else if (_lastRawMediaAnchorAt != null) {
        final sinceAnchor =
            now.difference(_lastRawMediaAnchorAt!).inMicroseconds / 1e6;
        smoothMediaTime =
            rawTime + (sinceAnchor * _state.playbackRate).clamp(0.0, 0.22);
      }
    } else {
      _lastRawMediaTime = rawTime;
      _lastRawMediaAnchorAt = now;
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
      _lastRawMediaTime = mediaTarget;
      _lastRawMediaAnchorAt = now;
      _videoBridge.seekTo(mediaTarget);
    }

    if ((nextPos - _state.positionSec).abs() < 0.006 &&
        mediaState != ExternalMediaState.playing) {
      return;
    }

    final nextIndex = _findEventIndexForTime(nextPos);
    final nextEvent = _events[nextIndex];
    _state = _state.copyWith(
      positionSec: nextPos,
      activeEventIndex: nextIndex,
      selectedSectionId: nextEvent.sectionId,
    );

    if (_state.isPlaying && _state.synthAudioEnabled) {
      _auditionEventIfNew(nextEvent);
    }

    notifyListeners();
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
    super.dispose();
  }
}
