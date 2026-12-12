/// Editorial 4-band cinema layout for Little Wing Studio:
/// 1. Top 50/50 Split: Live Hendrix Royal Albert Hall video (left) + warm cream
///    editorial coaching monograph card (right)
/// 2. Full-width minimalist matte-graphite 18-fret fretboard
/// 3. Full-width 60fps continuous time-proportional scrolling tablature
/// 4. Slim cinema transport & source control footer
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/studio_theme.dart';
import '../view_models/lesson_studio_view_model.dart';
import 'widgets/editorial_coaching_card.dart';
import 'widgets/interactive_fretboard.dart';
import 'widgets/synced_tab_viewer.dart';
import 'widgets/transport_control_bar.dart';
import 'widgets/video_stage_panel.dart';

class LessonStudioScreen extends StatelessWidget {
  const LessonStudioScreen({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space):
            viewModel.togglePlayPause,
        const SingleActivator(LogicalKeyboardKey.arrowRight):
            viewModel.stepNextEvent,
        const SingleActivator(LogicalKeyboardKey.arrowLeft):
            viewModel.stepPreviousEvent,
        const SingleActivator(LogicalKeyboardKey.bracketLeft):
            viewModel.setLoopStartAtCurrent,
        const SingleActivator(LogicalKeyboardKey.bracketRight):
            viewModel.setLoopEndAtCurrent,
        const SingleActivator(LogicalKeyboardKey.keyL): viewModel.toggleLoop,
        const SingleActivator(LogicalKeyboardKey.keyA):
            viewModel.auditionCurrentEvent,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: StudioColors.obsidian,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 860;
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(isWide ? 14 : 8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1380),
                          child: Container(
                            decoration: BoxDecoration(
                              color: StudioColors.stageBlack,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: StudioColors.consoleBorder,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  blurRadius: 32,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: isWide
                                  ? _WideEditorialFrame(
                                      viewModel: viewModel,
                                      availableHeight:
                                          constraints.maxHeight - 28,
                                    )
                                  : _CompactEditorialFrame(
                                      viewModel: viewModel,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WideEditorialFrame extends StatelessWidget {
  const _WideEditorialFrame({
    required this.viewModel,
    required this.availableHeight,
  });

  final LessonStudioViewModel viewModel;
  final double availableHeight;

  @override
  Widget build(BuildContext context) {
    // Fit cleanly in one full desktop viewport with zero scrolling whenever height >= 640
    final fitsViewport = availableHeight >= 640;
    final topSplit = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 52, child: VideoStagePanel(viewModel: viewModel)),
        Expanded(flex: 48, child: EditorialCoachingCard(viewModel: viewModel)),
      ],
    );

    if (fitsViewport) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: topSplit),
          InteractiveFretboard(viewModel: viewModel),
          SyncedTabViewer(viewModel: viewModel),
          TransportControlBar(viewModel: viewModel),
        ],
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 340, child: topSplit),
          InteractiveFretboard(viewModel: viewModel),
          SyncedTabViewer(viewModel: viewModel),
          TransportControlBar(viewModel: viewModel),
        ],
      ),
    );
  }
}

class _CompactEditorialFrame extends StatelessWidget {
  const _CompactEditorialFrame({required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: VideoStagePanel(viewModel: viewModel),
          ),
          SizedBox(
            height: 280,
            child: EditorialCoachingCard(viewModel: viewModel),
          ),
          InteractiveFretboard(viewModel: viewModel),
          SyncedTabViewer(viewModel: viewModel),
          TransportControlBar(viewModel: viewModel),
        ],
      ),
    );
  }
}
