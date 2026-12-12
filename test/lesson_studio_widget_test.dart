import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/app.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/editorial_coaching_card.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/interactive_fretboard.dart';
import 'package:little_wing_studio/ui/features/lesson_studio/views/widgets/synced_tab_viewer.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders Little Wing Studio editorial cinema layout, cream coaching card, 18-fret fretboard, and timeline tab',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const LittleWingStudioApp());
      await tester.pumpAndSettle();

      // Cream editorial monograph card & video corner HUD
      expect(find.byType(EditorialCoachingCard), findsOneWidget);
      expect(find.text('Little Wing'), findsOneWidget);
      expect(find.text('JIMI HENDRIX'), findsOneWidget);
      expect(find.text('SHAPE'), findsOneWidget);
      expect(find.text('SOUNDS'), findsOneWidget);
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.text('TUNING'), findsOneWidget);
      expect(find.text('01 / INTRO'), findsOneWidget);

      // Synced 18-fret fretboard & continuous timeline tab
      expect(find.byType(InteractiveFretboard), findsOneWidget);
      expect(find.byType(SyncedTabViewer), findsOneWidget);

      // Opening insight visible
      expect(find.text('Launch from the 12th fret'), findsOneWidget);

      // Open Chapters dialog and jump to Finale & Em9 Harp Coda
      await tester.tap(find.text('Chapters (7)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Intro I: Opening Rake, G6 & Chromatic Walk'),
        findsOneWidget,
      );
      final dialogScrollable = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text("RAH '69 Finale & Em9 Harp Coda"),
        180,
        scrollable: dialogScrollable,
      );
      expect(find.text("RAH '69 Finale & Em9 Harp Coda"), findsOneWidget);

      await tester.tap(find.text("RAH '69 Finale & Em9 Harp Coda"));
      await tester.pumpAndSettle();
      expect(find.text('07 / CODA'), findsOneWidget);
      expect(find.text('Taper back to the Em9 harp coda'), findsOneWidget);
    },
  );
}
