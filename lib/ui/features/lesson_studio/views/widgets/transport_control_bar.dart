/// Sleek, compact cinema transport & studio control strip tucked cleanly at the
/// bottom of the editorial stage frame.
library;

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

import 'source_picker_dialog.dart';

class TransportControlBar extends StatelessWidget {
  const TransportControlBar({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  static const List<double> _speeds = [0.5, 0.75, 1.0];

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final source = state.activeSource;
    final offsetMs = (state.syncOffsetSec * 1000).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: StudioColors.console,
        border: Border(top: BorderSide(color: StudioColors.consoleBorder)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // Left: Play/Pause, Step Prev/Next, Timecode & Scrubber
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _IconButton(
                icon: state.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                tooltip: state.isPlaying ? 'Pause (Space)' : 'Play (Space)',
                accent: StudioColors.amberGold,
                filled: true,
                onTap: viewModel.togglePlayPause,
              ),
              const SizedBox(width: 4),
              _IconButton(
                icon: Icons.skip_previous_rounded,
                tooltip: 'Previous Note (←)',
                onTap: viewModel.stepPreviousEvent,
              ),
              _IconButton(
                icon: Icons.skip_next_rounded,
                tooltip: 'Next Note (→)',
                onTap: viewModel.stepNextEvent,
              ),
              const SizedBox(width: 8),
              Text(
                '${_fmt(state.positionSec)} / ${_fmt(state.totalDurationSec)}',
                style: const TextStyle(
                  fontFamily: StudioTheme.monoFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: StudioColors.ivory,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 170,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 10,
                    ),
                  ),
                  child: Slider(
                    value: state.positionSec.clamp(0.0, state.totalDurationSec),
                    min: 0.0,
                    max: state.totalDurationSec,
                    onChanged: (v) => viewModel.seekTo(v, audition: false),
                  ),
                ),
              ),
            ],
          ),

          // Right: Speed, Chapters, Source, Loop, Sync & Synth
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Speed pills
              for (final rate in _speeds)
                _MiniPill(
                  label: '${rate == 1.0 ? '1' : rate}x',
                  active: (state.playbackRate - rate).abs() < 0.01,
                  onTap: () => viewModel.setPlaybackRate(rate),
                ),

              const SizedBox(width: 2),

              // Loop toggle
              _MiniPill(
                label: state.loopEnabled ? 'LOOP ON' : 'LOOP',
                active: state.loopEnabled,
                accent: StudioColors.thumbMint,
                onTap: viewModel.toggleLoop,
              ),

              // Chapters dialog trigger
              _MiniPill(
                icon: Icons.menu_book_rounded,
                label: 'Chapters (${viewModel.sections.length})',
                active: false,
                onTap: () => _openChaptersDialog(context),
              ),

              // Source switcher
              _MiniPill(
                icon: switch (source.mode) {
                  PerformanceMode.youtubeLive => Icons.ondemand_video_rounded,
                  PerformanceMode.directAudioStage => Icons.audiotrack_rounded,
                  PerformanceMode.localVideo => Icons.movie_filter_rounded,
                  PerformanceMode.interactiveStage =>
                    Icons.auto_awesome_rounded,
                },
                label: switch (source.mode) {
                  PerformanceMode.youtubeLive => 'Live Video',
                  PerformanceMode.directAudioStage => 'RAH Audio',
                  PerformanceMode.localVideo => 'Local Video',
                  PerformanceMode.interactiveStage => 'Synth Stage',
                },
                active: true,
                accent: StudioColors.amberGold,
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => SourcePickerDialog(viewModel: viewModel),
                ),
              ),

              // Sync micro-nudge & live PIN anchor (when using video/audio)
              if (viewModel.isUsingExternalVideo) ...[
                _MiniPill(
                  label: '-25ms',
                  active: false,
                  onTap: () =>
                      viewModel.setSyncOffset(state.syncOffsetSec - 0.025),
                ),
                _MiniPill(
                  label: offsetMs == 0
                      ? 'Sync 0ms'
                      : 'Sync ${offsetMs > 0 ? '+' : ''}${offsetMs}ms',
                  active: offsetMs != 0,
                  onTap: () => viewModel.setSyncOffset(0.0),
                ),
                _MiniPill(
                  label: '+25ms',
                  active: false,
                  onTap: () =>
                      viewModel.setSyncOffset(state.syncOffsetSec + 0.025),
                ),
                _MiniPill(
                  label: state.userAnchorCount > 0
                      ? 'PIN (${state.userAnchorCount})'
                      : 'PIN',
                  active: state.userAnchorCount > 0,
                  accent: StudioColors.thumbMint,
                  onTap: viewModel.pinWarpAnchorAtVideoHead,
                ),
              ],

              // Reference guitar synth toggle
              _IconButton(
                icon: state.synthAudioEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                tooltip: state.synthAudioEnabled
                    ? 'Mute Web Audio Stratocaster Synth'
                    : 'Enable Web Audio Stratocaster Synth',
                accent: state.synthAudioEnabled
                    ? StudioColors.thumbMint
                    : StudioColors.mutedSlate,
                onTap: viewModel.toggleSynthAudio,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openChaptersDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: StudioColors.console,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: StudioColors.consoleBorder),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Chapters  /  Royal Albert Hall \'69',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: StudioTheme.serifFamily,
                            fontSize: 18,
                            color: StudioColors.ivory,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: StudioColors.parchment,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: viewModel.sections.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final sec = viewModel.sections[index];
                        final selected =
                            sec.id == viewModel.state.selectedSectionId;
                        return InkWell(
                          onTap: () {
                            viewModel.jumpToSection(sec);
                            Navigator.of(dialogCtx).pop();
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? StudioColors.amberGold.withValues(
                                      alpha: 0.14,
                                    )
                                  : StudioColors.consoleRaised,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? StudioColors.amberGold
                                    : StudioColors.consoleBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  (index + 1).toString().padLeft(2, '0'),
                                  style: const TextStyle(
                                    fontFamily: StudioTheme.monoFamily,
                                    color: StudioColors.amberGold,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sec.title,
                                        style: const TextStyle(
                                          color: StudioColors.ivory,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Text(
                                        sec.subtitle,
                                        style: const TextStyle(
                                          color: StudioColors.parchment,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Loop chapter',
                                  onPressed: () {
                                    viewModel.loopSection(sec);
                                    Navigator.of(dialogCtx).pop();
                                  },
                                  icon: const Icon(
                                    Icons.repeat_rounded,
                                    size: 16,
                                    color: StudioColors.thumbMint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _fmt(double seconds) {
    final s = seconds.floor().clamp(0, 3599);
    final m = s ~/ 60;
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.accent = StudioColors.ivory,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color accent;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: filled ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: filled ? 20 : 18,
            color: filled ? StudioColors.stageBlack : accent,
          ),
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
    this.accent = StudioColors.amberGold,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(alpha: 0.16)
              : StudioColors.consoleRaised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? accent.withValues(alpha: 0.65)
                : StudioColors.consoleBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: active ? accent : StudioColors.parchment,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: StudioTheme.monoFamily,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? StudioColors.ivory : StudioColors.parchment,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
