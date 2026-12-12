/// Clean cinema video stage with minimal corner metadata HUD (`01 / INTRO`,
/// `0:18 / 3:15`, subtle transcription badge, and 2px amber bottom progress
/// line) keeping Hendrix's hands completely unobstructed.
library;

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

import 'vintage_stage_canvas.dart';

class VideoStagePanel extends StatelessWidget {
  const VideoStagePanel({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final source = state.activeSource;
    final event = viewModel.activeEvent;
    final canEmbed = viewModel.videoBridge.supportsEmbeddedVideo;

    Widget stageLayer;
    if (canEmbed &&
        source.mode == PerformanceMode.youtubeLive &&
        source.youtubeVideoId != null) {
      stageLayer = viewModel.videoBridge.buildYoutubeView(
        videoId: source.youtubeVideoId!,
      );
    } else if (canEmbed &&
        source.mode == PerformanceMode.localVideo &&
        source.localBlobUrl != null) {
      stageLayer = viewModel.videoBridge.buildLocalVideoView(
        blobUrl: source.localBlobUrl!,
      );
    } else {
      stageLayer = VintageStageCanvas(
        event: event,
        positionSec: state.positionSec,
        isPlaying: state.isPlaying,
        eventProgress: viewModel.activeEventProgress,
      );
    }

    final badgeSubtitle = switch (source.mode) {
      PerformanceMode.directAudioStage =>
        'RAH \'69 Master Audio  /  0ms onset sync',
      PerformanceMode.youtubeLive =>
        'Audio transcription  /  fingering inferred',
      PerformanceMode.localVideo => 'Local concert footage  /  frame synced',
      PerformanceMode.interactiveStage =>
        'Web Audio Stratocaster  /  Eb reference',
    };

    return Container(
      color: StudioColors.stageBlack,
      child: Stack(
        fit: StackFit.expand,
        children: [
          stageLayer,

          // Minimal edge-only vignette & editorial corner metadata (never blocks Jimi)
          if (state.showVideoAnnotations)
            IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.16, 0.80, 1.0],
                        colors: [
                          Colors.black.withValues(alpha: 0.65),
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),

                  // Top-left: Chapter index (`01 / INTRO`)
                  Positioned(
                    top: 12,
                    left: 16,
                    child: Text(
                      viewModel.activeSectionBadge,
                      style: TextStyle(
                        fontFamily: StudioTheme.monoFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: StudioColors.ivory.withValues(alpha: 0.92),
                      ),
                    ),
                  ),

                  // Top-right: Timecode (`0:18 / 3:15`)
                  Positioned(
                    top: 12,
                    right: 16,
                    child: Text(
                      '${_fmt(state.positionSec)}  /  ${_fmt(state.totalDurationSec)}',
                      style: TextStyle(
                        fontFamily: StudioTheme.monoFamily,
                        fontSize: 11,
                        letterSpacing: 0.8,
                        color: StudioColors.ivory.withValues(alpha: 0.88),
                      ),
                    ),
                  ),

                  // Bottom-left: subtle waveform icon + transcription caption
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MiniWaveformBars(isPlaying: state.isPlaying),
                        const SizedBox(width: 8),
                        Text(
                          badgeSubtitle,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: StudioColors.ivory.withValues(alpha: 0.82),
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Thin 2px amber timeline progress line driven smoothly by vsync playheadSec
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ValueListenableBuilder<double>(
                      valueListenable: viewModel.playheadSec,
                      builder: (_, sec, _) {
                        final liveProg = (sec / state.totalDurationSec).clamp(
                          0.0,
                          1.0,
                        );
                        return Container(
                          height: 2,
                          color: Colors.white.withValues(alpha: 0.10),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: liveProg,
                            child: Container(color: StudioColors.amberGold),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _fmt(double seconds) {
    final s = seconds.floor().clamp(0, 3599);
    final m = s ~/ 60;
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }
}

class _MiniWaveformBars extends StatelessWidget {
  const _MiniWaveformBars({required this.isPlaying});

  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    const heights = [6.0, 11.0, 8.0, 13.0, 6.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final h in heights)
          Container(
            width: 2,
            height: isPlaying ? h : h * 0.72,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: StudioColors.amberGold,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    );
  }
}
