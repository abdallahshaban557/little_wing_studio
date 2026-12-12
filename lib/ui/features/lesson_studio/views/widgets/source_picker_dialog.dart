/// Dialog allowing the guitarist to switch between curated Hendrix live
/// recordings, paste any custom YouTube URL, load a local concert video file,
/// or use the offline Interactive Stage Synth mode.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/performance_source.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

class SourcePickerDialog extends StatefulWidget {
  const SourcePickerDialog({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  State<SourcePickerDialog> createState() => _SourcePickerDialogState();
}

class _SourcePickerDialogState extends State<SourcePickerDialog> {
  final TextEditingController _youtubeController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _youtubeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final activeId = vm.state.activeSource.id;
    final canEmbed = vm.videoBridge.supportsEmbeddedVideo;

    return Dialog(
      backgroundColor: StudioColors.console,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: StudioColors.consoleBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.ondemand_video_rounded,
                      color: StudioColors.amberGold,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Select Live Performance Source',
                        style: TextStyle(
                          color: StudioColors.ivory,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: StudioColors.parchment,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose a live Hendrix recording, paste any YouTube concert footage URL, load a local .mp4/.mov video file, or practice offline with the built-in Stratocaster synth.',
                  style: TextStyle(
                    color: StudioColors.parchment,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),

                // Curated sources
                ...vm.sources.map((src) {
                  final selected = src.id == activeId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        vm.selectSource(src);
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: selected
                              ? StudioColors.amberGold.withValues(alpha: 0.14)
                              : StudioColors.consoleRaised,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? StudioColors.amberGold
                                : StudioColors.consoleBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              switch (src.mode) {
                                PerformanceMode.directAudioStage =>
                                  Icons.audiotrack_rounded,
                                PerformanceMode.youtubeLive =>
                                  Icons.play_circle_outline_rounded,
                                PerformanceMode.localVideo =>
                                  Icons.movie_filter_rounded,
                                PerformanceMode.interactiveStage =>
                                  Icons.auto_awesome_rounded,
                              },
                              color: selected
                                  ? StudioColors.amberGlow
                                  : StudioColors.parchment,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    src.title,
                                    style: const TextStyle(
                                      color: StudioColors.ivory,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    src.venueDate,
                                    style: const TextStyle(
                                      color: StudioColors.amberGold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    src.description,
                                    style: const TextStyle(
                                      color: StudioColors.parchment,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const Divider(height: 24),

                // Custom YouTube URL input
                const Text(
                  'LOAD CUSTOM YOUTUBE CONCERT FOOTAGE',
                  style: TextStyle(
                    color: StudioColors.mutedSlate,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _youtubeController,
                        style: const TextStyle(
                          color: StudioColors.ivory,
                          fontSize: 12.5,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Paste YouTube URL or 11-char ID (e.g. uUpAnmWJa2M)',
                          hintStyle: const TextStyle(
                            color: StudioColors.mutedSlate,
                            fontSize: 12,
                          ),
                          filled: true,
                          fillColor: StudioColors.consoleRaised,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: StudioColors.consoleBorder,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submitYoutubeUrl,
                      style: FilledButton.styleFrom(
                        backgroundColor: StudioColors.amberGold,
                        foregroundColor: StudioColors.obsidian,
                      ),
                      child: const Text(
                        'Load',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: StudioColors.overdriveCrimson,
                      fontSize: 11.5,
                    ),
                  ),
                ],

                if (canEmbed) ...[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      vm.pickLocalVideo();
                    },
                    icon: const Icon(
                      Icons.upload_file_rounded,
                      size: 16,
                      color: StudioColors.valveCyan,
                    ),
                    label: const Text(
                      'Open Local Concert Video File (.mp4 / .mov / .webm)',
                      style: TextStyle(color: StudioColors.ivory),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: StudioColors.valveCyan),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submitYoutubeUrl() {
    final parsed = PerformanceSource.parseYoutubeId(_youtubeController.text);
    if (parsed == null) {
      setState(() {
        _errorMessage =
            'Could not recognize a valid YouTube video URL or 11-character ID.';
      });
      return;
    }
    widget.viewModel.loadCustomYoutube(parsed);
    Navigator.of(context).pop();
  }
}
