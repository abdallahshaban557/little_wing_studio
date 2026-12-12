/// Editorial 4-band cinema layout for Little Wing Studio:
/// 1. Top 50/50 Split: Live Hendrix Royal Albert Hall video (left) + warm cream
///    editorial coaching monograph card (right)
/// 2. Full-width minimalist matte-graphite 18-fret fretboard (vsync GPU repaint)
/// 3. Full-width 60/120fps continuous polyphonic scrolling tab (vsync GPU repaint)
/// 4. Slim cinema transport & source control footer
library;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/studio_theme.dart';
import '../view_models/lesson_studio_view_model.dart';
import 'widgets/editorial_coaching_card.dart';
import 'widgets/interactive_fretboard.dart';
import 'widgets/synced_tab_viewer.dart';
import 'widgets/transport_control_bar.dart';
import 'widgets/video_stage_panel.dart';

class LessonStudioScreen extends StatefulWidget {
  const LessonStudioScreen({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  State<LessonStudioScreen> createState() => _LessonStudioScreenState();
}

class _LessonStudioScreenState extends State<LessonStudioScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _vsyncTicker;

  @override
  void initState() {
    super.initState();
    widget.viewModel.setVsyncAttached(true);
    _vsyncTicker = createTicker((_) => widget.viewModel.onVsyncFrame());
    widget.viewModel.addListener(_syncTickerState);
    _syncTickerState();
  }

  void _syncTickerState() {
    final shouldTick =
        widget.viewModel.state.isPlaying ||
        widget.viewModel.isUsingExternalVideo;
    if (shouldTick && !_vsyncTicker.isActive) {
      _vsyncTicker.start();
    } else if (!shouldTick && _vsyncTicker.isActive) {
      _vsyncTicker.stop();
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncTickerState);
    _vsyncTicker.dispose();
    widget.viewModel.setVsyncAttached(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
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
