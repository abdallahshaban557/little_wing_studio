import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/app.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/pitch_intonation_ribbon.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/pro_inspector_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders Little Wing Studio with micro-intonation ribbon, synced fretboard, and tablature',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const LittleWingStudioApp());
      await tester.pumpAndSettle();

      // Header & Stage
      expect(find.text('LITTLE WING STUDIO'), findsOneWidget);
      expect(find.text('PRO MASTERCLASS'), findsOneWidget);

      // Synced Fretboard, Tablature & Live Pitch Intonation Ribbon
      expect(find.text('SYNCED STRATOCASTER FRETBOARD'), findsOneWidget);
      expect(find.text('SYNCED NOTE-BY-NOTE TABLATURE'), findsOneWidget);
      expect(find.byType(PitchIntonationRibbon), findsWidgets);

      // Initial atomic event 1 visible in overlay & inspector
      expect(find.textContaining('Em • Percussive Muted Rake'), findsWidgets);

      // Step to next note via transport Next button
      await tester.tap(find.byIcon(Icons.skip_next_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('Em • High G Bell Accent'), findsWidgets);

      // Switch to Chapters tab and verify all 7 DSP-measured chapters including Finale & Coda
      await tester.tap(find.text('Chapters (7)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Intro I: Opening Rake, G6 & Chromatic Walk'),
        findsOneWidget,
      );

      final chapterScrollable = find.descendant(
        of: find.byType(ProInspectorPanel),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text("RAH '69 Finale & Em9 Harp Coda"),
        220,
        scrollable: chapterScrollable,
      );
      expect(find.text("RAH '69 Finale & Em9 Harp Coda"), findsOneWidget);
    },
  );
}
