/// Smoothly auto-scrolling 6-string guitar tablature strip synced beat-for-beat
/// with the live Hendrix video and interactive fretboard.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';

class SyncedTabViewer extends StatefulWidget {
  const SyncedTabViewer({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  State<SyncedTabViewer> createState() => _SyncedTabViewerState();
}

class _SyncedTabViewerState extends State<SyncedTabViewer> {
  final ScrollController _scrollController = ScrollController();
  int _lastScrolledIndex = -1;

  static const double _columnWidth = 86.0;
  static const List<String> _ebStrings = ['eb', 'Bb', 'Gb', 'Db', 'Ab', 'Eb'];
  static const List<String> _stdStrings = ['e', 'B', 'G', 'D', 'A', 'E'];

  @override
  void didUpdateWidget(covariant SyncedTabViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncScrollToActive();
  }

  void _syncScrollToActive() {
    final activeIndex = widget.viewModel.state.activeEventIndex;
    if (activeIndex == _lastScrolledIndex || !_scrollController.hasClients) {
      return;
    }
    _lastScrolledIndex = activeIndex;

    final viewport = _scrollController.position.viewportDimension;
    final targetOffset = (activeIndex * _columnWidth - viewport * 0.35).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.viewModel.state;
    final events = widget.viewModel.events;
    final strings = state.useConcertPitchLabels ? _ebStrings : _stdStrings;

    // Trigger post-frame scroll sync when notifier rebuilds parent
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollToActive());

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: StudioColors.console,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioColors.consoleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.queue_music_rounded,
                size: 15,
                color: StudioColors.valveCyan,
              ),
              const SizedBox(width: 7),
              const Text(
                'SYNCED NOTE-BY-NOTE TABLATURE',
                style: TextStyle(
                  color: StudioColors.ivory,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Text(
                'Click any measure or chord column to seek & audition',
                style: TextStyle(
                  color: StudioColors.parchment.withValues(alpha: 0.78),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          SizedBox(
            height: 158,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fixed Left Stave String Labels ("T A B" + tuning)
                Container(
                  width: 34,
                  padding: const EdgeInsets.only(top: 34, bottom: 20),
                  decoration: const BoxDecoration(
                    color: StudioColors.consoleRaised,
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(8),
                    ),
                    border: Border(
                      right: BorderSide(color: StudioColors.consoleBorder),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: strings.map((s) {
                      return Text(
                        s,
                        style: const TextStyle(
                          fontFamily: StudioTheme.monoFamily,
                          color: StudioColors.amberGlow,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Scrollable Measure / Event Columns
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(8),
                    ),
                    child: Container(
                      color: StudioColors.obsidian.withValues(alpha: 0.6),
                      child: ListView.builder(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        itemCount: events.length,
                        itemExtent: _columnWidth,
                        itemBuilder: (context, index) {
                          final ev = events[index];
                          final isActive = index == state.activeEventIndex;
                          final isNewMeasure =
                              index == 0 ||
                              events[index - 1].measure != ev.measure;
                          final isInLoop =
                              state.loopEnabled &&
                              state.loopStartSec != null &&
                              state.loopEndSec != null &&
                              ev.startSec >= state.loopStartSec! - 0.05 &&
                              ev.startSec < state.loopEndSec!;

                          return _TabEventColumn(
                            event: ev,
                            isActive: isActive,
                            isNewMeasure: isNewMeasure,
                            isInLoop: isInLoop,
                            onTap: () => widget.viewModel.seekToEvent(
                              index,
                              audition: true,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabEventColumn extends StatelessWidget {
  const _TabEventColumn({
    required this.event,
    required this.isActive,
    required this.isNewMeasure,
    required this.isInLoop,
    required this.onTap,
  });

  final TabEvent event;
  final bool isActive;
  final bool isNewMeasure;
  final bool isInLoop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final notesByString = {for (final n in event.notes) n.stringNumber: n};
    final hasThumb = event.notes.any((n) => n.finger == FretFinger.thumb);
    final accent = StudioColors.categoryColor(event.callout.category);

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: isActive
              ? accent.withValues(alpha: 0.14)
              : isInLoop
              ? StudioColors.valveCyan.withValues(alpha: 0.06)
              : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isActive
                  ? accent
                  : isNewMeasure
                  ? StudioColors.consoleBorder
                  : StudioColors.consoleBorder.withValues(alpha: 0.25),
              width: isActive ? 2.2 : (isNewMeasure ? 1.3 : 0.6),
            ),
          ),
        ),
        child: Column(
          children: [
            // Measure + Chord header
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      if (isNewMeasure)
                        Text(
                          'm.${event.measure} ',
                          style: const TextStyle(
                            fontFamily: StudioTheme.monoFamily,
                            color: StudioColors.mutedSlate,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          event.chordSymbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isActive
                                ? accent
                                : StudioColors.amberGold.withValues(
                                    alpha: 0.85,
                                  ),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 6-String Tab Stave Lines
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (idx) {
                  final stringNum = idx + 1;
                  final note = notesByString[stringNum];
                  return SizedBox(
                    height: 17,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Horizontal stave string line
                        Container(
                          height: 0.9,
                          color: StudioColors.consoleBorder.withValues(
                            alpha: 0.85,
                          ),
                        ),
                        if (note != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 0.5,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? StudioColors.obsidian
                                  : StudioColors.console,
                              borderRadius: BorderRadius.circular(4),
                              border: isActive
                                  ? Border.all(
                                      color: StudioColors.techniqueColor(
                                        note.technique,
                                        isAccent: note.isAccent,
                                      ).withValues(alpha: 0.7),
                                      width: 0.9,
                                    )
                                  : null,
                            ),
                            child: Text(
                              note.tabToken,
                              style: TextStyle(
                                fontFamily: StudioTheme.monoFamily,
                                color: StudioColors.techniqueColor(
                                  note.technique,
                                  isAccent: note.isAccent,
                                ),
                                fontSize: 10.5,
                                fontWeight: isActive
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            ),

            // Footer: Thumb-over marker or Beat indicator
            SizedBox(
              height: 20,
              child: Center(
                child: hasThumb
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: StudioColors.overdriveCrimson.withValues(
                            alpha: 0.2,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'T-BASS',
                          style: TextStyle(
                            fontFamily: StudioTheme.monoFamily,
                            color: StudioColors.overdriveCrimson,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : Text(
                        'b.${event.beat.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontFamily: StudioTheme.monoFamily,
                          color: isActive
                              ? StudioColors.ivory
                              : StudioColors.mutedSlate,
                          fontSize: 9,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
