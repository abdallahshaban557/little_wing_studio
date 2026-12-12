/// Top console bar for Little Wing Studio: performance source selector,
/// Eb tuning toggle, annotation/synth switches, and sync offset access.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

import 'source_picker_dialog.dart';

class StudioTopBar extends StatelessWidget {
  const StudioTopBar({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final source = state.activeSource;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: const BoxDecoration(
        color: StudioColors.console,
        border: Border(bottom: BorderSide(color: StudioColors.consoleBorder)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // Brand identity & show title
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      StudioColors.amberGold,
                      StudioColors.overdriveCrimson,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: StudioColors.amberGold.withValues(alpha: 0.28),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  color: StudioColors.obsidian,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'LITTLE WING STUDIO',
                        style: TextStyle(
                          color: StudioColors.ivory,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: StudioColors.amberGold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: StudioColors.amberGold.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: const Text(
                          'PRO MASTERCLASS',
                          style: TextStyle(
                            color: StudioColors.amberGlow,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Jimi Hendrix • ${source.title}',
                    style: const TextStyle(
                      color: StudioColors.parchment,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Controls cluster
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Performance source switcher
              _ConsoleChipButton(
                icon: switch (source.mode) {
                  PerformanceMode.directAudioStage => Icons.audiotrack_rounded,
                  PerformanceMode.youtubeLive => Icons.ondemand_video_rounded,
                  PerformanceMode.localVideo => Icons.movie_filter_rounded,
                  PerformanceMode.interactiveStage =>
                    Icons.auto_awesome_rounded,
                },
                label: switch (source.mode) {
                  PerformanceMode.directAudioStage => "RAH '69 Master Audio",
                  PerformanceMode.youtubeLive => 'Live Video Source',
                  PerformanceMode.localVideo => 'Local Video',
                  PerformanceMode.interactiveStage => 'Stage Synth Mode',
                },
                accentColor: StudioColors.amberGold,
                isActive: true,
                onTap: () => _openSourceDialog(context),
              ),

              // Eb tuning display toggle
              Tooltip(
                message: 'Toggle between Hendrix concert pitch (Eb Standard) and relative standard-tuning names (E Standard)',
                child: _ConsoleChipButton(
                  icon: Icons.tune_rounded,
                  label: state.useConcertPitchLabels
                      ? 'Tuning: Eb (-1/2)'
                      : 'Tuning: Relative E',
                  accentColor: StudioColors.harmonicViolet,
                  isActive: state.useConcertPitchLabels,
                  onTap: viewModel.togglePitchDisplay,
                ),
              ),

              // Floating video annotations toggle
              _ConsoleChipButton(
                icon: state.showVideoAnnotations
                    ? Icons.subtitles_rounded
                    : Icons.subtitles_off_rounded,
                label: state.showVideoAnnotations
                    ? 'Annotations ON'
                    : 'Annotations OFF',
                accentColor: StudioColors.valveCyan,
                isActive: state.showVideoAnnotations,
                onTap: viewModel.toggleVideoAnnotations,
              ),

              // Reference guitar synth toggle
              Tooltip(
                message: 'Enable or mute Web Audio Stratocaster reference playback (ideal for slow-mo or note-by-note stepping)',
                child: _ConsoleChipButton(
                  icon: state.synthAudioEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  label: state.synthAudioEnabled
                      ? 'Ref Synth ON'
                      : 'Ref Synth OFF',
                  accentColor: StudioColors.emeraldPocket,
                  isActive: state.synthAudioEnabled,
                  onTap: viewModel.toggleSynthAudio,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openSourceDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => SourcePickerDialog(viewModel: viewModel),
    );
  }
}

class _ConsoleChipButton extends StatelessWidget {
  const _ConsoleChipButton({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? accentColor.withValues(alpha: 0.14)
              : StudioColors.consoleRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive
                ? accentColor.withValues(alpha: 0.55)
                : StudioColors.consoleBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isActive ? accentColor : StudioColors.parchment,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? StudioColors.ivory : StudioColors.parchment,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
