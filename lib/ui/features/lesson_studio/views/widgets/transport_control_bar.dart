/// Precision studio transport console: Play/Pause, note-by-note stepping,
/// section-colored timeline scrubber, A-B loop controls, playback speed, and
/// live video sync offset fine-tuner.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

class TransportControlBar extends StatelessWidget {
  const TransportControlBar({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  static const List<double> _speeds = [0.5, 0.75, 0.85, 1.0];

  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final total = state.totalDurationSec;
    final showSyncTuner =
        state.activeSource.mode != PerformanceMode.interactiveStage;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: StudioColors.console,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioColors.consoleBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Section progress strip + interactive scrubber + A-B loop markers
          Row(
            children: [
              SizedBox(
                width: 58,
                child: Text(
                  _formatTime(state.positionSec),
                  style: const TextStyle(
                    fontFamily: StudioTheme.monoFamily,
                    color: StudioColors.amberGlow,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 28,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // A-B Loop bracket visual overlay
                      if (state.loopEnabled &&
                          state.loopStartSec != null &&
                          state.loopEndSec != null)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final startFrac = (state.loopStartSec! / total)
                                .clamp(0.0, 1.0);
                            final endFrac = (state.loopEndSec! / total).clamp(
                              0.0,
                              1.0,
                            );
                            return Positioned(
                              left: constraints.maxWidth * startFrac,
                              width:
                                  (constraints.maxWidth * (endFrac - startFrac))
                                      .clamp(4.0, constraints.maxWidth),
                              height: 12,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: StudioColors.valveCyan.withValues(
                                    alpha: 0.25,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: StudioColors.valveCyan,
                                    width: 1,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      Slider(
                        value: state.positionSec.clamp(0.0, total),
                        min: 0.0,
                        max: total,
                        onChanged: (v) => viewModel.seekTo(v),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 58,
                child: Text(
                  _formatTime(total),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: StudioTheme.monoFamily,
                    color: StudioColors.parchment,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Main transport controls row
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Playback & Note-by-Note Stepper
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TransportIconButton(
                    tooltip: 'Previous Note / Chord (Left Arrow)',
                    icon: Icons.skip_previous_rounded,
                    onTap: viewModel.stepPreviousEvent,
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: viewModel.togglePlayPause,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            StudioColors.amberGold,
                            StudioColors.amberGlow,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: StudioColors.obsidian,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            state.isPlaying ? 'PAUSE' : 'PLAY',
                            style: const TextStyle(
                              color: StudioColors.obsidian,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _TransportIconButton(
                    tooltip: 'Next Note / Chord (Right Arrow)',
                    icon: Icons.skip_next_rounded,
                    onTap: viewModel.stepNextEvent,
                  ),
                  const SizedBox(width: 6),
                  _TransportIconButton(
                    tooltip: 'Audition Current Voicing / Lick',
                    icon: Icons.music_note_rounded,
                    accent: StudioColors.emeraldPocket,
                    onTap: viewModel.auditionCurrentEvent,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: StudioColors.consoleRaised,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: StudioColors.consoleBorder),
                    ),
                    child: Text(
                      'EVENT ${state.activeEventIndex + 1}/${viewModel.events.length}',
                      style: const TextStyle(
                        fontFamily: StudioTheme.monoFamily,
                        color: StudioColors.parchment,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              // Speed selector (Slow-Mo Practice)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'SPEED',
                    style: TextStyle(
                      color: StudioColors.mutedSlate,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ..._speeds.map((spd) {
                    final selected = (state.playbackRate - spd).abs() < 0.02;
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: InkWell(
                        onTap: () => viewModel.setPlaybackRate(spd),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? StudioColors.amberGold.withValues(alpha: 0.2)
                                : StudioColors.consoleRaised,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: selected
                                  ? StudioColors.amberGold
                                  : StudioColors.consoleBorder,
                            ),
                          ),
                          child: Text(
                            '${spd}x',
                            style: TextStyle(
                              fontFamily: StudioTheme.monoFamily,
                              color: selected
                                  ? StudioColors.amberGlow
                                  : StudioColors.parchment,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),

              // A-B Loop Controls
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniPillButton(
                    label: 'A',
                    tooltip: 'Set Loop Start ([)',
                    active: state.loopStartSec != null,
                    onTap: viewModel.setLoopStartAtCurrent,
                  ),
                  const SizedBox(width: 4),
                  _MiniPillButton(
                    label: 'B',
                    tooltip: 'Set Loop End (])',
                    active: state.loopEndSec != null,
                    onTap: viewModel.setLoopEndAtCurrent,
                  ),
                  const SizedBox(width: 4),
                  _MiniPillButton(
                    label: state.loopEnabled ? 'LOOP ON' : 'LOOP',
                    tooltip: 'Toggle A-B Loop (L)',
                    active: state.loopEnabled,
                    accent: StudioColors.valveCyan,
                    onTap: viewModel.toggleLoop,
                  ),
                  if (state.loopEnabled || state.loopStartSec != null) ...[
                    const SizedBox(width: 4),
                    _MiniPillButton(
                      label: '×',
                      tooltip: 'Clear Loop',
                      active: false,
                      onTap: viewModel.clearLoop,
                    ),
                  ],
                ],
              ),

              // Multi-Anchor Audio Warp Sync Controls (±50ms + Pin Rubato Anchor)
              if (showSyncTuner)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sync_rounded,
                      size: 13,
                      color: StudioColors.valveCyan,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'SYNC ${state.syncOffsetSec >= 0 ? '+' : ''}${(state.syncOffsetSec * 1000).round()}ms',
                      style: const TextStyle(
                        fontFamily: StudioTheme.monoFamily,
                        color: StudioColors.parchment,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _MiniPillButton(
                      label: '-50ms',
                      tooltip: 'Nudge notes 50ms earlier',
                      active: false,
                      onTap: () =>
                          viewModel.setSyncOffset(state.syncOffsetSec - 0.05),
                    ),
                    const SizedBox(width: 3),
                    _MiniPillButton(
                      label: '+50ms',
                      tooltip: 'Nudge notes 50ms later',
                      active: false,
                      onTap: () =>
                          viewModel.setSyncOffset(state.syncOffsetSec + 0.05),
                    ),
                    const SizedBox(width: 4),
                    _MiniPillButton(
                      label: state.userAnchorCount > 0
                          ? 'PIN ANCHOR (${state.userAnchorCount})'
                          : 'PIN ANCHOR',
                      tooltip: 'Pin the current tab beat to the live video head (drop anchors on Intro, Verse, Solo to match live rubato)',
                      active: state.userAnchorCount > 0,
                      accent: StudioColors.valveCyan,
                      onTap: viewModel.pinWarpAnchorAtVideoHead,
                    ),
                    if (state.userAnchorCount > 0 ||
                        state.syncOffsetSec.abs() > 0.01) ...[
                      const SizedBox(width: 3),
                      _MiniPillButton(
                        label: 'RESET',
                        tooltip: 'Reset sync offset and custom warp anchors',
                        active: false,
                        onTap: viewModel.resetWarpAnchors,
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(double seconds) {
    final safe = seconds.isNaN || seconds < 0 ? 0.0 : seconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).floor().toString().padLeft(2, '0');
    final tenths = ((safe * 10) % 10).floor();
    return '$mins:$secs.$tenths';
  }
}

class _TransportIconButton extends StatelessWidget {
  const _TransportIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.accent,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: StudioColors.consoleRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: (accent ?? StudioColors.consoleBorder).withValues(
                alpha: accent != null ? 0.5 : 1.0,
              ),
            ),
          ),
          child: Icon(icon, size: 18, color: accent ?? StudioColors.ivory),
        ),
      ),
    );
  }
}

class _MiniPillButton extends StatelessWidget {
  const _MiniPillButton({
    required this.label,
    required this.tooltip,
    required this.active,
    required this.onTap,
    this.accent = StudioColors.amberGold,
  });

  final String label;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: 0.2)
                : StudioColors.consoleRaised,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? accent : StudioColors.consoleBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: StudioTheme.monoFamily,
              color: active ? accent : StudioColors.parchment,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
