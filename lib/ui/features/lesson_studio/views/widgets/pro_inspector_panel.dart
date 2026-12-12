/// Right-hand Pro Guitarist Masterclass Inspector: live note-by-note breakdown,
/// Hendrix Royal Albert Hall '69 insights, rig telemetry, and chapter navigator.
library;

import 'package:material_ui/material_ui.dart';

import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/song_section.dart';
import 'package:little_wing_studio/domain/models/tab_event.dart';
import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/pitch_intonation_ribbon.dart';

class ProInspectorPanel extends StatefulWidget {
  const ProInspectorPanel({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  State<ProInspectorPanel> createState() => _ProInspectorPanelState();
}

class _ProInspectorPanelState extends State<ProInspectorPanel> {
  int _selectedTab = 0; // 0 = Live Note Breakdown, 1 = Chapters & Loops

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final event = vm.activeEvent;
    final section = vm.activeSection;
    final useConcert = vm.state.useConcertPitchLabels;

    return Container(
      decoration: BoxDecoration(
        color: StudioColors.console,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioColors.consoleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Segmented Tab Header
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: StudioColors.consoleBorder),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _TabPill(
                    icon: Icons.analytics_outlined,
                    label: 'Note-by-Note Analysis',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _TabPill(
                    icon: Icons.format_list_numbered_rounded,
                    label: 'Chapters (${vm.sections.length})',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Content Body
          Expanded(
            child: _selectedTab == 0
                ? _LiveNoteBreakdownView(
                    event: event,
                    section: section,
                    eventProgress: vm.activeEventProgress,
                    useConcertPitchLabels: useConcert,
                    highlightedNote: vm.highlightedNote,
                    onAuditionNote: vm.auditionNote,
                  )
                : _ChaptersNavigatorView(
                    sections: vm.sections,
                    activeSectionId: section.id,
                    onJump: vm.jumpToSection,
                    onLoop: vm.loopSection,
                  ),
          ),
        ],
      ),
    );
  }
}

class _LiveNoteBreakdownView extends StatelessWidget {
  const _LiveNoteBreakdownView({
    required this.event,
    required this.section,
    required this.eventProgress,
    required this.useConcertPitchLabels,
    required this.highlightedNote,
    required this.onAuditionNote,
  });

  final TabEvent event;
  final SongSection section;
  final double eventProgress;
  final bool useConcertPitchLabels;
  final GuitarNote? highlightedNote;
  final ValueChanged<GuitarNote> onAuditionNote;

