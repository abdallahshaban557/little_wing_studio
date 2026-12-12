/// Immutable state snapshot exposed by [LessonStudioViewModel].
library;

import 'audio_warp_map.dart';
import 'performance_source.dart';

enum FretLabelMode { finger, relativeNote, concertNote, interval }

class StudioPlaybackState {
  const StudioPlaybackState({
    required this.activeSource,
    required this.warpMap,
    required this.positionSec,
    required this.totalDurationSec,
    this.isPlaying = false,
    this.playbackRate = 1.0,
    this.syncOffsetSec = 0.0,
    this.userAnchorCount = 0,
    this.loopEnabled = false,
    this.loopStartSec,
    this.loopEndSec,
    this.showVideoAnnotations = true,
    this.showScaleGhost = true,
    this.showUpcomingGhost = true,
    this.useConcertPitchLabels = true,
    this.synthAudioEnabled = true,
    this.fretLabelMode = FretLabelMode.finger,
    this.activeEventIndex = 0,
    this.selectedSectionId = 'intro_1',
  });

  final PerformanceSource activeSource;
  final AudioWarpMap warpMap;
  final double positionSec;
  final double totalDurationSec;
  final bool isPlaying;
  final double playbackRate;
  final double syncOffsetSec;
  final int userAnchorCount;
  final bool loopEnabled;
  final double? loopStartSec;
  final double? loopEndSec;
  final bool showVideoAnnotations;
  final bool showScaleGhost;
  final bool showUpcomingGhost;
  final bool useConcertPitchLabels;
  final bool synthAudioEnabled;
  final FretLabelMode fretLabelMode;
  final int activeEventIndex;
  final String selectedSectionId;

  StudioPlaybackState copyWith({
    PerformanceSource? activeSource,
    AudioWarpMap? warpMap,
    double? positionSec,
    double? totalDurationSec,
    bool? isPlaying,
    double? playbackRate,
    double? syncOffsetSec,
    int? userAnchorCount,
    bool? loopEnabled,
    double? loopStartSec,
    double? loopEndSec,
    bool clearLoopBounds = false,
    bool? showVideoAnnotations,
    bool? showScaleGhost,
    bool? showUpcomingGhost,
    bool? useConcertPitchLabels,
    bool? synthAudioEnabled,
    FretLabelMode? fretLabelMode,
    int? activeEventIndex,
    String? selectedSectionId,
  }) {
    return StudioPlaybackState(
      activeSource: activeSource ?? this.activeSource,
      warpMap: warpMap ?? this.warpMap,
      positionSec: positionSec ?? this.positionSec,
      totalDurationSec: totalDurationSec ?? this.totalDurationSec,
      isPlaying: isPlaying ?? this.isPlaying,
      playbackRate: playbackRate ?? this.playbackRate,
      syncOffsetSec: syncOffsetSec ?? this.syncOffsetSec,
      userAnchorCount: userAnchorCount ?? this.userAnchorCount,
      loopEnabled: loopEnabled ?? this.loopEnabled,
      loopStartSec: clearLoopBounds
          ? null
          : (loopStartSec ?? this.loopStartSec),
      loopEndSec: clearLoopBounds ? null : (loopEndSec ?? this.loopEndSec),
      showVideoAnnotations: showVideoAnnotations ?? this.showVideoAnnotations,
      showScaleGhost: showScaleGhost ?? this.showScaleGhost,
      showUpcomingGhost: showUpcomingGhost ?? this.showUpcomingGhost,
      useConcertPitchLabels:
          useConcertPitchLabels ?? this.useConcertPitchLabels,
      synthAudioEnabled: synthAudioEnabled ?? this.synthAudioEnabled,
      fretLabelMode: fretLabelMode ?? this.fretLabelMode,
      activeEventIndex: activeEventIndex ?? this.activeEventIndex,
      selectedSectionId: selectedSectionId ?? this.selectedSectionId,
    );
  }
}
