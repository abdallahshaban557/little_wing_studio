import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/app.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/pro_inspector_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders Little Wing Studio with synced video annotations, fretboard, and tablature',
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

      // Synced Fretboard & Tablature headings
      expect(find.text('SYNCED STRATOCASTER FRETBOARD'), findsOneWidget);
      expect(find.text('SYNCED NOTE-BY-NOTE TABLATURE'), findsOneWidget);

      // Active initial event headline visible in overlay & inspector
      expect(find.text('Percussive Rake → 12th-Fret Slide Down'), findsWidgets);

      // Step to next note via transport Next button
      await tester.tap(find.byIcon(Icons.skip_next_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Open Eb Fundamental Bloom'), findsWidgets);

      // Switch to Chapters tab and verify Intro + Solo chapters
      await tester.tap(find.text('Chapters (5)'));
      await tester.pumpAndSettle();
      expect(find.text('Intro I: Rake & Triad Motif'), findsOneWidget);

      final chapterScrollable = find.descendant(
        of: find.byType(ProInspectorPanel),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text("Royal Albert Hall '69 Solo"),
        220,
        scrollable: chapterScrollable,
      );
      expect(find.text("Royal Albert Hall '69 Solo"), findsOneWidget);
    },
  );
}
