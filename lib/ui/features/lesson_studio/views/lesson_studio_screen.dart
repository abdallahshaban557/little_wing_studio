/// Main responsive studio screen uniting the top console bar, live 16:9
/// annotated video stage, transport controls, pro masterclass inspector,
/// interactive 22-fret fretboard, and synced scrolling tablature.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/studio_theme.dart';
import '../view_models/lesson_studio_view_model.dart';
import 'widgets/interactive_fretboard.dart';
import 'widgets/pro_inspector_panel.dart';
import 'widgets/studio_top_bar.dart';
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
                return Column(
                  children: [
                    StudioTopBar(viewModel: viewModel),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 1080;
                          if (isWide) {
                            return _WideStudioLayout(viewModel: viewModel);
                          }
                          return _CompactStudioLayout(viewModel: viewModel);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WideStudioLayout extends StatelessWidget {
  const _WideStudioLayout({required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Split: Left 16:9 Live Video + Transport | Right Pro Inspector
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 68,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VideoStagePanel(viewModel: viewModel),
                      const SizedBox(height: 10),
                      TransportControlBar(viewModel: viewModel),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 32,
                  child: SizedBox(
                    height: 540,
                    child: ProInspectorPanel(viewModel: viewModel),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Full-Width Synced 22-Fret Stratocaster Fretboard
          InteractiveFretboard(viewModel: viewModel),
          const SizedBox(height: 12),

          // Full-Width Synced Scrolling 6-String Tablature
          SyncedTabViewer(viewModel: viewModel),
          const SizedBox(height: 8),

          // Keyboard shortcut hint footer
          const Center(
            child: Text(
              'Shortcuts: Space Play/Pause  •  ← / → Step Note-by-Note  •  [ / ] Set Loop A/B  •  L Loop  •  A Audition Chord',
              style: TextStyle(color: StudioColors.mutedSlate, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactStudioLayout extends StatelessWidget {
  const _CompactStudioLayout({required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VideoStagePanel(viewModel: viewModel),
          const SizedBox(height: 10),
          TransportControlBar(viewModel: viewModel),
          const SizedBox(height: 12),
          InteractiveFretboard(viewModel: viewModel),
          const SizedBox(height: 12),
          SyncedTabViewer(viewModel: viewModel),
          const SizedBox(height: 12),
          SizedBox(height: 480, child: ProInspectorPanel(viewModel: viewModel)),
        ],
      ),
    );
  }
}
