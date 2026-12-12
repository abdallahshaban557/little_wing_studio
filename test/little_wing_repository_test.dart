import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/data/repositories/little_wing_repository.dart';
import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/performance_source.dart';

void main() {
  group('LittleWingRepository', () {
    const repo = LittleWingRepository();

    test('provides monotonic, non-overlapping timestamped events covering all sections', () {
      final sections = repo.getSections();
      final events = repo.getTabEvents();

      expect(sections.length, 5);
      expect(events.length, greaterThanOrEqualTo(50));

      final sectionIds = sections.map((s) => s.id).toSet();
      for (var i = 0; i < events.length; i++) {
        final ev = events[i];
        expect(sectionIds.contains(ev.sectionId), isTrue);
        expect(ev.notes, isNotEmpty);
        expect(ev.durationSec, greaterThan(0));
        if (i > 0) {
          expect(ev.startSec, greaterThanOrEqualTo(events[i - 1].startSec));
        }
      }

      // Every section has at least 6 transcription events.
      for (final section in sections) {
        final count = events.where((e) => e.sectionId == section.id).length;
        expect(count, greaterThanOrEqualTo(6), reason: section.title);
      }
    });

    test(
      'computes Eb concert pitches and standard relative pitches accurately',
      () {
        const openLowE = GuitarNote(stringNumber: 6, fret: 0);
        expect(openLowE.midiPitchEb, 39);
        expect(openLowE.concertNoteName, 'Eb');
        expect(openLowE.relativeNoteName, 'E');

        const gThumbRoot = GuitarNote(
          stringNumber: 6,
          fret: 3,
          finger: FretFinger.thumb,
          technique: GuitarTechnique.thumbBass,
        );
        expect(gThumbRoot.concertNoteName, 'Gb');
        expect(gThumbRoot.relativeNoteName, 'G');
        expect(gThumbRoot.fingerBadge, 'T');

        const twelfthHarmonic = GuitarNote(
          stringNumber: 1,
          fret: 12,
          technique: GuitarTechnique.harmonic,
        );
        expect(twelfthHarmonic.tabToken, '<12>');
      },
    );

    test(
      'parses YouTube video IDs from standard, short, embed, and raw formats',
      () {
        expect(
          PerformanceSource.parseYoutubeId(
            'https://www.youtube.com/watch?v=uUpAnmWJa2M',
          ),
          'uUpAnmWJa2M',
        );
        expect(
          PerformanceSource.parseYoutubeId('https://youtu.be/eoJk7wpj3jk'),
          'eoJk7wpj3jk',
        );
        expect(
          PerformanceSource.parseYoutubeId(
            'https://www.youtube.com/embed/ESPravs7hOs?rel=0',
          ),
          'ESPravs7hOs',
        );
        expect(PerformanceSource.parseYoutubeId('uUpAnmWJa2M'), 'uUpAnmWJa2M');
        expect(PerformanceSource.parseYoutubeId('not-a-valid-id'), isNull);
      },
    );
  });
}
