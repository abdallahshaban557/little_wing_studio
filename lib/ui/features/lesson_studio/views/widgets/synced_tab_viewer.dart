/// Smoothly auto-scrolling 6-string guitar tablature strip synced beat-for-beat
/// with the live Hendrix video and interactive fretboard.
///
/// Features:
/// - Continuous gliding vertical playhead cursor sweeping across the active beat
/// - Cross-column tie/slur link indicators for connected slides/hammer-ons
/// - Parenthesized sustained ringing bass notation `(3)` / `(0)`
/// - Click any column to immediately seek and audition
library;

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

class SyncedTabViewer extends StatefulWidget {
  const SyncedTabViewer({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  State<SyncedTabViewer> createState() => _SyncedTabViewerState();
}

class _SyncedTabViewerState extends State<SyncedTabViewer> {
  final ScrollController _scrollController = ScrollController();
  int _lastScrolledIndex = -1;

  static const double _columnWidth = 48.0;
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
    final targetOffset = (activeIndex * _columnWidth - viewport * 0.32).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 220),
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
    final progress = widget.viewModel.activeEventProgress;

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
                'Bar ${widget.viewModel.activeEvent.measure} • Beat ${widget.viewModel.activeEvent.beat.toStringAsFixed(1)} • Tap any column to seek',
                style: TextStyle(
                  fontFamily: StudioTheme.monoFamily,
                  color: StudioColors.parchment.withValues(alpha: 0.82),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          SizedBox(
            height: 164,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fixed Left Stave String Labels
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
                          final prevEv = index > 0 ? events[index - 1] : null;
                          final nextEv = index + 1 < events.length
                              ? events[index + 1]
                              : null;
                          final isActive = index == state.activeEventIndex;
                          final isNewMeasure =
                              prevEv == null || prevEv.measure != ev.measure;
                          final showChordHeader =
                              isNewMeasure ||
                              prevEv.chordSymbol != ev.chordSymbol;
                          final isInLoop =
                              state.loopEnabled &&
                              state.loopStartSec != null &&
                              state.loopEndSec != null &&
                              ev.startSec >= state.loopStartSec! - 0.05 &&
                              ev.startSec < state.loopEndSec!;

                          return _TabEventColumn(
                            event: ev,
                            nextEvent: nextEv,
                            columnWidth: _columnWidth,
                            isActive: isActive,
                            activeProgress: isActive ? progress : 0.0,
                            isNewMeasure: isNewMeasure,
                            showChordHeader: showChordHeader,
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
    required this.nextEvent,
    required this.columnWidth,
    required this.isActive,
    required this.activeProgress,
    required this.isNewMeasure,
    required this.showChordHeader,
    required this.isInLoop,
    required this.onTap,
  });

  final TabEvent event;
  final TabEvent? nextEvent;
  final double columnWidth;
  final bool isActive;
  final double activeProgress;
  final bool isNewMeasure;
  final bool showChordHeader;
  final bool isInLoop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final notesByString = {for (final n in event.notes) n.stringNumber: n};
    final sustainedByString = {
      for (final n in event.sustainedNotes) n.stringNumber: n,
    };
    final nextStrings = nextEvent?.linkedFromPrevious == true
        ? nextEvent!.notes.map((n) => n.stringNumber).toSet()
        : const <int>{};
    final hasThumb =
        event.notes.any((n) => n.finger == FretFinger.thumb) ||
        event.sustainedNotes.any((n) => n.finger == FretFinger.thumb);
    final accent = StudioColors.categoryColor(event.callout.category);

    return InkWell(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: isActive
                  ? accent.withValues(alpha: 0.15)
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
                  width: isActive ? 2.0 : (isNewMeasure ? 1.3 : 0.6),
                ),
              ),
            ),
            child: Column(
              children: [
                // Measure + Chord header (only shown on measure/chord change for clean single-note density)
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 2,
                  ),
                  alignment: Alignment.centerLeft,
                  child: showChordHeader
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isNewMeasure)
                              Text(
                                'm.${event.measure}',
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: const TextStyle(
                                  fontFamily: StudioTheme.monoFamily,
                                  color: StudioColors.mutedSlate,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            Text(
                              event.chordSymbol,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isActive
                                    ? accent
                                    : StudioColors.amberGold.withValues(
                                        alpha: 0.85,
                                      ),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        )
                      : isActive
                      ? Text(
                          '${event.startSec.toStringAsFixed(1)}s',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: StudioTheme.monoFamily,
                            color: accent,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                // 6-String Tab Stave Lines
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (idx) {
                      final stringNum = idx + 1;
                      final note = notesByString[stringNum];
                      final sustained = note == null && stringNum >= 5
                          ? sustainedByString[stringNum]
                          : null;
                      final linkOut =
                          note != null && nextStrings.contains(stringNum);
                      final linkIn = event.linkedFromPrevious && note != null;

                      return SizedBox(
                        height: 17,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Base horizontal stave line
                            Container(
                              height: 0.9,
                              color: StudioColors.consoleBorder.withValues(
                                alpha: 0.85,
                              ),
                            ),
                            // Visual slur/tie connector entering from previous column
                            if (linkIn)
                              Positioned(
                                left: 0,
                                width: columnWidth * 0.35,
                                child: Container(
                                  height: 1.8,
                                  color: StudioColors.valveCyan.withValues(
                                    alpha: isActive ? 0.85 : 0.45,
                                  ),
                                ),
                              ),
                            // Visual slur/tie connector exiting to next column
                            if (linkOut)
                              Positioned(
                                right: 0,
                                width: columnWidth * 0.35,
                                child: Container(
                                  height: 1.8,
                                  color: StudioColors.valveCyan.withValues(
                                    alpha: isActive ? 0.85 : 0.45,
                                  ),
                                ),
                              ),
                            // Sustained ringing bass note (e.g., `(3)` or `(0)`)
                            if (sustained != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                color: StudioColors.obsidian.withValues(
                                  alpha: 0.85,
                                ),
                                child: Text(
                                  '(${sustained.fret})',
                                  style: TextStyle(
                                    fontFamily: StudioTheme.monoFamily,
                                    color: StudioColors.amberGold.withValues(
                                      alpha: isActive ? 0.85 : 0.45,
                                    ),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            // Freshly attacked note token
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
                                          ).withValues(alpha: 0.85),
                                          width: 1.0,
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
                                    fontStyle:
                                        note.isGraceNote ||
                                            event.isSubBeatOrnament
                                        ? FontStyle.italic
                                        : FontStyle.normal,
                                    fontSize: note.isGraceNote ? 9.5 : 10.5,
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

                // Footer: Thumb-over marker or concise time cue
                SizedBox(
                  height: 20,
                  child: Center(
                    child: hasThumb
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: StudioColors.overdriveCrimson.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'T',
                              style: TextStyle(
                                fontFamily: StudioTheme.monoFamily,
                                color: StudioColors.overdriveCrimson,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        : Text(
                            isNewMeasure || isActive
                                ? '${event.startSec.toStringAsFixed(1)}s'
                                : '·',
                            style: TextStyle(
                              fontFamily: StudioTheme.monoFamily,
                              color: isActive
                                  ? StudioColors.ivory
                                  : StudioColors.mutedSlate,
                              fontSize: 8.5,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),

          // Continuous Gliding Vertical Playhead Cursor on the Active Column
          if (isActive)
            Positioned(
              left: (activeProgress * (columnWidth - 3)).clamp(
                0.0,
                columnWidth - 3,
              ),
              top: 28,
              bottom: 16,
              child: IgnorePointer(
                child: Column(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: StudioColors.amberGlow,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: StudioColors.amberGlow.withValues(
                              alpha: 0.8,
                            ),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        width: 2.0,
                        decoration: BoxDecoration(
                          color: StudioColors.amberGlow.withValues(alpha: 0.85),
                          boxShadow: [
                            BoxShadow(
                              color: StudioColors.amberGlow.withValues(
                                alpha: 0.55,
                              ),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