  @override
  Widget build(BuildContext context) {
    final accent = StudioColors.categoryColor(event.callout.category);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Active Phrase Headline Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: StudioColors.consoleRaised,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    event.chordSymbol,
                    style: TextStyle(
                      color: accent,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      event.harmonicFunction,
                      style: const TextStyle(
                        color: StudioColors.parchment,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                event.callout.headline,
                style: const TextStyle(
                  color: StudioColors.ivory,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                event.callout.detail,
                style: const TextStyle(
                  color: StudioColors.parchment,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              PitchIntonationRibbon(
                note: event.primaryExpressiveNote,
                eventProgress: eventProgress,
              ),
              if (event.intonationSummary != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Intonation: ${event.intonationSummary!}',
                  style: const TextStyle(
                    color: StudioColors.amberGlow,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Exact Note-by-Note Interactive Breakdown Table
        const Text(
          'EXACT NOTES IN THIS EVENT (TAP TO AUDITION)',
          style: TextStyle(
            color: StudioColors.mutedSlate,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        ...event.notes.map((n) {
          final color = StudioColors.techniqueColor(
            n.technique,
            isAccent: n.isAccent,
          );
          final pitch = useConcertPitchLabels
              ? n.concertNoteName
              : n.relativeNoteName;
          final isHighlighted =
              highlightedNote != null &&
              highlightedNote!.stringNumber == n.stringNumber &&
              highlightedNote!.fret == n.fret;
          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: InkWell(
              onTap: () => onAuditionNote(n),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? color.withValues(alpha: 0.16)
                      : StudioColors.consoleRaised,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isHighlighted ? color : StudioColors.consoleBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: color),
                      ),
                      child: Text(
                        n.fingerBadge,
                        style: TextStyle(
                          fontFamily: StudioTheme.monoFamily,
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Str ${n.stringNumber} • Fret ${n.fret}${n.targetFret != null ? ' → ${n.targetFret}' : ''} ($pitch)',
                            style: const TextStyle(
                              fontFamily: StudioTheme.monoFamily,
                              color: StudioColors.ivory,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${n.techniqueLabel}${n.intervalLabel != null ? ' • Degree ${n.intervalLabel}' : ''}',
                            style: const TextStyle(
                              color: StudioColors.parchment,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.volume_up_rounded,
                      size: 14,
                      color: color.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 10),

        // Pro Guitarist Masterclass Insight
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: StudioColors.amberGold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: StudioColors.amberGold.withValues(alpha: 0.32),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 14,
                    color: StudioColors.amberGlow,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'PRO GUITARIST INSIGHT',
                    style: TextStyle(
                      color: StudioColors.amberGlow,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                event.proTip,
                style: const TextStyle(
                  color: StudioColors.ivory,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Rig & Hand Telemetry
        const Text(
          'ROYAL ALBERT HALL \'69 RIG & HAND TELEMETRY',
          style: TextStyle(
            color: StudioColors.mutedSlate,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        _TelemetryRow(
          label: 'Pickup / Pot',
          value: event.telemetry.pickupPosition,
        ),
        _TelemetryRow(label: 'Left Hand', value: event.telemetry.leftHandGrip),
        _TelemetryRow(
          label: 'Right Hand',
          value: event.telemetry.rightHandAttack,
        ),
        _TelemetryRow(label: 'Dynamics', value: event.telemetry.dynamicMarking),
        _TelemetryRow(label: 'Amp Stage', value: event.telemetry.ampContext),
        _TelemetryRow(label: 'Active Scale', value: event.scaleName),

        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: StudioColors.consoleRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: StudioColors.consoleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LIVE VS. STUDIO (${section.title.toUpperCase()})',
                style: const TextStyle(
                  color: StudioColors.overdriveCrimson,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                section.liveDistinction,
                style: const TextStyle(
                  color: StudioColors.parchment,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChaptersNavigatorView extends StatelessWidget {
  const _ChaptersNavigatorView({
    required this.sections,
    required this.activeSectionId,
    required this.onJump,
    required this.onLoop,
  });

  final List<SongSection> sections;
  final String activeSectionId;
  final ValueChanged<SongSection> onJump;
  final ValueChanged<SongSection> onLoop;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final s = sections[index];
        final isActive = s.id == activeSectionId;
        return InkWell(
          onTap: () => onJump(s),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isActive
                  ? StudioColors.amberGold.withValues(alpha: 0.12)
                  : StudioColors.consoleRaised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive
                    ? StudioColors.amberGold
                    : StudioColors.consoleBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.title,
                        style: TextStyle(
                          color: isActive
                              ? StudioColors.amberGlow
                              : StudioColors.ivory,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => onLoop(s),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: StudioColors.valveCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: StudioColors.valveCyan.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.repeat_rounded,
                              size: 12,
                              color: StudioColors.valveCyan,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Loop',
                              style: TextStyle(
                                color: StudioColors.valveCyan,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${s.subtitle} • ${_fmt(s.startSec)}–${_fmt(s.endSec)}',
                  style: const TextStyle(
                    fontFamily: StudioTheme.monoFamily,
                    color: StudioColors.parchment,
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.overview,
                  style: const TextStyle(
                    color: StudioColors.ivory,
                    fontSize: 11.5,
                    height: 1.38,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _fmt(double sec) {
    final m = (sec ~/ 60).toString();
    final s = (sec % 60).floor().toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? StudioColors.amberGold.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? StudioColors.amberGold : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? StudioColors.amberGlow : StudioColors.parchment,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? StudioColors.ivory : StudioColors.parchment,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryRow extends StatelessWidget {
  const _TelemetryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(
                color: StudioColors.mutedSlate,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: StudioColors.ivory,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
