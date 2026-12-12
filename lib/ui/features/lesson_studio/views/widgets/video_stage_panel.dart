/// Main 16:9 live performance video & stage panel uniting the YouTube / local
/// video surface (or interactive stage canvas) with [VideoAnnotationOverlay].
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

import 'video_annotation_overlay.dart';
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

    return Container(
      decoration: BoxDecoration(
        color: StudioColors.obsidian,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioColors.consoleBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              stageLayer,
              if (state.showVideoAnnotations)
                VideoAnnotationOverlay(
                  event: event,
                  eventProgress: viewModel.activeEventProgress,
                  useConcertPitchLabels: state.useConcertPitchLabels,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
