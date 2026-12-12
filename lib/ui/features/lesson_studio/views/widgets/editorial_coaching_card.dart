/// Warm archival cream editorial coaching card inspired by classic sheet-music
/// monographs, displaying Little Wing title/venue metadata, SHAPE / SOUNDS /
/// NEXT / TUNING harmonic strip, concise pro-guitarist coaching insight, and
/// finger legend.
library;

import 'package:little_wing_studio/ui/core/theme/studio_theme.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'package:material_ui/material_ui.dart';

class EditorialCoachingCard extends StatelessWidget {
  const EditorialCoachingCard({super.key, required this.viewModel});

  final LessonStudioViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final insight = viewModel.editorialInsight;
    final shape = viewModel.currentShapeSymbol;
    final sounds = viewModel.currentConcertChordSymbol;
    final next = viewModel.nextChordSymbol;

    return Container(
      color: StudioColors.editorialCream,
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Italic Serif Title + Artist / Venue Right-Aligned
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Little Wing',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: StudioTheme.serifFamily,
                        fontStyle: FontStyle.italic,
                        fontSize: 30,
                        fontWeight: FontWeight.w400,
                        color: StudioColors.editorialInk,
                        height: 1.05,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'JIMI HENDRIX',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: StudioColors.editorialInk,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Royal Albert Hall  /  24 Feb 1969',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: StudioColors.editorialMuted,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(
            height: 1,
            thickness: 1,
            color: StudioColors.editorialDivider,
          ),
          const SizedBox(height: 14),

          // 4-Column Harmonic Strip: SHAPE | SOUNDS | NEXT | TUNING
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _HarmonicMetric(
                  label: 'SHAPE',
                  value: shape,
                  labelColor: StudioColors.editorialTerracotta,
                  valueColor: StudioColors.editorialTerracotta,
                  valueSize: 28,
                ),
              ),
              Expanded(
                child: _HarmonicMetric(
                  label: 'SOUNDS',
                  value: sounds,
                  labelColor: StudioColors.editorialMuted,
                  valueColor: StudioColors.editorialInk,
                  valueSize: 23,
                ),
              ),
              Expanded(
                child: _HarmonicMetric(
                  label: 'NEXT',
                  value: next,
                  labelColor: StudioColors.editorialMuted,
                  valueColor: StudioColors.editorialInk,
                  valueSize: 23,
                ),
              ),
              const Expanded(
                child: _HarmonicMetric(
                  label: 'TUNING',
                  value: 'E♭',
                  labelColor: StudioColors.editorialMuted,
                  valueColor: StudioColors.editorialInk,
                  valueSize: 23,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(
            height: 1,
            thickness: 1,
            color: StudioColors.editorialDivider,
          ),
          const SizedBox(height: 16),

          // Editorial Pro Coaching Insight
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.topLeft,
                children: [...previousChildren, ?currentChild],
              ),
              child: Column(
                key: ValueKey(insight.title),
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    insight.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: StudioTheme.serifFamily,
                      fontSize: 21,
                      fontWeight: FontWeight.w500,
                      color: StudioColors.editorialInk,
                      height: 1.18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    insight.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF3E3A33),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Minimal Monospace Legend Footer
          const Row(
            children: [
              _FooterLegendItem(label: 'FINGERS', value: '1-4'),
              SizedBox(width: 18),
              _FooterLegendItem(label: 'T', value: 'THUMB'),
              SizedBox(width: 18),
              _FooterLegendItem(label: '0', value: 'OPEN'),
              SizedBox(width: 18),
              _FooterLegendItem(label: '×', value: 'MUTE'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HarmonicMetric extends StatelessWidget {
  const _HarmonicMetric({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
    required this.valueSize,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: StudioTheme.monoFamily,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 5),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          child: Text(
            value,
            key: ValueKey(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: valueSize,
              fontWeight: FontWeight.w700,
              color: valueColor,
              height: 1.05,
              letterSpacing: -0.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _FooterLegendItem extends StatelessWidget {
  const _FooterLegendItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: StudioTheme.monoFamily,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: StudioColors.editorialInk,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          value,
          style: const TextStyle(
            fontFamily: StudioTheme.monoFamily,
            fontSize: 9.5,
            letterSpacing: 0.6,
            color: StudioColors.editorialMuted,
          ),
        ),
      ],
    );
  }
}
